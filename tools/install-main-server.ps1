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
# still pass UDP 24565 to this PC for players outside this network.

param(
    [string]$Folder = "C:\SurvivalGameServer",
    [switch]$Remove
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
    Write-Host "Removed the task and the firewall rules. The world and the game are left in $Folder."
    exit 0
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
# No time limit, start again if it fails, and keep running on battery.
$options = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 999 -RestartInterval (New-TimeSpan -Minutes 1) `
    -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName $task -Action $action -Trigger $trigger -Principal $principal -Settings $options -Force | Out-Null
Start-ScheduledTask -TaskName $task

Write-Host "The main world starts with this PC from now on, and has been started."
Write-Host "Settings: $Folder\settings.json   What it is doing: $Folder\main-server.log"
