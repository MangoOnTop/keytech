# Packages the compiled build into dist/keytech-<version>-portable.zip.
# Run from anywhere:  powershell -ExecutionPolicy Bypass -File package.ps1
$ErrorActionPreference = 'Stop'

$root = $PSScriptRoot
if (-not $root) { $root = (Get-Location).Path }

# Version comes from the resource file so the name cannot drift from the exe.
$rc = Join-Path $root 'resource.rc'
$m = Select-String -Path $rc -Pattern 'FILEVERSION\s+([\d,]+)' | Select-Object -First 1
if (-not $m) { throw "FILEVERSION not found in $rc" }
$fields = $m.Matches[0].Groups[1].Value.Split(',')
$version = ($fields[0..2] -join '.')

$exe = Join-Path $root 'build/keytech.exe'
if (-not (Test-Path $exe)) { throw "build/keytech.exe missing - run build.bat first" }

$dist = Join-Path $root 'dist'
$name = "keytech-$version-portable"
$stage = Join-Path $dist $name
$zip = Join-Path $dist "$name.zip"

if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
if (Test-Path $zip) { Remove-Item $zip -Force }
New-Item -ItemType Directory -Path $stage -Force | Out-Null

foreach ($pair in @(
    @('build/keytech.exe', 'keytech.exe'),
    @('build/config.json', 'config.json'),
    @('build/icon.ico',   'icon.ico'),
    @('dist/README.txt',  'README.txt'),
    @('LICENSE',          'LICENSE'))) {
    $src = Join-Path $root $pair[0]
    if (-not (Test-Path $src)) { throw "missing $($pair[0])" }
    Copy-Item $src (Join-Path $stage $pair[1])
}

Compress-Archive -Path $stage -DestinationPath $zip -CompressionLevel Optimal
Remove-Item $stage -Recurse -Force

$size = [math]::Round((Get-Item $zip).Length / 1MB, 2)
Write-Output "PACKAGED dist/$name.zip ($size MB)"
