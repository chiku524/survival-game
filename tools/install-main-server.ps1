# Makes the main world start when this PC starts, whether or not anyone signs
# in, and keeps it running (see main-server.ps1). Run it once, in PowerShell
# opened as administrator:
#
#   powershell -ExecutionPolicy Bypass -File tools\install-main-server.ps1
#   powershell -ExecutionPolicy Bypass -File tools\install-main-server.ps1 -Remove
#
# It copies main-server.ps1 into the server's folder, so the task does not
# depend on this checkout, opens UDP 24565 (the game) and TCP 24567 (the list)
# in Windows Firewall, and registers a task named "Survival Game main server"
# that runs as this account without storing its password. The router must
# still pass UDP 24565 to this PC for players outside this network, or a
# tunnel such as playit.gg must carry it.
#
# -Separate runs the server as its own Windows account, hollowmere-server,
# with no admin rights and no access to anything but the server's folder, so
# a fault in the server could reach nothing else on this PC. The account's
# password is made up here, given only to the task, and never shown.

param(
    [string]$Folder = "C:\SurvivalGameServer",
    [switch]$Remove,
    [switch]$Separate
)

$ErrorActionPreference = "Stop"
$task = "Survival Game main server"

$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) { Write-Host "Open PowerShell as administrator and run this again."; exit 1 }

if ($Remove) {
    if (Get-ScheduledTask -TaskName $task -ErrorAction SilentlyContinue) {
        Stop-ScheduledTask -TaskName $task -ErrorAction SilentlyContinue
        Unregister-ScheduledTask -TaskName $task -Confirm:$false
    }
    Get-NetFirewallRule -DisplayName "Survival Game main server*" -ErrorAction SilentlyContinue | Remove-NetFirewallRule
    if (Get-LocalUser -Name "hollowmere-server" -ErrorAction SilentlyContinue) { Remove-LocalUser -Name "hollowmere-server" }
    Write-Host "Removed the task and the firewall rules. The world and the game are left in $Folder."
    exit 0
}

# A server already running is stopped first, so the new task can take its ports.
# A folder whose permissions were left half-changed is first given back to
# administrators, with the permissions it would inherit.
if (Test-Path $Folder) {
    takeown /F $Folder /R /A /D Y 2>&1 | Out-Null
    icacls $Folder /reset /T /C /Q 2>&1 | Out-Null
}
if (Get-ScheduledTask -TaskName $task -ErrorAction SilentlyContinue) {
    Stop-ScheduledTask -TaskName $task -ErrorAction SilentlyContinue
    New-Item -ItemType File -Force -Path (Join-Path $Folder "stop") -ErrorAction SilentlyContinue | Out-Null
    Start-Sleep -Seconds 20
    Get-Process -Name "SurvivalGame*" -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "$Folder\*" } | Stop-Process -Force
}
New-Item -ItemType Directory -Force -Path $Folder | Out-Null
Copy-Item -Force (Join-Path $PSScriptRoot "main-server.ps1") (Join-Path $Folder "main-server.ps1")

Get-NetFirewallRule -DisplayName "Survival Game main server*" -ErrorAction SilentlyContinue | Remove-NetFirewallRule
New-NetFirewallRule -DisplayName "Survival Game main server (game)" -Direction Inbound -Protocol UDP -LocalPort 24565 -Action Allow | Out-Null
New-NetFirewallRule -DisplayName "Survival Game main server (list)" -Direction Inbound -Protocol TCP -LocalPort 24567 -Action Allow | Out-Null

$action = New-ScheduledTaskAction -Execute "powershell.exe" `
    -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$Folder\main-server.ps1`" -Folder `"$Folder`"" `
    -WorkingDirectory $Folder
$trigger = New-ScheduledTaskTrigger -AtStartup
# S4U runs the task as this account without a password being kept, signed in or not.
$principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType S4U -RunLevel Limited
$account = $null
if ($Separate) {
    $name = "hollowmere-server"
    $bytes = New-Object byte[] 24
    [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    $password = [Convert]::ToBase64String($bytes) + "a1!"
    $secure = ConvertTo-SecureString $password -AsPlainText -Force
    if (Get-LocalUser -Name $name -ErrorAction SilentlyContinue) {
        Set-LocalUser -Name $name -Password $secure -PasswordNeverExpires $true
    } else {
        New-LocalUser -Name $name -Password $secure -PasswordNeverExpires -UserMayNotChangePassword `
            -Description "Runs the Hollowmere main server only" | Out-Null
    }
    # A task run by a password account needs the right to log on as a batch
    # job, which Windows does not always give by itself.
    $sid = (Get-LocalUser -Name $name).SID.Value
    $tmp = Join-Path $env:TEMP "hollowmere-secpol"
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    secedit /export /cfg "$tmp\now.inf" /areas USER_RIGHTS /quiet | Out-Null
    $line = (Get-Content "$tmp\now.inf" | Where-Object { $_ -like "SeBatchLogonRight*" }) -join ""
    if ($line -notlike "*$sid*") {
        $value = if ($line) { "$line,*$sid" } else { "SeBatchLogonRight = *$sid" }
        @("[Unicode]", "Unicode=yes", "[Version]", 'signature="$CHICAGO$"', "Revision=1", "[Privilege Rights]", $value) | Set-Content -Encoding Unicode "$tmp\add.inf"
        secedit /configure /db "$tmp\add.sdb" /cfg "$tmp\add.inf" /areas USER_RIGHTS /quiet | Out-Null
    }
    Remove-Item -Recurse -Force $tmp
    # Only the server's folder: the account and the system own it, and this
    # account keeps the right to look in and change settings.
    # Set on the folder alone, then everything in it inherits from it.
    icacls $Folder /inheritance:r /grant:r "SYSTEM:(OI)(CI)F" "Administrators:(OI)(CI)F" "$($name):(OI)(CI)M" "$($env:USERNAME):(OI)(CI)M" | Out-Null
    icacls "$Folder\*" /reset /T /C /Q 2>&1 | Out-Null
    $account = @{ User = "$env:COMPUTERNAME\$name"; Password = $password }
}
# No time limit, start again if it fails, and keep running on battery.
$options = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 999 -RestartInterval (New-TimeSpan -Minutes 1) `
    -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew
if ($account) {
    # A task run by a password account is registered with that password.
    Register-ScheduledTask -TaskName $task -Action $action -Trigger $trigger -Settings $options -User $account.User -Password $account.Password -RunLevel Limited -Force | Out-Null
    Write-Host "The server runs as $($account.User), which can reach only $Folder."
} else {
    Register-ScheduledTask -TaskName $task -Action $action -Trigger $trigger -Principal $principal -Settings $options -Force | Out-Null
}
Start-ScheduledTask -TaskName $task

Write-Host "The main world starts with this PC from now on, and has been started."
Write-Host "Settings: $Folder\settings.json   What it is doing: $Folder\main-server.log"
