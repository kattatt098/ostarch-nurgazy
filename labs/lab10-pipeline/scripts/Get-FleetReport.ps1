#Requires -Version 7.0
<#
  Get-FleetReport.ps1
  Cleans input/staff.csv, joins it with input/inventory.csv and a live
  measurement of this machine, writes output/fleet-clean.csv and output/fleet-report.html
#>
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'

$root   = Split-Path -Parent $PSScriptRoot
$inDir  = Join-Path $root 'input'
$outDir = Join-Path $root 'output'
$ci     = [cultureinfo]::InvariantCulture
$null   = New-Item -ItemType Directory -Force -Path $outDir

function Format-Num($n) { ([math]::Round([double]$n, 1)).ToString('0.0', $ci) }
function Get-Clean($v)  { if ($null -eq $v) { '' } else { ([string]$v).Trim() } }

function ConvertTo-IsoDate([string]$text) {
    $d = [datetime]::MinValue
    $formats = [string[]]@('yyyy-MM-dd', 'dd.MM.yyyy')
    if ([datetime]::TryParseExact($text, $formats, $ci, [System.Globalization.DateTimeStyles]::None, [ref]$d)) {
        return $d.ToString('yyyy-MM-dd', $ci)
    }
    return $null
}

# ---------- Step 1: live data ----------
function Get-LiveMachine {
    if ($IsWindows) {
        $os   = Get-CimInstance Win32_OperatingSystem
        $cs   = Get-CimInstance Win32_ComputerSystem
        $disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$env:SystemDrive'"
        $osName = "$($os.Caption) $($os.Version)"
        $memBytes = $cs.TotalPhysicalMemory
        $freeBytes = $disk.FreeSpace
        $user = $cs.UserName
    }
    else {
        $osName = $PSVersionTable.OS
        if ($IsMacOS) { $memBytes = [double](sysctl -n hw.memsize) }
        else { $memBytes = [double](free -b | Select-String '^Mem:' | ForEach-Object { ($_ -split '\s+')[1] }) }
        $freeBytes = (Get-PSDrive -Name '/').Free
        $user = [Environment]::UserName
    }
    [PSCustomObject]@{
        Hostname   = [Environment]::MachineName
        OS         = $osName
        MemoryGB   = Format-Num ($memBytes / 1GB)
        FreeDiskGB = Format-Num ($freeBytes / 1GB)
        UptimeDays = Format-Num ((Get-Uptime).TotalDays)
        LastUser   = $user
        ReportedAt = Get-Date -Format 'yyyy-MM-dd HH:mm'
    }
}

# ---------- load inputs ----------
$staff = Import-Csv (Join-Path $inDir 'staff.csv')
$inv   = Import-Csv (Join-Path $inDir 'inventory.csv')

$machines = @{}
foreach ($r in $inv) { $machines[(Get-Clean $r.Hostname)] = $r }
$live = Get-LiveMachine
$machines[$live.Hostname] = $live      # live data wins over inventory

# ---------- Step 3: clean ----------
$deptMap = @{
    'it' = 'IT'; 'i.t.' = 'IT'; 'information technology' = 'IT'
    'finance' = 'Finance'; 'fin' = 'Finance'
    'hr' = 'HR'; 'human resources' = 'HR'
    'sales' = 'Sales'
    'logistics' = 'Logistics'
}

$rowsIn = 0
$dupes  = 0
$seen   = @{}
$owners = @{}
$people = [System.Collections.Generic.List[object]]::new()

foreach ($row in $staff) {
    $rowsIn++
    $id = Get-Clean $row.EmployeeId
    if ($id -and $seen.ContainsKey($id)) { $dupes++; continue }
    if ($id) { $seen[$id] = $true }

    $issues = [System.Collections.Generic.List[string]]::new()
    $name = Get-Clean $row.FullName
    $dept = Get-Clean $row.Department
    $mail = (Get-Clean $row.Email).ToLower()
    $hn   = Get-Clean $row.Hostname
    $hire = Get-Clean $row.HireDate

    if (-not $id)   { $issues.Add('EmployeeId is empty') }
    if (-not $name) { $issues.Add('FullName is empty') }

    if (-not $dept) { $issues.Add('Department is empty') }
    elseif ($deptMap.ContainsKey($dept)) { $dept = $deptMap[$dept] }
    else { $issues.Add("Department not recognised: '$dept'") }

    if (-not $hire) { $issues.Add('HireDate is empty') }
    else {
        $iso = ConvertTo-IsoDate $hire
        if ($iso) { $hire = $iso } else { $issues.Add("HireDate not accepted: '$hire'") }
    }

    # ---------- Step 4: join ----------
    $m = $null
    if (-not $hn) { $issues.Add('Hostname is empty') }
    elseif ($machines.ContainsKey($hn)) {
        $m = $machines[$hn]
        if (-not $owners.ContainsKey($hn)) { $owners[$hn] = $name }
    }
    else { $issues.Add('no machine report') }

    $people.Add([PSCustomObject]@{
        EmployeeId = $id
        FullName   = $name
        Department = $dept
        Email      = $mail
        Hostname   = $hn
        HireDate   = $hire
        OS         = $m.OS
        MemoryGB   = $m.MemoryGB
        FreeDiskGB = $m.FreeDiskGB
        UptimeDays = $m.UptimeDays
        Status     = if ($issues.Count) { 'FLAGGED' } else { 'OK' }
        Issue      = $issues -join '; '
    })
}

$clean   = @($people | Sort-Object Department, FullName)
$flagged = @($clean | Where-Object Status -eq 'FLAGGED')
$okRows  = @($clean | Where-Object Status -eq 'OK')

if ($rowsIn -ne ($okRows.Count + $flagged.Count + $dupes)) {
    throw "Row count mismatch: in=$rowsIn, OK=$($okRows.Count), flagged=$($flagged.Count), duplicates=$dupes"
}

# machines with no owner
$unowned = @($machines.GetEnumerator() | Where-Object { -not $owners.ContainsKey($_.Key) } |
    ForEach-Object { [PSCustomObject]@{ Hostname = $_.Key; OS = $_.Value.OS; LastUser = $_.Value.LastUser; ReportedAt = $_.Value.ReportedAt } })

# needs attention: < 10 GB free or > 30 days uptime (cast before comparing!)
$attention = @($machines.GetEnumerator() | ForEach-Object {
    $m = $_.Value
    $reasons = @()
    if ([double]$m.FreeDiskGB -lt 10) { $reasons += 'low disk' }
    if ([double]$m.UptimeDays -gt 30) { $reasons += 'long uptime' }
    if ($reasons) {
        [PSCustomObject]@{
            Hostname   = $_.Key
            Owner      = if ($owners.ContainsKey($_.Key)) { $owners[$_.Key] } else { '(no owner)' }
            FreeDiskGB = $m.FreeDiskGB
            UptimeDays = $m.UptimeDays
            Reason     = $reasons -join ', '
        }
    }
} | Sort-Object Hostname)

# ---------- Step 5: export ----------
$csvPath  = Join-Path $outDir 'fleet-clean.csv'
$htmlPath = Join-Path $outDir 'fleet-report.html'
$clean | Export-Csv -Path $csvPath -Encoding utf8BOM

$summary = [PSCustomObject]@{
    RowsIn           = $rowsIn
    DuplicatesRemoved = $dupes
    RowsFlagged      = $flagged.Count
    RowsOK           = $okRows.Count
}

$parts = [System.Collections.Generic.List[string]]::new()
function Add-Section($title, $items, $props) {
    $parts.Add("<h2>$([System.Net.WebUtility]::HtmlEncode($title))</h2>")
    if (@($items).Count -eq 0) { $parts.Add('<p>None.</p>') }
    else { $parts.Add(($items | Select-Object $props | ConvertTo-Html -Fragment | Out-String)) }
}

$parts.Add('<h1>Fleet report</h1>')
$parts.Add("<p>Generated $(Get-Date -Format 'yyyy-MM-dd HH:mm')</p>")
$parts.Add('<h2>Summary</h2>')
$parts.Add(($summary | ConvertTo-Html -Fragment | Out-String))
$parts.Add("<p>Check: $rowsIn = $($okRows.Count) OK + $($flagged.Count) flagged + $dupes duplicates</p>")

$deptCols = 'EmployeeId', 'FullName', 'Email', 'Hostname', 'HireDate', 'OS', 'MemoryGB', 'FreeDiskGB', 'UptimeDays', 'Status'
$groups = $clean | Group-Object { if ($_.Department) { $_.Department } else { '(no department)' } } | Sort-Object Name
foreach ($g in $groups) {
    Add-Section "$($g.Name) ($($g.Count))" ($g.Group | Sort-Object FullName) $deptCols
}

Add-Section "Needs attention ($($attention.Count))" $attention 'Hostname', 'Owner', 'FreeDiskGB', 'UptimeDays', 'Reason'
Add-Section "Machines with no owner ($($unowned.Count))" $unowned 'Hostname', 'OS', 'LastUser', 'ReportedAt'
Add-Section "Flagged rows ($($flagged.Count))" $flagged 'EmployeeId', 'FullName', 'Department', 'Hostname', 'HireDate', 'Issue'

$style = 'body{font-family:sans-serif;margin:2em}table{border-collapse:collapse;margin-bottom:1.5em}th,td{border:1px solid #ccc;padding:4px 8px;text-align:left}th{background:#eee}'
$html = '<!DOCTYPE html><html><head><meta charset="utf-8"><title>Fleet report</title><style>' + $style + '</style></head><body>' + ($parts -join "`n") + '</body></html>'
Set-Content -Path $htmlPath -Value $html -Encoding utf8NoBOM

$summary
Write-Host "Written: $csvPath"
Write-Host "Written: $htmlPath"
