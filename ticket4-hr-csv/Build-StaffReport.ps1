<#
.SYNOPSIS
    Cleans the HR staff export and builds a report by department.
.DESCRIPTION
    Removes duplicates by email, normalises department names and dates,
    flags records with empty required fields.
    Detects the encoding (UTF-8, otherwise Windows-1251) and repairs Kazakh
    letters that the export stored in place of other Cyrillic characters.
    Rows that cannot be repaired are kept in staff-clean.csv with
    Status = FLAGGED and are counted in the console summary.
.PARAMETER InputPath
    Path to the source CSV.
.PARAMETER OutputDir
    Directory for staff-clean.csv and staff-report.html.
.EXAMPLE
    .\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output
#>
param(
    [Parameter(Mandatory)][string]$InputPath,
    [Parameter(Mandatory)][string]$OutputDir
)

if (-not (Test-Path -LiteralPath $InputPath -PathType Leaf)) {
    Write-Error "Input file not found: $InputPath"
    exit 1
}

$ErrorActionPreference = "Stop"
$InputPath = (Resolve-Path -LiteralPath $InputPath).ProviderPath
$OutputDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDir)
New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null

# ---- 1. Read the file: UTF-8 if it is valid UTF-8, otherwise Windows-1251 ----
$bytes = [System.IO.File]::ReadAllBytes($InputPath)
$usedLegacy = $false
$encName = 'UTF-8'
try {
    $strict = New-Object System.Text.UTF8Encoding($false, $true)
    $text = $strict.GetString($bytes)
}
catch {
    try { [System.Text.Encoding]::RegisterProvider([System.Text.CodePagesEncodingProvider]::Instance) } catch { }
    $text = [System.Text.Encoding]::GetEncoding(1251).GetString($bytes)
    $usedLegacy = $true
    $encName = 'Windows-1251 (fallback)'
}
$text = $text.TrimStart([char]0xFEFF)

# ---- 2. Repair Kazakh letters (code points, so the script has no Cyrillic) ----
$kazakhFix = @{
    0x040C = 0x049A   # Q (capital)
    0x045C = 0x049B   # q
    0x0408 = 0x04D8   # A-umlaut capital
    0x0458 = 0x04D9   # a-umlaut
    0x040E = 0x04B0   # U straight capital
    0x045E = 0x04B1   # u straight
    0x0404 = 0x0492   # G-stroke capital
    0x0454 = 0x0493   # g-stroke
    0x0490 = 0x04E8   # O-umlaut capital
    0x0491 = 0x04E9   # o-umlaut
    0x0407 = 0x04AE   # U-umlaut capital
    0x0457 = 0x04AF   # u-umlaut
    0x0405 = 0x04A2   # N-hook capital
    0x0455 = 0x04A3   # n-hook
    0x040B = 0x04BA   # H capital
    0x045B = 0x04BB   # h
}
if ($usedLegacy) {
    $fixed = New-Object System.Text.StringBuilder
    foreach ($ch in $text.ToCharArray()) {
        $code = [int]$ch
        if ($kazakhFix.ContainsKey($code)) { [void]$fixed.Append([char]$kazakhFix[$code]) }
        else { [void]$fixed.Append($ch) }
    }
    $text = $fixed.ToString()
}

# ---- 3. Helpers ----
$culture = [System.Globalization.CultureInfo]::InvariantCulture
$dateFormats = [string[]]@('dd.MM.yyyy', 'd.M.yyyy', 'yyyy-MM-dd', 'dd/MM/yyyy', 'd/M/yyyy', 'dd-MM-yyyy')

function ConvertTo-CleanText([string]$s) {
    if ($null -eq $s) { return '' }
    return [regex]::Replace($s.Trim(), '\s+', ' ')
}

function ConvertTo-IsoDate([string]$s) {
    $d = [datetime]::MinValue
    if ([datetime]::TryParseExact($s, $dateFormats, $culture, [System.Globalization.DateTimeStyles]::None, [ref]$d)) {
        return $d.ToString('yyyy-MM-dd')
    }
    return $null
}

function Esc([string]$s) { return [System.Net.WebUtility]::HtmlEncode($s) }

# ---- 4. Parse: first line is the header, columns are positional ----
$dataLines = $text -split '\r?\n' | Where-Object { $_.Trim() -ne '' } | Select-Object -Skip 1
$rawRows = @($dataLines | ConvertFrom-Csv -Delimiter ';' -Header 'Id', 'FullName', 'Position', 'Department', 'Email', 'HireDate')
$rowsIn = $rawRows.Count

# ---- 5. Clean ----
$seen = @{}
$deptCanon = @{}
$clean = New-Object System.Collections.Generic.List[object]
$dupes = 0

foreach ($r in $rawRows) {
    $id       = ConvertTo-CleanText $r.Id
    $name     = ConvertTo-CleanText $r.FullName
    $position = ConvertTo-CleanText $r.Position
    $dept     = ConvertTo-CleanText $r.Department
    $email    = (ConvertTo-CleanText $r.Email).ToLower()
    $dateRaw  = ConvertTo-CleanText $r.HireDate

    if ($email -ne '') {
        if ($seen.ContainsKey($email)) { $dupes++; continue }
        $seen[$email] = $true
    }

    if ($dept -ne '') {
        $dept = $dept.Substring(0, 1).ToUpper() + $dept.Substring(1)
        $deptKey = $dept.ToLower()
        if (-not $deptCanon.ContainsKey($deptKey)) { $deptCanon[$deptKey] = $dept }
        $dept = $deptCanon[$deptKey]
    }

    $problems = @()
    if ($id -eq '')    { $problems += 'empty employee id' }
    if ($name -eq '')  { $problems += 'empty name' }
    if ($dept -eq '')  { $problems += 'empty department' }
    if ($email -eq '') { $problems += 'empty email' }
    elseif ($email -notmatch '^[^@\s]+@[^@\s]+\.[^@\s]+$') { $problems += 'invalid email' }

    $isoDate = $null
    if ($dateRaw -eq '') { $problems += 'empty hire date' }
    else {
        $isoDate = ConvertTo-IsoDate $dateRaw
        if ($null -eq $isoDate) { $problems += 'unreadable hire date' }
    }

    $status = 'OK'
    if ($problems.Count -gt 0) { $status = 'FLAGGED' }

    $clean.Add([pscustomobject]@{
        EmployeeId = $id
        FullName   = $name
        Position   = $position
        Department = $dept
        Email      = $email
        HireDate   = $isoDate
        Status     = $status
        Issue      = ($problems -join '; ')
    })
}

$flagged = @($clean | Where-Object { $_.Status -ne 'OK' }).Count

# ---- 6. Output 1: clean CSV (UTF-8 with BOM, ';' so Excel opens it correctly) ----
$csvPath = Join-Path $OutputDir 'staff-clean.csv'
$csvLines = [string[]]@($clean | ConvertTo-Csv -WarningAction SilentlyContinue -Delimiter ';' -NoTypeInformation)
[System.IO.File]::WriteAllLines($csvPath, $csvLines, (New-Object System.Text.UTF8Encoding($true)))

# ---- 7. Output 2: HTML report grouped by department ----
$groups = @($clean | Group-Object { if ($_.Department) { $_.Department } else { '(no department)' } } | Sort-Object Name)

$html = New-Object System.Text.StringBuilder
[void]$html.AppendLine('<!DOCTYPE html>')
[void]$html.AppendLine('<html lang="ru"><head><meta charset="utf-8"><title>Staff report</title>')
[void]$html.AppendLine('<style>body{font-family:Arial,sans-serif;margin:2em;color:#222}table{border-collapse:collapse;margin-bottom:1.5em}th,td{border:1px solid #bbb;padding:4px 10px;text-align:left}th{background:#e8eef5}tr.flag td{background:#fde2e2}h2{margin-bottom:.3em}</style>')
[void]$html.AppendLine('</head><body>')
[void]$html.AppendLine('<h1>Staff report</h1>')
[void]$html.AppendLine('<p>Generated: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm') + ' | Source: ' + (Esc (Split-Path -Leaf $InputPath)) + '</p>')
[void]$html.AppendLine('<p>Rows in: ' + $rowsIn + ' | Duplicates removed: ' + $dupes + ' | Flagged: ' + $flagged + ' | Total in report: ' + $clean.Count + '</p>')

[void]$html.AppendLine('<h2>Totals by department</h2><table><tr><th>Department</th><th>Employees</th></tr>')
foreach ($g in $groups) {
    [void]$html.AppendLine('<tr><td>' + (Esc $g.Name) + '</td><td>' + $g.Count + '</td></tr>')
}
[void]$html.AppendLine('<tr><th>Total</th><th>' + $clean.Count + '</th></tr></table>')

foreach ($g in $groups) {
    [void]$html.AppendLine('<h2>' + (Esc $g.Name) + ' (' + $g.Count + ')</h2>')
    [void]$html.AppendLine('<table><tr><th>ID</th><th>Name</th><th>Position</th><th>Email</th><th>Hired</th><th>Status</th></tr>')
    foreach ($p in ($g.Group | Sort-Object FullName)) {
        $cls = ''
        $statusText = $p.Status
        if ($p.Status -ne 'OK') { $cls = ' class="flag"'; $statusText = 'FLAGGED: ' + $p.Issue }
        [void]$html.AppendLine('<tr' + $cls + '><td>' + (Esc $p.EmployeeId) + '</td><td>' + (Esc $p.FullName) + '</td><td>' + (Esc $p.Position) + '</td><td>' + (Esc $p.Email) + '</td><td>' + (Esc $p.HireDate) + '</td><td>' + (Esc $statusText) + '</td></tr>')
    }
    [void]$html.AppendLine('</table>')
}
[void]$html.AppendLine('</body></html>')

$htmlPath = Join-Path $OutputDir 'staff-report.html'
[System.IO.File]::WriteAllText($htmlPath, $html.ToString(), (New-Object System.Text.UTF8Encoding($false)))

# ---- 8. Console summary ----
Write-Host ''
Write-Host '=== Staff report summary ==='
Write-Host ('Input file:          {0}' -f $InputPath)
Write-Host ('Encoding detected:   {0}' -f $encName)
Write-Host ('Rows in:             {0}' -f $rowsIn)
Write-Host ('Duplicates removed:  {0}' -f $dupes)
Write-Host ('Rows flagged:        {0}' -f $flagged)
Write-Host ('Rows in clean file:  {0}' -f $clean.Count)
Write-Host ('Written:             {0}' -f $csvPath)
Write-Host ('Written:             {0}' -f $htmlPath)
