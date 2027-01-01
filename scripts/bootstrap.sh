#!/bin/sh
# Downloads the toolchain that builds bnl (toolchain.conf) into build/: the previous bnl
# release (stage0) for this computer, and LLVM + LLD (bnl-backend) for this computer and each
# --target. Each file is checked against its SHA-256. What was there before is removed first.
# Then makes src/compiler/resolve/library_files.bnl, the library built into bnl (not kept in
# git), with stage0. Then run sh scripts/build.sh (with the same --target).
#
#     sh scripts/bootstrap.sh
#     sh scripts/bootstrap.sh --target all
#     sh scripts/bootstrap.sh --target linux-x86,windows-x64
#
# Makes:
#     build/stage0/<version>/             bnl, its bnl-backend library and bnl-ld
#     build/backend/<version>/<system>/   the bnl-backend library and bnl-ld, per system
#     build/downloads/                    the downloaded files
#
# Downloads with `gh release download` when gh (the GitHub CLI) is logged in: needed while the
# repositories are private. Otherwise with curl (or wget) from the URL in toolchain.conf.
# Linux (x64, x86) and macOS (Apple Silicon, Intel). Uses only POSIX sh and common tools
# (unzip too, for a Windows --target).

set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
build="$root/build"
conf="$root/toolchain.conf"
systems="windows-x64 windows-x86 linux-x64 linux-x86 linux-arm64 macos-arm64 macos-x64"

fail() { echo "bootstrap: $*" >&2; exit 1; }

# The value of `key = value` in toolchain.conf ("" if missing); a \r (CRLF files) is dropped.
value() {
    sed -n "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*//p" "$conf" | head -n 1 | tr -d '\r' |
        sed 's/[[:space:]]*$//'
}

# This computer, as toolchain.conf names it.
case "$(uname -s)" in
    Linux) os=linux ;;
    Darwin) os=macos ;;
    *) fail "this system ($(uname -s)) is not supported; on Windows run scripts/bootstrap.ps1" ;;
esac
case "$(uname -m)" in
    x86_64 | amd64) arch=x64 ;;
    i386 | i486 | i586 | i686) arch=x86 ;;
    arm64 | aarch64) arch=arm64 ;;
    *) fail "this processor ($(uname -m)) is not supported" ;;
esac
host="$os-$arch"

# --target a,b,c or --target all (this computer is always included).
targets="$host"
add_target() {
    case " $systems " in *" $1 "*) ;; *) fail "unknown system '$1'; the systems: $systems, or all" ;; esac
    case " $targets " in *" $1 "*) ;; *) targets="$targets $1" ;; esac
}
add_targets() {
    for t in $(echo "$1" | tr ',' ' '); do
        if [ "$t" = all ]; then
            for s in $systems; do add_target "$s"; done
        else
            add_target "$t"
        fi
    done
}
while [ $# -gt 0 ]; do
    case "$1" in
        --target) [ $# -gt 1 ] || fail "--target needs systems (or all)"; add_targets "$2"; shift 2 ;;
        --target=*) add_targets "${1#--target=}"; shift ;;
        *) fail "unknown option '$1'; use --target SYSTEMS|all" ;;
    esac
done

# The bnl-backend files of a system.
names() {
    case "$1" in
        windows-*) echo "bnl-backend.dll bnl-ld.exe" ;;
        macos-*) echo "libbnl-backend.dylib bnl-ld" ;;
        *) echo "libbnl-backend.so bnl-ld" ;;
    esac
}

sha256() {
    if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d ' ' -f 1
    else shasum -a 256 "$1" | cut -d ' ' -f 1
    fi
}

use_gh=no
if command -v gh >/dev/null 2>&1 && gh auth token >/dev/null 2>&1; then use_gh=yes; fi

# get NAME SYSTEM TARGET FILE...: downloads NAME's file for SYSTEM, checks it, unpacks it into
# TARGET and checks that the FILEs are there (the first one is looked for).
get() {
    name=$1
    system=$2
    target=$3
    shift 3
    version=$(value "$name.version")
    url=$(value "$name.url")
    entry=$(value "$name.$system")
    [ -n "$version" ] && [ -n "$url" ] && [ -n "$entry" ] ||
        fail "toolchain.conf needs $name.version, $name.url and $name.$system"
    file=${entry%% *}
    want=${entry##* }
    downloads="$build/downloads"
    mkdir -p "$downloads"
    rm -f "$downloads/$file"

    echo "bootstrap: downloading $file"
    repo_tag=$(echo "$url" | sed -n 's#^https://github\.com/\([^/]*/[^/]*\)/releases/download/\([^/]*\)/$#\1 \2#p')
    if [ "$use_gh" = yes ] && [ -n "$repo_tag" ]; then
        gh release download "${repo_tag##* }" -R "${repo_tag%% *}" -p "$file" -D "$downloads" --clobber ||
            fail "gh could not download $file"
    elif command -v curl >/dev/null 2>&1; then
        curl -fsSL --retry 2 -o "$downloads/$file" "$url$file" ||
            fail "cannot download $url$file (if the repository is private: install gh and run gh auth login)"
    elif command -v wget >/dev/null 2>&1; then
        wget -q -O "$downloads/$file" "$url$file" ||
            fail "cannot download $url$file (if the repository is private: install gh and run gh auth login)"
    else
        fail "needs curl or wget (or gh) to download"
    fi

    got=$(sha256 "$downloads/$file")
    if [ "$got" != "$want" ]; then
        rm -f "$downloads/$file"
        fail "$file has SHA-256 $got, but toolchain.conf says $want"
    fi

    # Unpack, and keep the folder that has the files (the archive has one folder at the top).
    unpacked="$downloads/unpacked"
    rm -rf "$unpacked"
    mkdir -p "$unpacked"
    case "$file" in
        *.zip) command -v unzip >/dev/null 2>&1 || fail "needs unzip to unpack $file"
               unzip -q "$downloads/$file" -d "$unpacked" ;;
        *) tar -xzf "$downloads/$file" -C "$unpacked" ;;
    esac
    found=$(find "$unpacked" -type f -name "$1" | head -n 1)
    [ -n "$found" ] || fail "$file has no $1"
    mkdir -p "$target"
    cp -R "$(dirname "$found")"/. "$target"/
    rm -rf "$unpacked"
    for f in "$@"; do
        [ -f "$target/$f" ] || fail "$file has no $f"
    done
    echo "bootstrap: $name $version ($system) -> $target"
}

[ -n "$(value "stage0.$host")" ] ||
    fail "there is no bnl $(value stage0.version) for $host to start from: build bnl for it on another computer (scripts/build.sh --target $host), or use a newer stage0"
rm -rf "$build/stage0" "$build/backend" "$build/downloads"
# shellcheck disable=SC2046
get stage0 "$host" "$build/stage0/$(value stage0.version)" bnl $(names "$host")
for t in $targets; do
    # shellcheck disable=SC2046
    get backend "$t" "$build/backend/$(value backend.version)/$t" $(names "$t")
done
# The library built into bnl, made from src/library/ (the build makes it again).
(cd "$root" && "$build/stage0/$(value stage0.version)/bnl" run --color=never tools/embed_library.bnl -- \
    src/library src/compiler/resolve/library_files.bnl) ||
    fail "cannot make src/compiler/resolve/library_files.bnl"
echo "bootstrap: src/library -> src/compiler/resolve/library_files.bnl"

more=$(echo "$targets" | cut -s -d ' ' -f 2- | tr ' ' ',')
if [ -n "$more" ]; then more=" --target $more"; fi
echo "bootstrap: done. Next: sh scripts/build.sh$more"
