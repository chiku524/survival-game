# Tries a server with a crowd of stand-in players and says how it coped.
#
#   tools\crowd.ps1                    100 stand-ins for a minute
#   tools\crowd.ps1 200                200 of them
#   tools\crowd.ps1 100 -Seconds 600   for ten minutes
#   tools\crowd.ps1 100 -Together      all starting in the first town, the hardest case
#
# It starts a server with nobody at it on this PC, in a world of its own that
# is thrown away afterwards, then one more program that joins as every
# stand-in. Both run on this PC, so the crowd takes some of the processor too;
# a server alone on a machine would have more to spare.
param(
    [int]$Count = 100,
    [int]$Seconds = 60,
    [switch]$Together
)

$root = Split-Path -Parent $PSScriptRoot
$work = Join-Path ([System.IO.Path]::GetTempPath()) ("survival-crowd-" + [System.Diagnostics.Process]::GetCurrentProcess().Id)
New-Item -ItemType Directory -Force $work | Out-Null

$godot = $null
$onPath = Get-Command godot -ErrorAction SilentlyContinue
if ($onPath) { $godot = $onPath.Source }
foreach ($folder in Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Directory -Filter "GodotEngine.GodotEngine*" -ErrorAction SilentlyContinue) {
    $found = Get-ChildItem $folder.FullName -Filter "Godot_v*_win64_console.exe" | Select-Object -Last 1
    if ($found) { $godot = $found.FullName }
}
if (-not $godot) {
    Write-Host "Godot was not found. Install it with: winget install GodotEngine.GodotEngine"
    exit 1
}

function Start-Game([string]$tag, [string[]]$gameArgs) {
    $all = @("--headless", "--path", "`"$root`"", "--audio-driver", "Dummy", "--") + $gameArgs
    return Start-Process $godot -ArgumentList $all -RedirectStandardOutput "$work\$tag.out" -RedirectStandardError "$work\$tag.err" -PassThru -WindowStyle Hidden
}

# Processor seconds used so far. The console program only starts the real
# one, so the work is counted on its child.
function Get-Cpu($parent) {
    $total = $parent.TotalProcessorTime.TotalSeconds
    foreach ($kid in Get-CimInstance Win32_Process -Filter "ParentProcessId=$($parent.Id)") {
        $p = Get-Process -Id $kid.ProcessId -ErrorAction SilentlyContinue
        if ($p) { $total += $p.TotalProcessorTime.TotalSeconds }
    }
    return $total
}

function Stop-Game($game) {
    Get-CimInstance Win32_Process -Filter "ParentProcessId=$($game.Id)" | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    if (-not $game.HasExited) { try { $game.Kill() } catch {} }
}

$Seconds = [Math]::Max($Seconds, 30)
Write-Host "Starting a server and $Count stand-ins for $Seconds seconds."
$server = Start-Game "server" @("--server", "--new-world", "--mute", "--stats", "--crowd-start", "--max-players=500", "--save=`"$work\crowd.sav`"")
Start-Sleep -Seconds 6
if ($server.HasExited) {
    Write-Host "The server did not start. Is another game already hosting on this PC?"
    exit 1
}
$crowdArgs = @("--join=127.0.0.1", "--mute", "--crowd=$Count", "--crowd-seconds=$Seconds", "--password=stand-in-pass")
if ($Together) { $crowdArgs += "--crowd-together" }
$crowd = Start-Game "crowd" $crowdArgs

# Measure only once everyone is in and walking.
Start-Sleep -Seconds ([Math]::Min(10 + $Count / 20, $Seconds / 2))
$serverBefore = Get-Cpu $server
$crowdBefore = Get-Cpu $crowd
$serverNow = $serverBefore
$crowdNow = $crowdBefore
$span = 0
$from = Get-Date
while (-not $crowd.HasExited -and ((Get-Date) - $from).TotalSeconds -lt $Seconds) {
    Start-Sleep -Seconds 1
    if (((Get-Date) - $from).TotalSeconds -gt 5 -and -not $crowd.HasExited) {
        # A program that is just ending reads as less than before; skip that.
        $s1 = Get-Cpu $server
        $c1 = Get-Cpu $crowd
        if ($s1 -ge $serverNow -and $c1 -ge $crowdNow) {
            $serverNow = $s1
            $crowdNow = $c1
            $span = ((Get-Date) - $from).TotalSeconds
        }
    }
}
if (-not $crowd.WaitForExit(30000)) { Stop-Game $crowd }
Start-Sleep -Seconds 1
Stop-Game $server

$stats = @(Get-Content "$work\server.out" -ErrorAction SilentlyContinue | Where-Object { $_ -match "^STATS" })
$joined = @(Get-Content "$work\crowd.out" -ErrorAction SilentlyContinue | Where-Object { $_ -match "^CROWD: joined" })
Write-Host ""
Write-Host "What the server said, every five seconds:"
$stats | Select-Object -Last 6 | ForEach-Object { Write-Host "  $_" }
Write-Host "What the crowd said last:"
$joined | Select-Object -Last 1 | ForEach-Object { Write-Host "  $_" }
if ($span) {
    Write-Host ("Processor: the server used {0:N0}% of one core, the crowd {1:N0}%." -f (($serverNow - $serverBefore) / $span * 100), (($crowdNow - $crowdBefore) / $span * 100))
}
Write-Host ""
Write-Host "It kept up if every stand-in stayed joined and the server held 60 frames a second."
Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
