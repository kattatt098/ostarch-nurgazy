<#
.SYNOPSIS
Small admin tool: disk usage, logged-on users, account check, onboarding.
.EXAMPLE
.\tool.ps1 -Action Disk
.EXAMPLE
.\tool.ps1 -Action Check -UserName dabenova
.EXAMPLE
.\tool.ps1 -Action NewUser -UserName dabenova
#>
param(
    [string]$Action,
    [string]$UserName
)
$ErrorActionPreference = 'Stop'

function Stop-Tool([string]$Message, [int]$Code = 2) {
    Write-Host "tool.ps1: $Message"
    exit $Code
}

function Test-Name([string]$Name, [string]$Entry) {
    if (-not $Name) { Stop-Tool "give a user name, for example: tool.ps1 -Action $Entry -UserName dabenova" }
    if ($Name -cnotmatch '^[a-z][a-z0-9]{2,15}$') {
        Stop-Tool "user name must be 3-16 lowercase letters or digits, got '$Name'"
    }
}

function Invoke-Tool {
    param(
        [ValidateSet('Disk','Users','Check','NewUser')]
        [string]$Action,
        [string]$UserName
    )
    switch ($Action) {
        'Disk'  { Get-PSDrive -PSProvider FileSystem | Format-Table Name, Used, Free, Root -AutoSize | Out-String }
        'Users' { quser | Out-String }
        'Check' {
            Test-Name $UserName 'Check'
            if (Get-LocalUser -Name $UserName -ErrorAction SilentlyContinue) {
                net user $UserName | Out-String
            } else {
                "tool.ps1: account '$UserName' does not exist"
            }
        }
        'NewUser' {
            Test-Name $UserName 'NewUser'
            $me = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
            if (-not $me.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
                Stop-Tool 'NewUser needs administrator rights, open PowerShell as Administrator' 1
            }
            if (Get-LocalUser -Name $UserName -ErrorAction SilentlyContinue) {
                Stop-Tool "account '$UserName' already exists - nothing changed" 3
            }
            if (-not (Get-LocalGroup -Name staff -ErrorAction SilentlyContinue)) {
                New-LocalGroup -Name staff | Out-Null
            }
            $pw = Read-Host -AsSecureString 'Password'
            New-LocalUser -Name $UserName -Password $pw | Out-Null
            # S-1-5-32-545 is the Users group, its name is translated on non-English Windows
            Add-LocalGroupMember -SID 'S-1-5-32-545' -Member $UserName
            Add-LocalGroupMember -Group staff -Member $UserName
            net user $UserName /logonpasswordchg:yes | Out-Null
            "tool.ps1: account '$UserName' created"
        }
    }
}

if (-not $Action) {
    Write-Host "1) Disk`n2) Users`n3) Check`n4) NewUser"
    $choice = Read-Host 'Choice'
    $Action = switch ($choice) { '1' {'Disk'} '2' {'Users'} '3' {'Check'} '4' {'NewUser'} default {$choice} }
    if ($Action -in 'Check', 'NewUser') { $UserName = Read-Host 'User name' }
}

try {
    Invoke-Tool -Action $Action -UserName $UserName
} catch [System.Management.Automation.ParameterBindingException] {
    Stop-Tool "'$Action' is not an entry. Use disk, users, check or newuser."
} catch {
    Stop-Tool $_.Exception.Message 1
}
