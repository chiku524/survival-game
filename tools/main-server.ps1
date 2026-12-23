# Keeps the main world running: the newest released game as a server with
# nobody playing on it, and the list of worlds beside it. Started at boot by
# the task that install-main-server.ps1 makes; it can also be run by hand.
#
#   - Downloads the newest release from GitHub into its folder, the same game
#     players have, so the two always speak the same version.
#   - Starts the list of worlds and the server, and starts either again if it
#     ends, waiting longer each time one keeps falling over at once.
#   - Every half hour looks for a newer release. If there is one, asks the
#     server to save and stop, puts the new game in place, and starts it again.
#   - Writes what it does to main-server.log in its folder; the server's own
#     output goes to server.log and the list's to list.log.
#
# Settings are read from settings.json in the folder (made on the first run):
#   WorldName       the name shown on the list of worlds
#   MainAddress     where players join the main world, as HOST or HOST:PORT;
#                   the list shows the main world under it
#   MaxPlayers      how many may play at once
#   TrustProxy      true when the list is reached through a proxy on this PC
#                   (Caddy, a Cloudflare tunnel), so it sees players' addresses
#   ExtraArgs       anything more for the server, such as "--war-hours=19-22"
#   Environment     names and values given to the server, such as
#                   BOING_SIDECAR_URL and BOING_SIDECAR_TOKEN
#   BeforeStart     a command run once before the first start, such as one
#                   that starts the BOING sidecar; "" for none
#   DuckDnsDomain   a free name from duckdns.org, like "mygame" for
#   DuckDnsToken    mygame.duckdns.org, and that account's token: the name is
#                   kept pointed at this PC's address every five minutes
#   OpenPorts       true to ask the router (by UPnP) to pass the game's and
#                   the list's ports to this PC, every half hour
#
# To stop the server cleanly by hand, make a file named stop in the folder:
#   New-Item C:\SurvivalGameServer\stop
# The runner then starts it again; to keep it stopped, disable the task first:
#   Disable-ScheduledTask -TaskName "Survival Game main server"

param(
    [string]$Folder = "C:\SurvivalGameServer",
    [string]$Releases = "https://github.com/chiku524/survival-game/releases/latest/download"
)

$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force -Path $Folder | Out-Null
$log = Join-Path $Folder "main-server.log"
$settingsFile = Join-Path $Folder "settings.json"
$game = Join-Path $Folder "game"
# Track the engine itself. The console launcher is a separate process
# whose exit alone does not establish that the game released its files.
$exe = Join-Path $game "SurvivalGame.exe"
$stopFile = Join-Path $Folder "stop"
$save = Join-Path $Folder "world.sav"

function Say([string]$words) {
    $line = "{0:yyyy-MM-dd HH:mm:ss}  {1}" -f (Get-Date), $words
    Write-Host $line
    Add-Content -Path $log -Value $line
    if ((Get-Item $log).Length -gt 4MB) { Move-Item -Force $log "$log.old" }
}

if (-not (Test-Path $settingsFile)) {
    @{
        WorldName = "Hollowmere"
        MainAddress = "cheerleader-expedited.tun.ply.gg:11805"
        MaxPlayers = 100
        TrustProxy = $false
        ExtraArgs = @()
        Environment = @{}
        BeforeStart = ""
        DuckDnsDomain = ""
        DuckDnsToken = ""
        OpenPorts = $false
    } | ConvertTo-Json | Set-Content -Path $settingsFile
    Say "Made $settingsFile; put the DuckDNS token in DuckDnsToken there."
}
$settings = Get-Content $settingsFile -Raw | ConvertFrom-Json

function Get-Latest {
    try {
        $answer = Invoke-WebRequest -UseBasicParsing -TimeoutSec 20 "$Releases/version.txt"
        return ([System.Text.Encoding]::UTF8.GetString($answer.Content)).Trim()
    } catch {
        Say "Could not ask GitHub for the newest version: $($_.Exception.Message)"
        return ""
    }
}

function Get-Installed {
    $file = Join-Path $game "version.txt"
    if (Test-Path $file) { return (Get-Content $file -Raw).Trim() }
    return ""
}

# Puts the given release in place of the game in the folder. Nothing may be
# running from it.
function Install-Release([string]$version) {
    $zip = Join-Path $Folder "download.zip"
    $fresh = Join-Path $Folder "game.new"
    Say "Downloading the game, version $version"
    Invoke-WebRequest -UseBasicParsing -TimeoutSec 900 "$Releases/SurvivalGame-Windows.zip" -OutFile $zip
    if (Test-Path $fresh) { Remove-Item -Recurse -Force $fresh }
    Expand-Archive -Path $zip -DestinationPath $fresh
    if (-not (Test-Path (Join-Path $fresh "SurvivalGame.exe"))) { throw "The download has no SurvivalGame.exe" }
    Set-Content -Path (Join-Path $fresh "version.txt") -Value $version
    if (Test-Path $game) { Remove-Item -Recurse -Force $game }
    Move-Item $fresh $game
    Remove-Item -Force $zip
    Say "Version $version is in place"
}

function Start-Part([string]$name, [string[]]$gameArgs) {
    $out = Join-Path $Folder "$name.log"
    if ((Test-Path $out) -and (Get-Item $out).Length -gt 8MB) { Move-Item -Force $out "$out.old" }
    $all = @("--headless", "--") + $gameArgs
    $p = Start-Process -FilePath $exe -ArgumentList $all -WorkingDirectory $game -NoNewWindow -PassThru `
        -RedirectStandardOutput $out -RedirectStandardError (Join-Path $Folder "$name.err.log")
    # Windows PowerShell can lose ExitCode after the PID disappears unless
    # the Process object opens its handle while the engine is still alive.
    $null = $p.Handle
    Say "Started the $name (process $($p.Id))"
    return $p
}

function Start-List {
    $listArgs = @("--list-server", "--no-update")
    if ($settings.MainAddress) { $listArgs += "--main-address=$($settings.MainAddress)" }
    if ($settings.TrustProxy) { $listArgs += "--trust-proxy" }
    return Start-Part "list" $listArgs
}

function Start-Server {
    if (Test-Path $stopFile) { Remove-Item -Force $stopFile }
    foreach ($pair in $settings.Environment.PSObject.Properties) {
        [Environment]::SetEnvironmentVariable($pair.Name, [string]$pair.Value, "Process")
    }
    $serverArgs = @("--server", "--no-update", "--save=`"$save`"", "--stop-file=`"$stopFile`"",
        "--max-players=$($settings.MaxPlayers)", "--list=http://127.0.0.1:24567",
        "--world-name=`"$($settings.WorldName)`"")
    if ($settings.MainAddress) { $serverArgs += "--main=$($settings.MainAddress)" }
    $serverArgs += @($settings.ExtraArgs)
    return Start-Part "server" $serverArgs
}

# A timeout is not permission to interrupt a save or replace a running
# executable. Leave the request for a slow server to consume. The normal
# restart loop handles late exits and the next version check retries.
function Stop-Server($p) {
    if ($null -eq $p -or $p.HasExited) {
        Say "Update deferred: server was already down before the save request"
        return $false
    }
    New-Item -ItemType File -Force -Path $stopFile | Out-Null
    if (-not $p.WaitForExit(60000)) {
        Say "Update deferred: server $($p.Id) has not stopped after 60s; leaving the process and files intact"
        return $false
    }
    if ($p.ExitCode -ne 0 -or (Test-Path -LiteralPath $stopFile)) {
        Say "Update deferred: unconfirmed shutdown of server $($p.Id) (exit $($p.ExitCode))"
        return $false
    }
    Say "Server $($p.Id) acknowledged the stop request and exited cleanly"
    return $true
}

# Keeps the DuckDNS name pointed at this PC; DuckDNS works out the address.
function Update-Name {
    if (-not $settings.DuckDnsDomain -or -not $settings.DuckDnsToken) { return }
    try {
        $answer = Invoke-WebRequest -UseBasicParsing -TimeoutSec 20 `
            "https://www.duckdns.org/update?domains=$($settings.DuckDnsDomain)&token=$($settings.DuckDnsToken)&ip="
        $said = ([System.Text.Encoding]::UTF8.GetString($answer.Content)).Trim()
        if ($said -ne "OK") { Say "DuckDNS did not take the update: $said" }
    } catch { Say "Could not reach DuckDNS: $($_.Exception.Message)" }
}

# Asks the router to pass the game's and the list's ports to this PC. Many
# routers allow it; where one does not, the ports are forwarded by hand.
function Open-Ports {
    if ($settings.OpenPorts -eq $false) { return }
    try {
        $mine = (Get-NetIPConfiguration | Where-Object { $_.IPv4DefaultGateway -ne $null -and $_.NetAdapter.Status -eq "Up" } |
            Select-Object -First 1).IPv4Address.IPAddress
        $nat = New-Object -ComObject HNetCfg.NATUPnP
        $maps = $nat.StaticPortMappingCollection
        if ($null -eq $maps) { Say "The router does not take port requests (UPnP is off or missing); forward UDP 24565 and TCP 24567 by hand"; return }
        foreach ($want in @(@(24565, "UDP"), @(24567, "TCP"))) {
            try { $maps.Remove($want[0], $want[1]) } catch {}
            $maps.Add($want[0], $want[1], $want[0], $mine, $true, "Survival Game main server") | Out-Null
        }
    } catch { Say "Could not ask the router for the ports: $($_.Exception.Message)" }
}

Say "Starting, in $Folder"
Update-Name
Open-Ports
if ($settings.BeforeStart) {
    Say "Running: $($settings.BeforeStart)"
    try { Start-Process -FilePath "cmd.exe" -ArgumentList @("/c", $settings.BeforeStart) -WindowStyle Hidden }
    catch { Say "That failed: $($_.Exception.Message)" }
}

# The first start waits for the network and for a game to run.
while (-not (Test-Path $exe)) {
    $latest = Get-Latest
    if ($latest -ne "") {
        try { Install-Release $latest } catch { Say "Could not put the game in place: $($_.Exception.Message)" }
    }
    if (-not (Test-Path $exe)) { Start-Sleep -Seconds 60 }
}

$list = Start-List
$server = Start-Server
$serverBegan = Get-Date
$wait = 10
$nextCheck = (Get-Date).AddMinutes(30)
$nextName = (Get-Date).AddMinutes(5)

while ($true) {
    Start-Sleep -Seconds 15
    if ($list.HasExited) {
        Say "The list ended (code $($list.ExitCode)); starting it again"
        Start-Sleep -Seconds 5
        $list = Start-List
    }
    if ($server.HasExited) {
        # One that ran a good while starts again soon; one that keeps falling
        # over at once is given longer each time, up to ten minutes.
        $ran = ((Get-Date) - $serverBegan).TotalMinutes
        $wait = if ($ran -gt 10) { 10 } else { [Math]::Min($wait * 2, 600) }
        Say "The server ended (code $($server.ExitCode)) after $([int]$ran) minutes; starting it again in $wait seconds"
        Start-Sleep -Seconds $wait
        $server = Start-Server
        $serverBegan = Get-Date
    }
    if ((Get-Date) -gt $nextName) {
        $nextName = (Get-Date).AddMinutes(5)
        Update-Name
    }
    if ((Get-Date) -gt $nextCheck) {
        $nextCheck = (Get-Date).AddMinutes(30)
        Open-Ports
        $latest = Get-Latest
        $installed = Get-Installed
        if ($latest -ne "" -and $latest -ne $installed) {
            Say "Version $latest is out (this is $installed); stopping to update"
            if (-not (Stop-Server $server)) { continue }
            if (-not $list.HasExited) {
                $list.Kill()
                if (-not $list.WaitForExit(10000)) {
                    Say "Update deferred: list process is still running"
                    continue
                }
            }
            try { Install-Release $latest } catch { Say "Could not update: $($_.Exception.Message); going on with $installed" }
            $list = Start-List
            $server = Start-Server
            $serverBegan = Get-Date
        }
    }
}
