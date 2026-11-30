<#
.SYNOPSIS
    One command per release: bump the version, build, package, publish to GitHub.

.DESCRIPTION
    Bumps FILEVERSION/PRODUCTVERSION in resource.rc, stamps dist/README.txt,
    runs build.bat, packages dist/keytech-portable.zip, commits and pushes the
    version bump, then creates the GitHub release for v<version> and attaches
    both the portable ZIP and KeytechSetup.exe.

    Auth comes from GH_TOKEN / GITHUB_TOKEN, then `gh auth token`, then the
    credential git already pushes with. Nothing is asked for on the command line.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File release.ps1
    # 2.1.2 -> 2.1.3

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File release.ps1 -Version 2.2.0 -Notes "- New feature"

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File release.ps1 -DryRun
    # everything except the commit, push and publish
#>
[CmdletBinding()]
param(
    [string]$Version,
    [string]$Notes,
    [switch]$DryRun,
    [int]$VerifyTimeout = 120
)

# Native tools (git, gh, build.bat) write warnings to stderr, and PowerShell 5.1
# turns any stderr line into a terminating error while this is 'Stop'. Failures
# are checked through $LASTEXITCODE instead, and API calls pass -ErrorAction Stop.
$ErrorActionPreference = 'Continue'
$PSDefaultParameterValues['*:ErrorAction'] = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Add-Type -AssemblyName System.Net.Http   # not loaded by default in Windows PowerShell

$root = $PSScriptRoot
if (-not $root) { $root = (Get-Location).Path }
Set-Location $root

function Fail([string]$message) {
    Write-Host "ERROR: $message" -ForegroundColor Red
    Remove-FailedRelease
    exit 1
}

function Step([string]$message) {
    Write-Host ''
    Write-Host "== $message" -ForegroundColor Cyan
}

function Write-TextFile([string]$path, [string]$text) {
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($path, $text, $utf8)
}

function Get-GitHubToken {
    foreach ($candidate in @($env:GH_TOKEN, $env:GITHUB_TOKEN)) {
        if ($candidate) { return $candidate.Trim() }
    }
    if (Get-Command gh -ErrorAction SilentlyContinue) {
        $fromGh = & gh auth token 2>$null
        if ($LASTEXITCODE -eq 0 -and $fromGh) { return $fromGh.Trim() }
    }
    # PowerShell's own stdin piping reaches git as something it cannot parse
    # ("credential missing protocol field"), so hand it a file instead.
    $question = [System.IO.Path]::GetTempFileName()
    try {
        $ascii = New-Object System.Text.ASCIIEncoding
        [System.IO.File]::WriteAllText($question, "protocol=https`r`nhost=github.com`r`n`r`n", $ascii)
        $answer = & cmd /c "git credential fill < `"$question`""
        foreach ($line in @($answer)) {
            if ("$line" -like 'password=*') { return "$line".Substring(9).Trim() }
        }
    }
    finally {
        Remove-Item -LiteralPath $question -Force -ErrorAction SilentlyContinue
    }
    return $null
}

function Assert-Exit([string]$what) {
    if ($LASTEXITCODE -ne 0) { Fail "$what failed with exit code $LASTEXITCODE" }
}

function Send-Asset([string]$token, [string]$url, [string]$path, [string]$contentType) {
    $client = New-Object System.Net.Http.HttpClient
    try {
        $client.DefaultRequestHeaders.Authorization =
            New-Object System.Net.Http.Headers.AuthenticationHeaderValue('Bearer', $token)
        $client.DefaultRequestHeaders.UserAgent.ParseAdd('keytech-release')
        $bytes = [System.IO.File]::ReadAllBytes($path)
        $content = [System.Net.Http.ByteArrayContent]::new($bytes)
        $content.Headers.ContentType = [System.Net.Http.Headers.MediaTypeHeaderValue]::new($contentType)
        $response = $client.PostAsync($url, $content).GetAwaiter().GetResult()
        $body = $response.Content.ReadAsStringAsync().GetAwaiter().GetResult()
        if (-not $response.IsSuccessStatusCode) {
            throw "HTTP $([int]$response.StatusCode) for $path`: $body"
        }
        Write-Host ("   uploaded {0} ({1:N0} bytes)" -f (Split-Path $path -Leaf), (Get-Item $path).Length)
    }
    finally {
        $client.Dispose()
    }
}

# ---------------------------------------------------------------- download check
# The latest/download URL is served through a redirect that can keep pointing at
# the previous release's asset for a while after publishing. Download the asset,
# compare its SHA-256 with the file just uploaded, and only report success once
# they match.
function Save-Download([string]$url, [string]$path) {
    $client = New-Object System.Net.Http.HttpClient
    try {
        $client.DefaultRequestHeaders.UserAgent.ParseAdd('keytech-release')
        $client.Timeout = [TimeSpan]::FromSeconds(60)
        $response = $client.GetAsync($url).GetAwaiter().GetResult()
        $finalUrl = $response.RequestMessage.RequestUri.AbsoluteUri
        if (-not $response.IsSuccessStatusCode) {
            throw "HTTP $([int]$response.StatusCode) from $finalUrl"
        }
        $stream = $response.Content.ReadAsStreamAsync().GetAwaiter().GetResult()
        $file = [System.IO.File]::Create($path)
        try { $stream.CopyTo($file) } finally { $file.Dispose(); $stream.Dispose() }
        return $finalUrl
    }
    finally {
        $client.Dispose()
    }
}

function Wait-LatestAsset([string]$url, [string]$expectedPath) {
    $name = Split-Path $expectedPath -Leaf
    $expected = (Get-FileHash -Algorithm SHA256 -Path $expectedPath).Hash.ToLower()
    $deadline = (Get-Date).AddSeconds($VerifyTimeout)
    $temp = [System.IO.Path]::GetTempFileName()
    $attempt = 0
    $last = 'never downloaded'
    try {
        while ($true) {
            $attempt++
            try {
                $finalUrl = Save-Download $url $temp
                $actual = (Get-FileHash -Algorithm SHA256 -Path $temp).Hash.ToLower()
                if ($actual -eq $expected) {
                    Write-Host ("   {0} matches after {1} attempt(s): sha256 {2}" -f $name, $attempt, $actual)
                    return $true
                }
                $shortUrl = if ($finalUrl.Length -gt 110) { $finalUrl.Substring(0, 110) + '...' } else { $finalUrl }
                $last = "sha256 $actual from $shortUrl"
                Write-Host ("   {0} is still stale (attempt {1}): {2}" -f $name, $attempt, $last) -ForegroundColor Yellow
            }
            catch {
                $last = $_.Exception.Message
                Write-Host ("   {0} download failed (attempt {1}): {2}" -f $name, $attempt, $last) -ForegroundColor Yellow
            }
            if ((Get-Date) -ge $deadline) { break }
            Start-Sleep -Seconds 5
        }
    }
    finally {
        Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue
    }
    Write-Host ("   {0} did NOT match within {1}s. expected sha256 {2}, got {3}" -f $name, $VerifyTimeout, $expected, $last) -ForegroundColor Red
    return $false
}

# ---------------------------------------------------------------- cleanup
# Armed the moment a draft release exists and disarmed only once that release is
# published. Any failure in between removes the draft and the tag it created, so
# a broken run cannot leave a half-published release (or its tag) on GitHub.
$script:draftReleaseId = $null
$script:published = $false
$script:cleanupTag = $null
$script:cleanupApiBase = $null
$script:cleanupHeaders = $null
$script:cleanupPage = $null
$script:cleaningUp = $false

function Remove-FailedRelease {
    if (-not $script:draftReleaseId -or $script:published) { return }
    # Guard against the trap re-entering here if a delete call itself throws.
    if ($script:cleaningUp) { return }
    $script:cleaningUp = $true
    try {

    $id = $script:draftReleaseId
    $cleanupTag = $script:cleanupTag
    $apiBase = $script:cleanupApiBase
    $headers = $script:cleanupHeaders
    $problems = @()

    Write-Host ''
    Write-Host "Cleaning up the failed $cleanupTag release" -ForegroundColor Yellow

    try {
        $null = Invoke-RestMethod -Uri "$apiBase/releases/$id" -Method Delete -Headers $headers
        Write-Host "   deleted draft release $id"
    }
    catch {
        $status = $null
        if ($_.Exception.Response) { $status = [int]$_.Exception.Response.StatusCode }
        if ($status -eq 404) { Write-Host "   draft release $id was already gone" }
        else { $problems += "draft release $id`: $($_.Exception.Message)" }
    }

    if ($cleanupTag) {
        try {
            $null = Invoke-RestMethod -Uri "$apiBase/git/refs/tags/$cleanupTag" -Method Delete -Headers $headers
            Write-Host "   deleted tag $cleanupTag"
        }
        catch {
            $status = $null
            if ($_.Exception.Response) { $status = [int]$_.Exception.Response.StatusCode }
            # A draft release has no tag yet, so 404 and GitHub's 422
            # 'Reference does not exist' both mean there is nothing to delete.
            if ($status -eq 404 -or $status -eq 422) { Write-Host "   tag $cleanupTag was not on the remote" }
            else { $problems += "tag $cleanupTag`: $($_.Exception.Message)" }
        }
    }

    if ($problems.Count -gt 0) {
        Write-Host "   cleanup incomplete: $($problems -join '; ')" -ForegroundColor Red
        if ($script:cleanupPage) {
            Write-Host "   remove it by hand: $($script:cleanupPage)  and  $($script:cleanupPage)/releases/tag/$cleanupTag" -ForegroundColor Yellow
        }
    }
    else {
        Write-Host '   nothing was left behind on GitHub; run the script again' -ForegroundColor Yellow
        $script:draftReleaseId = $null
    }
    }
    finally {
        # Never leave the guard armed once cleanup has had its turn.
        $script:cleaningUp = $false
    }
}

# Powershell 5.1 makes uncaught terminating errors abort the script; trap gives
# them the same cleanup as an explicit Fail so nothing is skipped.
trap {
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    Remove-FailedRelease
    exit 1
}

# ---------------------------------------------------------------- preflight
Step 'Preflight'

$dirty = @(git status --porcelain --untracked-files=no)
if ($dirty.Count -gt 0) {
    Fail "working tree is not clean, commit or stash first:`n$($dirty -join "`n")"
}

$remoteUrl = (git remote get-url origin).Trim()
if ($remoteUrl -notmatch 'github\.com[:/](?<owner>[^/]+)/(?<repo>[^/]+?)(?:\.git)?/?$') {
    Fail "origin is not a github.com URL: $remoteUrl"
}
$owner = $Matches['owner']
$repo = $Matches['repo']

$rcPath = Join-Path $root 'resource.rc'
if (-not (Test-Path $rcPath)) { Fail 'resource.rc not found' }
$rcText = Get-Content -Path $rcPath -Raw

$match = [regex]::Match($rcText, 'FILEVERSION\s+(\d+),(\d+),(\d+)')
if (-not $match.Success) { Fail 'FILEVERSION not found in resource.rc' }
$current = '{0}.{1}.{2}' -f $match.Groups[1].Value, $match.Groups[2].Value, $match.Groups[3].Value

if ($Version) {
    $newVersion = $Version.TrimStart('v', 'V')
    if ($newVersion -notmatch '^\d+\.\d+\.\d+$') { Fail "version must look like 2.1.3, got '$Version'" }
}
else {
    $pieces = $current.Split('.')
    $newVersion = '{0}.{1}.{2}' -f $pieces[0], $pieces[1], ([int]$pieces[2] + 1)
}
if ($newVersion -eq $current) { Fail "version $newVersion is already the current version, pass -Version" }

$tag = "v$newVersion"
$csvVersion = ($newVersion.Split('.') -join ',') + ',0'
$dottedVersion = "$newVersion.0"
Write-Host "   $current -> $newVersion ($owner/$repo, tag $tag)"
if ($DryRun) { Write-Host '   DRY RUN: nothing will be committed, pushed or published' -ForegroundColor Yellow }

# Release notes are collected before the bump commit exists, so they describe the change.
$previousTag = (git describe --tags --abbrev=0 2>$null | Select-Object -First 1)  # silent when no tag exists yet
$range = if ($previousTag) { "$previousTag..HEAD" } else { 'HEAD' }
$changelog = @(git log --no-merges --pretty=format:'- %s' $range 2>$null)
if ($changelog.Count -eq 0) { $changelog = @('- Maintenance build') }
if ($changelog[0] -like 'Release v*') { $changelog = @($changelog | Select-Object -Skip 1) }

# ---------------------------------------------------------------- bump
Step "Bumping to $newVersion"

$bumped = [regex]::Replace($rcText, '(FILEVERSION|PRODUCTVERSION)(\s+)[\d,]+', {
        param($m) $m.Groups[1].Value + $m.Groups[2].Value + $csvVersion
    })
$bumped = [regex]::Replace($bumped, '("(?:File|Product)Version"\s*,\s*")[\d.]+(")', {
        param($m) $m.Groups[1].Value + $dottedVersion + $m.Groups[2].Value
    })
Write-TextFile $rcPath $bumped
Write-Host "   resource.rc -> $dottedVersion"

$shippedReadme = Join-Path $root 'dist/README.txt'
if (Test-Path $shippedReadme) {
    $text = [regex]::Replace((Get-Content -Path $shippedReadme -Raw), 'KEYTECH \d+\.\d+\.\d+', "KEYTECH $newVersion")
    Write-TextFile $shippedReadme $text
    Write-Host '   dist/README.txt version line updated'
}

# ---------------------------------------------------------------- build
Step 'Building'
& cmd /c (Join-Path $root 'build.bat')
Assert-Exit 'build.bat'

$exePath = Join-Path $root 'build/keytech.exe'
if (-not (Test-Path $exePath)) { Fail 'build/keytech.exe was not produced' }
$reported = (Get-Item $exePath).VersionInfo.FileVersion
if ($reported -notlike "$newVersion*") {
    Fail "build/keytech.exe reports version $reported, expected $dottedVersion - the exe is stale"
}
Write-Host "   build/keytech.exe reports $reported"

# ---------------------------------------------------------------- package
Step 'Packaging'
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root 'package.ps1')
Assert-Exit 'package.ps1'

$zipPath = Join-Path $root 'dist/keytech-portable.zip'
$setupPath = Join-Path $root 'build/KeytechSetup.exe'
foreach ($asset in @($zipPath, $setupPath)) {
    if (-not (Test-Path $asset)) { Fail "missing release asset $asset" }
}
$zipHash = (Get-FileHash -Algorithm SHA256 -Path $zipPath).Hash.ToLower()
Write-Host "   dist/keytech-portable.zip sha256 $zipHash"

if ($DryRun) {
    Write-Host ''
    Write-Host "DRY RUN complete. resource.rc and dist/README.txt are modified locally;" -ForegroundColor Yellow
    Write-Host 'nothing was committed, pushed or published. Discard with: git checkout -- resource.rc dist/README.txt' -ForegroundColor Yellow
    exit 0
}

# ---------------------------------------------------------------- publish
Step 'Publishing'

$token = Get-GitHubToken
if (-not $token) { Fail 'no GitHub token: set GH_TOKEN, run gh auth login, or make git push work' }
$headers = @{
    Authorization          = "Bearer $token"
    Accept                 = 'application/vnd.github+json'
    'X-GitHub-Api-Version' = '2022-11-28'
    'User-Agent'           = 'keytech-release'
}
$apiBase = "https://api.github.com/repos/$owner/$repo"

try {
    $null = Invoke-RestMethod -Uri "$apiBase/releases/tags/$tag" -Headers $headers -Method Get -ErrorAction Stop
    Fail "release $tag already exists on GitHub"
}
catch {
    $status = $null
    if ($_.Exception.Response) { $status = [int]$_.Exception.Response.StatusCode }
    if ($status -and $status -ne 404) { Fail "could not check for an existing $tag release: $($_.Exception.Message)" }
}

git add -- resource.rc dist/README.txt
Assert-Exit 'git add'
git commit -m "Release $tag" -m "Bump resource.rc to $dottedVersion for the $tag build. The portable ZIP and installer are release assets, not tracked files."
Assert-Exit 'git commit'
git push origin HEAD
Assert-Exit 'git push'

$defaultNotes = @"
Bump the version to $newVersion and publish the builds.

## Install
- **KeytechSetup.exe** - installs the app and offers the ViGEmBus driver if it is missing.
- **keytech-portable.zip** - no installer: extract, run ``keytech.exe``. Includes a plain-language README.txt covering setup, hotkeys, troubleshooting and uninstall.

Both builds are unsigned. SmartScreen offers "More info > Run anyway"; Smart App Control may refuse the file outright, in which case build from source (``build.bat``).

Windows 10/11 x64 only - the app talks to the ViGEmBus kernel driver, so there is no macOS or Linux build.

F9 pauses input, F10 toggles the overlay.
"@
$body = if ($Notes) { $Notes } else { (($changelog -join "`n") + "`n`n" + $defaultNotes) }

$payload = @{
    tag_name         = $tag
    target_commitish = 'main'
    name             = "KEYTECH $newVersion"
    body             = $body
    draft            = $true   # published only after both assets are attached
    prerelease       = $false
} | ConvertTo-Json -Depth 5

try {
    $release = Invoke-RestMethod -Uri "$apiBase/releases" -Method Post -Headers $headers -ErrorAction Stop `
        -ContentType 'application/json' -Body ([System.Text.Encoding]::UTF8.GetBytes($payload))
}
catch {
    Fail "creating the $tag release failed: $($_.Exception.Message)"
}
$script:draftReleaseId = $release.id
$script:cleanupTag = $tag
$script:cleanupApiBase = $apiBase
$script:cleanupHeaders = $headers
$script:cleanupPage = "https://github.com/$owner/$repo"
Write-Host "   draft release created: $($release.html_url)"

$uploadBase = "https://uploads.github.com/repos/$owner/$repo/releases/$($release.id)/assets"
try {
    Send-Asset $token "${uploadBase}?name=keytech-portable.zip&label=Portable+build" $zipPath 'application/zip'
    Send-Asset $token "${uploadBase}?name=KeytechSetup.exe&label=Windows+installer" $setupPath 'application/octet-stream'
}
catch {
    Fail "an asset upload failed for $tag`: $($_.Exception.Message)`nThe draft release and its tag will be removed, so you can fix the problem and run the script again."
}

try {
    # Not $published: that is the same variable as $script:published, and setting
    # the flag below would overwrite the response object with $true.
    $publishedRelease = Invoke-RestMethod -Uri "$apiBase/releases/$($release.id)" -Method Patch -Headers $headers -ErrorAction Stop `
        -ContentType 'application/json' -Body ([System.Text.Encoding]::UTF8.GetBytes((@{
                    draft       = $false
                    make_latest = 'true'
                } | ConvertTo-Json)))
}
catch {
    Fail "publishing the $tag release failed: $($_.Exception.Message)"
}
$script:published = $true   # from here on a failure must not delete the live release
Write-Host "   release published: $($publishedRelease.html_url)"

# ---------------------------------------------------------------- verify
# Published does not mean the download links serve the new bytes yet. Poll both
# until their SHA-256 matches what was uploaded, and fail the run otherwise so a
# stale link cannot pass silently.
Step 'Verifying the latest download links'

$downloadBase = "https://github.com/$owner/$repo/releases/latest/download"
$portableOk = Wait-LatestAsset "$downloadBase/keytech-portable.zip" $zipPath
$installerOk = Wait-LatestAsset "$downloadBase/KeytechSetup.exe" $setupPath

if (-not $portableOk -or -not $installerOk) {
    Write-Host ''
    Write-Host "WARNING: $tag is published, but its latest download links are serving stale bytes." -ForegroundColor Red
    if (-not $portableOk) { Write-Host "   portable:  $downloadBase/keytech-portable.zip" -ForegroundColor Red }
    if (-not $installerOk) { Write-Host "   installer: $downloadBase/KeytechSetup.exe" -ForegroundColor Red }
    Write-Host '   The release itself is fine; GitHub''s CDN is lagging. Check the link again in a few minutes or use the tagged URL:' -ForegroundColor Yellow
    Write-Host "   https://github.com/$owner/$repo/releases/tag/$tag" -ForegroundColor Yellow
    exit 1
}

Write-Host ''
Write-Host "RELEASED $tag" -ForegroundColor Green
Write-Host "   page:      $($publishedRelease.html_url)"
Write-Host "   portable:  $downloadBase/keytech-portable.zip"
Write-Host "   installer: $downloadBase/KeytechSetup.exe"
