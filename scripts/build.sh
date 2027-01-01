#!/bin/sh
# Builds bnl: runs tools/build.bnl with stage0, the bnl that scripts/bootstrap.sh downloaded.
# The options go to it (see docs/compiler/building.md):
#
#     sh scripts/build.sh                               this computer: stage1 -> 2 -> 3, check, tests
#     sh scripts/build.sh --target all                  and stage2 for every other system (tested where it runs)
#     sh scripts/build.sh --target linux-x86,windows-x64
#     sh scripts/build.sh --skip-tests                  build only
#     sh scripts/build.sh --quick                       stage1 only, tested: for trying a change

set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
version=$(sed -n 's/^[[:space:]]*stage0\.version[[:space:]]*=[[:space:]]*//p' "$root/toolchain.conf" |
    head -n 1 | tr -d '\r' | sed 's/[[:space:]]*$//')
bnl="$root/build/stage0/$version/bnl"
[ -x "$bnl" ] || { echo "build: $bnl is missing: run sh scripts/bootstrap.sh first" >&2; exit 1; }
cd "$root"
exec "$bnl" run tools/build.bnl -- "$@"
