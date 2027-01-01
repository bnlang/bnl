<#
.SYNOPSIS
    Downloads the toolchain that builds bnl (toolchain.conf) into build\: the previous bnl
    release (stage0) for this computer, and LLVM + LLD (bnl-backend) for this computer and each
    --target. Each file is checked against its SHA-256. What was there before is removed first.
    Then makes src\compiler\resolve\library_files.bnl, the library built into bnl (not kept in
    git), with stage0. Then run .\scripts\build.ps1 (with the same --target).

.DESCRIPTION
    Makes:
      build\stage0\<version>\              bnl.exe, bnl-backend.dll, bnl-ld.exe of the release
      build\backend\<version>\<system>\    the bnl-backend library and bnl-ld, per system
      build\downloads\                     the downloaded files

    Downloads with `gh release download` when gh (the GitHub CLI) is logged in: needed while
    the repositories are private. Otherwise from the URL in toolchain.conf.

.EXAMPLE
    .\scripts\bootstrap.ps1
    .\scripts\bootstrap.ps1 --target all
    .\scripts\bootstrap.ps1 --target linux-x64,windows-x86
#>

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue' # the progress bar makes downloads very slow
$root = Split-Path -Parent $PSScriptRoot
$build = Join-Path $root 'build'
$systems = 'windows-x64', 'windows-x86', 'linux-x64', 'linux-x86', 'linux-arm64', 'macos-arm64', 'macos-x64'

# toolchain.conf: `key = value` lines; # starts a comment.
$conf = @{}
foreach ($line in Get-Content (Join-Path $root 'toolchain.conf')) {
    if ($line -match '^\s*([A-Za-z0-9._-]+)\s*=\s*(.*?)\s*$') { $conf[$Matches[1]] = $Matches[2] }
}

$hostSystem = if ([Environment]::Is64BitOperatingSystem) { 'windows-x64' } else { 'windows-x86' }

# --target a,b,c or --target all (this computer is always included).
$targets = @($hostSystem)
for ($i = 0; $i -lt $args.Count; $i++) {
    $a = "$($args[$i])"
    $list = $null
    if ($a -eq '--target' -and $i + 1 -lt $args.Count) { $i++; $list = "$($args[$i])" }
    elseif ($a.StartsWith('--target=')) { $list = $a.Substring(9) }
    else { throw "bootstrap: unknown option '$a'; use --target SYSTEMS|all" }
    foreach ($t in $list -split ',') {
        $t = $t.Trim()
        $names = if ($t -eq 'all') { $systems } else { @($t) }
        foreach ($n in $names) {
            if ($systems -notcontains $n) { throw "bootstrap: unknown system '$n'; the systems: $($systems -join ', '), or all" }
            if ($targets -notcontains $n) { $targets += $n }
        }
    }
}

# Runs a program; what it writes to stderr is not an error (PowerShell 5.1 would stop on it).
function Invoke-Native([scriptblock]$command) {
    $saved = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try { & $command } finally { $ErrorActionPreference = $saved }
}

# gh, if it is installed and logged in (`gh auth token`: only the active account counts).
$useGh = $false
if (Get-Command gh -ErrorAction SilentlyContinue) {
    Invoke-Native { & gh auth token *> $null }
    $useGh = ($LASTEXITCODE -eq 0)
}

# The bnl-backend files of a system.
function Get-Names([string]$system) {
    if ($system.StartsWith('windows')) { return @('bnl-backend.dll', 'bnl-ld.exe') }
    if ($system.StartsWith('macos')) { return @('libbnl-backend.dylib', 'bnl-ld') }
    return @('libbnl-backend.so', 'bnl-ld')
}

# Downloads <name>'s file for `system` into build\downloads, checks it, unpacks it into
# `target` and checks that the `needed` files are there.
function Get-Part([string]$name, [string]$system, [string]$target, [string[]]$needed) {
    $version = $conf["$name.version"]
    $url = $conf["$name.url"]
    $entry = $conf["$name.$system"]
    if (-not $version -or -not $url -or -not $entry) {
        throw "bootstrap: toolchain.conf needs $name.version, $name.url and $name.$system"
    }
    $file, $sha = -split $entry
    $downloads = Join-Path $build 'downloads'
    New-Item -ItemType Directory -Force $downloads | Out-Null
    $path = Join-Path $downloads $file
    Remove-Item $path -Force -ErrorAction SilentlyContinue

    Write-Host "bootstrap: downloading $file"
    if ($useGh -and $url -match '^https://github\.com/([^/]+/[^/]+)/releases/download/([^/]+)/$') {
        $repo, $tag = $Matches[1], $Matches[2]
        Invoke-Native { & gh release download $tag -R $repo -p $file -D $downloads --clobber 2>&1 | Out-Null }
        if ($LASTEXITCODE -ne 0) { throw "bootstrap: gh could not download $file" }
    } else {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        try {
            Invoke-WebRequest -UseBasicParsing -Uri "$url$file" -OutFile $path
        } catch {
            throw ("bootstrap: cannot download $url$file ($($_.Exception.Message)).`n" +
                   "If the repository is private, install gh (the GitHub CLI) and run: gh auth login")
        }
    }

    $hash = (Get-FileHash $path -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($hash -ne $sha.ToLowerInvariant()) {
        Remove-Item $path
        throw "bootstrap: $file has SHA-256 $hash, but toolchain.conf says $sha"
    }

    # Unpack, and keep the folder that has the files (the archive has one folder at the top).
    $unpacked = Join-Path $downloads 'unpacked'
    Remove-Item -Recurse -Force $unpacked -ErrorAction SilentlyContinue
    New-Item -ItemType Directory -Force $unpacked | Out-Null
    if ($file.EndsWith('.zip')) {
        Expand-Archive $path $unpacked
    } else {
        # Windows' own tar (another one on the PATH, as Git's, reads `C:` as a computer's name)
        $tar = Join-Path $env:SystemRoot 'System32\tar.exe'
        if (-not (Test-Path $tar)) { $tar = 'tar' }
        Invoke-Native { & $tar -xzf $path -C $unpacked }
        if ($LASTEXITCODE -ne 0) { throw "bootstrap: cannot unpack $file" }
    }
    $found = Get-ChildItem -Recurse -File -Filter $needed[0] $unpacked | Select-Object -First 1
    if (-not $found) { throw "bootstrap: $file has no $($needed[0])" }
    New-Item -ItemType Directory -Force $target | Out-Null
    Copy-Item (Join-Path $found.DirectoryName '*') $target -Recurse -Force
    Remove-Item -Recurse -Force $unpacked
    foreach ($n in $needed) {
        if (-not (Test-Path (Join-Path $target $n))) { throw "bootstrap: $file has no $n" }
    }
    Write-Host "bootstrap: $name $version ($system) -> $target"
}

foreach ($dir in 'stage0', 'backend', 'downloads') {
    Remove-Item -Recurse -Force (Join-Path $build $dir) -ErrorAction SilentlyContinue
}
Get-Part 'stage0' $hostSystem (Join-Path $build "stage0\$($conf['stage0.version'])") (@('bnl.exe') + (Get-Names $hostSystem))
foreach ($t in $targets) {
    Get-Part 'backend' $t (Join-Path $build "backend\$($conf['backend.version'])\$t") (Get-Names $t)
}
# The library built into bnl, made from src\library\ (the build makes it again).
$stage0 = Join-Path $build "stage0\$($conf['stage0.version'])\bnl.exe"
Push-Location $root
try {
    Invoke-Native { & $stage0 run --color=never tools/embed_library.bnl -- src/library src/compiler/resolve/library_files.bnl }
    if ($LASTEXITCODE -ne 0) { throw "bootstrap: cannot make src/compiler/resolve/library_files.bnl" }
} finally { Pop-Location }
Write-Host "bootstrap: src/library -> src/compiler/resolve/library_files.bnl"

$more = if ($targets.Count -gt 1) { " --target $(($targets | Select-Object -Skip 1) -join ',')" } else { '' }
Write-Host "bootstrap: done. Next: .\scripts\build.ps1$more"
