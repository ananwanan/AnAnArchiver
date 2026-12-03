[CmdletBinding()]
param(
    [string] $BuildDirectory,
    [string] $OutputDirectory = 'out/artifacts/flutter-windows',
    [string] $ProductVersion,
    [Parameter(Mandatory)] [string] $VCRuntimeDirectory
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
if ($env:OS -ne 'Windows_NT') { throw 'A Windows x64 runner is required.' }
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$app = Join-Path $root 'frontend/flutter'
$versionLine = Select-String -LiteralPath (Join-Path $app 'pubspec.yaml') -Pattern '^version: ([^+]+)\+[0-9]+$'
$expectedVersion = $versionLine.Matches[0].Groups[1].Value
if (-not $ProductVersion) { $ProductVersion = $expectedVersion }
if ($ProductVersion -cne $expectedVersion) { throw 'ProductVersion differs from pubspec.yaml.' }
$output = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)
$runtime = (Resolve-Path -LiteralPath $VCRuntimeDirectory).Path
$workspace = Join-Path ([IO.Path]::GetTempPath()) "litearc-$([guid]::NewGuid())"
$null = New-Item -ItemType Directory -Path $workspace

try {
    if (-not $BuildDirectory) {
        if (Test-Path -LiteralPath (Join-Path $app 'build')) {
            throw 'Use a fresh checkout for Release builds, or provide a trusted completed Release directory.'
        }
        $changes = git -C $root status --porcelain --ignore-submodules=all
        if ($LASTEXITCODE -ne 0 -or $changes) { throw 'Release requires clean application sources.' }
        Push-Location $app
        try {
            flutter pub get --enforce-lockfile
            if ($LASTEXITCODE -ne 0) { throw 'Flutter dependency replay failed.' }
            & (Join-Path $PSScriptRoot 'Invoke-Msvc.ps1') flutter build windows --release --no-pub
            if ($LASTEXITCODE -ne 0) { throw 'Flutter Release build failed.' }
        } finally {
            Pop-Location
        }
        $BuildDirectory = Join-Path $app 'build/windows/x64/runner/Release'
    }
    $source = (Resolve-Path -LiteralPath $BuildDirectory).Path
    $versionInfo = [Diagnostics.FileVersionInfo]::GetVersionInfo((Join-Path $source 'LiteArc.exe'))
    if ($versionInfo.ProductVersion -cne $ProductVersion -or $versionInfo.FileVersion -cne $ProductVersion) {
        throw 'PE version metadata differs from the requested product version.'
    }
    $built = Get-Content -LiteralPath (Join-Path $source 'litearc-build/dependency-provenance.json') -Raw | ConvertFrom-Json
    $revision = git -C $root rev-parse HEAD
    if ($LASTEXITCODE -ne 0 -or $built.application.dirty -or $built.application.revision -cne $revision) {
        throw 'Release provenance differs from the current clean application revision.'
    }
    $staging = Join-Path $workspace 'LiteArc'
    # Copy the Flutter runner's installed payload, then include the x64 CRT.
    # The approved redistributable directory is supplied by the build host.
    $null = New-Item -ItemType Directory -Path $staging
    Get-ChildItem -LiteralPath $source -Force | Where-Object { $_.Extension -ne '.pdb' } |
        Copy-Item -Destination $staging -Recurse
    foreach ($other in @('msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll')) {
        if (-not (Test-Path -LiteralPath (Join-Path $runtime $other) -PathType Leaf)) {
            throw "The MSVC redistributable is missing $other."
        }
    }
    Get-ChildItem -LiteralPath $runtime -File -Filter '*.dll' | ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination $staging
    }
    @'
LiteArc Windows x64 preview candidate

Extract the entire LiteArc directory and run LiteArc.exe.
Keep the data directory and the runtime libraries beside the executable.
LiteArc can store preferences and recent archives in your user profile.
'@ | Set-Content -LiteralPath (Join-Path $staging 'README.txt') -Encoding utf8
    python (Join-Path $PSScriptRoot 'flutter_windows_portable.py') --stage $staging --output $output --version $ProductVersion
    if ($LASTEXITCODE -ne 0) { throw 'Portable package verification failed.' }
} finally {
    Remove-Item -LiteralPath $workspace -Recurse -Force
}
