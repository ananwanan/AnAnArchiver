[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $Archive,
    [Parameter(Mandatory)] [ValidatePattern('^[a-fA-F0-9]{64}$')] [string] $Sha256,
    [Parameter(Mandatory)] [string] $Destination
)
$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT') { throw 'Run this check on Windows.' }
$archivePath = (Resolve-Path -LiteralPath $Archive).Path
if ((Get-FileHash -LiteralPath $archivePath -Algorithm SHA256).Hash -ine $Sha256) {
    throw 'ZIP SHA-256 differs from the verified candidate checksum.'
}
if (Test-Path -LiteralPath $Destination) { throw 'Choose a new extraction directory.' }
Expand-Archive -LiteralPath $archivePath -DestinationPath $Destination
$bundle = Join-Path (Resolve-Path -LiteralPath $Destination).Path 'LiteArc'
$manifest = Get-Content -LiteralPath (Join-Path $bundle 'build-manifest.json') -Raw | ConvertFrom-Json
foreach ($entry in $manifest.files.PSObject.Properties) {
    $file = Join-Path $bundle $entry.Name
    if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ine $entry.Value) {
        throw "Payload SHA-256 differs: $($entry.Name)"
    }
}
# Avoid inheriting developer PATH entries when running this smoke check in CI.
$previousPath = $env:Path
try {
    $env:Path = "$env:SystemRoot\System32;$env:SystemRoot"
    $process = Start-Process -FilePath (Join-Path $bundle 'LiteArc.exe') -WorkingDirectory $bundle -PassThru
    Start-Sleep -Seconds 5
    if ($process.HasExited -or $process.MainWindowHandle -eq 0) {
        throw 'LiteArc did not remain open with a desktop window.'
    }
} finally {
    $env:Path = $previousPath
}
Write-Output "Started LiteArc PID $($process.Id) from $bundle"
