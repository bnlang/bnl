# Builds bnl: runs tools/build.bnl with stage0, the bnl that scripts/bootstrap.ps1 downloaded.
# The options go to it (see docs/compiler/building.md):
#
#     .\scripts\build.ps1                               this computer: stage1 -> 2 -> 3, check, tests
#     .\scripts\build.ps1 --target all                  and stage2 for every other system (tested where it runs)
#     .\scripts\build.ps1 --target linux-x64,windows-x86
#     .\scripts\build.ps1 --skip-tests                  build only
#     .\scripts\build.ps1 --quick                       stage1 only, tested: for trying a change

$root = Split-Path -Parent $PSScriptRoot
$conf = Get-Content (Join-Path $root 'toolchain.conf') | Where-Object { $_ -match '^\s*stage0\.version\s*=\s*(\S+)' } | Select-Object -First 1
if (-not $conf) { Write-Host 'build: toolchain.conf has no stage0.version'; exit 1 }
$null = $conf -match '^\s*stage0\.version\s*=\s*(\S+)'
$bnl = Join-Path $root "build\stage0\$($Matches[1])\bnl.exe"
if (-not (Test-Path $bnl)) { Write-Host "build: $bnl is missing: run .\scripts\bootstrap.ps1 first"; exit 1 }

Push-Location $root
try { & $bnl run tools\build.bnl -- @args; $code = $LASTEXITCODE } finally { Pop-Location }
exit $code
