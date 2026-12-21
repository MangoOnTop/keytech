# Builds dist/keytech-setup.msi from installer/keytech.wxs with WiX Toolset v3.
#
# Needs: build/keytech.exe (run build.bat first) and candle.exe + light.exe on
# PATH (WiX Toolset v3, e.g. `choco install wixtoolset`, or pass -WixBin).
#
#   powershell -ExecutionPolicy Bypass -File build-msi.ps1
#   powershell -ExecutionPolicy Bypass -File build-msi.ps1 -WixBin "C:\Program Files (x86)\WiX Toolset v3.14\bin"
param(
    [string]$WixBin
)
$ErrorActionPreference = 'Stop'

$root = $PSScriptRoot
if (-not $root) { $root = (Get-Location).Path }

$exe = Join-Path $root 'build/keytech.exe'
if (-not (Test-Path $exe)) { throw 'build/keytech.exe missing - run build.bat first' }

function Find-WixTool([string]$name) {
    if ($WixBin) {
        $candidate = Join-Path $WixBin "$name.exe"
        if (Test-Path $candidate) { return $candidate }
        throw "$name.exe not found in $WixBin"
    }
    $cmd = Get-Command "$name.exe" -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    foreach ($dir in @(
            "${env:ProgramFiles(x86)}\WiX Toolset v3.14\bin",
            "${env:ProgramFiles(x86)}\WiX Toolset v3.11\bin",
            "$env:ProgramFiles\WiX Toolset v3.14\bin",
            "$env:ProgramFiles\WiX Toolset v3.11\bin")) {
        $candidate = Join-Path $dir "$name.exe"
        if (Test-Path $candidate) { return $candidate }
    }
    throw "$name.exe not found - install WiX Toolset v3 (choco install wixtoolset) or pass -WixBin"
}

# Version comes from the resource file so the MSI cannot drift from the exe.
$rc = Join-Path $root 'resource.rc'
$m = Select-String -Path $rc -Pattern 'FILEVERSION\s+([\d,]+)' | Select-Object -First 1
if (-not $m) { throw "FILEVERSION not found in $rc" }
$fields = $m.Matches[0].Groups[1].Value.Split(',')
$version = ($fields[0..2] -join '.')

$candle = Find-WixTool 'candle'
$light = Find-WixTool 'light'
$wxs = Join-Path $root 'installer/keytech.wxs'
$build = Join-Path $root 'build'
$dist = Join-Path $root 'dist'
$wixobj = Join-Path $build 'keytech.wixobj'
$msi = Join-Path $dist 'keytech-setup.msi'

New-Item -ItemType Directory -Path $build -Force | Out-Null
New-Item -ItemType Directory -Path $dist -Force | Out-Null
if (Test-Path $msi) { Remove-Item $msi -Force }

& $candle -nologo -arch x64 "-dVersion=$version" "-dRoot=$root" -out $wixobj $wxs
if ($LASTEXITCODE -ne 0) { throw "candle failed with exit code $LASTEXITCODE" }
& $light -nologo -out $msi $wixobj
if ($LASTEXITCODE -ne 0) { throw "light failed with exit code $LASTEXITCODE" }
if (-not (Test-Path $msi)) { throw 'light did not produce dist/keytech-setup.msi' }
Remove-Item $wixobj -Force -ErrorAction SilentlyContinue
Remove-Item (Join-Path $dist 'keytech-setup.wixpdb') -Force -ErrorAction SilentlyContinue

$size = [math]::Round((Get-Item $msi).Length / 1MB, 2)
Write-Output "PACKAGED dist/keytech-setup.msi ($size MB, version $version)"
