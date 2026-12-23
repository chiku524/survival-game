# Exercise the runner without starting its task, public listener or updater.
# Optionally pass a v0.2.0+ Windows release folder for a real loopback restart.
param([string]$GameFolder)
$ErrorActionPreference = "Stop"
$path = Join-Path $PSScriptRoot "main-server.ps1"
$syntax = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$null, [ref]$syntax)
if ($syntax) { throw $syntax[0] }
foreach ($name in "Say", "Start-Part", "Stop-Server") {
    $definition = $ast.Find({ param($node)
        $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq $name
    }, $false)
    . ([scriptblock]::Create($definition.Extent.Text))
}

$Folder = Join-Path ([IO.Path]::GetTempPath()) ("hollowmere-runner-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $Folder | Out-Null
$log = Join-Path $Folder "runner.log"
$stopFile = Join-Path $Folder "stop"
$fake = [pscustomobject]@{ Id = 123; HasExited = $false; ExitCode = 0; Slow = $true; Consume = $false }
$fake | Add-Member ScriptMethod WaitForExit {
    param($limit)
    if ($limit -ne 60000 -or !(Test-Path -LiteralPath $stopFile)) { throw "Missing managed stop request" }
    if ($this.Consume) { Remove-Item -LiteralPath $stopFile }
    return !$this.Slow
}
if ((Stop-Server $fake) -or !(Test-Path -LiteralPath $stopFile)) { throw "Timeout allowed an update or lost the stop request" }
$fake.Slow = $false
if (Stop-Server $fake) { throw "Unconsumed stop allowed an update" }
$fake.Consume = $true
$fake.ExitCode = 1
if (Stop-Server $fake) { throw "Failed exit allowed an update" }
$fake.ExitCode = 0
if (!(Stop-Server $fake)) { throw "Clean exit prevented an update" }
Write-Host "PASS managed exit policy"
if (!$GameFolder) { return }

$game = (Resolve-Path -LiteralPath $GameFolder).Path
$exe = Join-Path $game "SurvivalGame.exe"
if ([version](Get-Content (Join-Path $game "version.txt") -Raw).Trim() -lt [version]"0.2.0") {
    throw "Use a release with isolated test ports"
}
$save = Join-Path $Folder "world.sav"
foreach ($round in 1,2) {
    $socket = [Net.Sockets.UdpClient]::new([Net.IPEndPoint]::new([Net.IPAddress]::Loopback, 0))
    $port = $socket.Client.LocalEndPoint.Port
    $socket.Close()
    if ($port -eq 24565) { throw "Reserved game port" }
    $name = "round$round"
    $process = Start-Part $name @("--server", "--no-update", "--mute", "--test-port=$port",
        "--save=`"$save`"", "--stop-file=`"$stopFile`"")
    $until = (Get-Date).AddSeconds(60)
    do {
        Start-Sleep -Milliseconds 200
        $output = Get-Content (Join-Path $Folder "$name.log") -Raw
        if ($process.HasExited -or (Get-Date) -gt $until) {
            if (!$process.HasExited) { New-Item -ItemType File -Force -Path $stopFile | Out-Null }
            throw "Test world did not start. Check $Folder"
        }
    } until ($output -like "*Server ready on 127.0.0.1:$port*")
    if (!(Stop-Server $process)) { throw "Failed managed shutdown. Check $Folder" }
    if ($round -eq 2 -and $output -notlike "*Loaded the saved world*") { throw "Restart missed the save" }
}
Write-Host "PASS exported server stop and reload"
