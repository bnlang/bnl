# Building bnl

How the Bnlang compiler, `bnl`, is built: it is written in Bnlang, so it needs a Bnlang
compiler to build it. This file says which one, how to build, the rules that keep the chain
working, and what to do when something breaks.

## The stages

| Name | What it is | Built by |
|---|---|---|
| **stage0** | a previous `bnl` release, downloaded (`toolchain.conf` names it) | — |
| **stage1** | `bnl` from this source | stage0 |
| **stage2** | `bnl` from this source | stage1 |
| **stage3** | `bnl` from this source | stage2 |

stage1 is built by an older compiler, so it may differ from a compiler built by itself.
stage2 is built by this source's compiler; so is stage3. **stage2 and stage3 must be
identical, byte for byte** (bnl links with `/Brepro`, so equal inputs give an equal .exe).
If they differ, the compiler does not compile itself the same way twice: a bug.

The release is stage2 (or stage3: the same file).

## Building from a release (the normal way)

Needs only the previous release and this repository: no other compiler, no Visual Studio, no CMake.

```powershell
.\scripts\bootstrap.ps1   # download the toolchain into build\
.\scripts\build.ps1       # stage0 → stage1 → stage2 → stage3, check, tests
```

On Linux and macOS: `sh scripts/bootstrap.sh` and `sh scripts/build.sh`, the same steps.

`bootstrap` downloads: it removes `build/stage0/`, `build/backend/` and
`build/downloads/`, downloads the files `toolchain.conf` names, checks each against its
SHA-256 and unpacks them. Then it makes `src/compiler/resolve/library_files.bnl` with stage0
(the library built into bnl; not kept in git, see [library.md](library.md)), so the compiler's
source can be checked before the first build. Run it once, and again when `toolchain.conf`
changes. While the repositories are private it downloads with [gh](https://cli.github.com) (logged in:
`gh auth login`); otherwise with curl (wget on Linux, PowerShell on Windows).

`build` downloads nothing. It runs `tools/build.bnl` with stage0, which:

1. checks that the source has LF line endings;
2. embeds the library (stage0 runs `tools/embed_library.bnl`);
3. builds stage1 (by stage0), stage2 (by stage1) and stage3 (by stage2), all `--release`, for
   this computer, each with the bnl-backend files next to it;
4. checks that stage2 and stage3 are identical;
5. builds stage2 for each `--target`, by this computer's stage2;
6. runs `tools/test.bnl` and `tools/test_packages.bnl` with this computer's stage2, and prints
   a summary.

Options (the same for `bootstrap`, except the last two):

| Option | |
|---|---|
| `--target all`, `--target linux-x64,windows-x86` | also these systems (`bootstrap`: their bnl-backend files) |
| `--skip-tests` | build only |
| `--quick` | stage1 only, tested: for trying a change; no stage2 == stage3 check |

Only this computer's system is tested. Each `--target` system is built; test it on that
system (before a release: every one, with its release file).

The result:

```
build/
  downloads/                   the downloaded files
  stage0/<version>/            the previous release (this computer)
  backend/<version>/<system>/  LLVM + LLD, for this computer and each --target
  stage1/<system>/             this computer only
  stage2/<system>/             this computer and each --target: what is used and released
  stage3/<system>/             this computer only: the check
```

The systems: `windows-x64`, `windows-x86`, `linux-x64`, `linux-x86`, `linux-arm64`,
`macos-arm64`, `macos-x64`. stage0 uses the LLVM files in its own release; the stages get theirs
from bnl-backend.

`linux-arm64` (64-bit ARM Linux: a Raspberry Pi 4 or 5 with a 64-bit system, ARM servers) is
built on another computer with `--target linux-arm64`; it is tested on an ARM64 Linux, or on an
x64 Linux through QEMU (`qemu-aarch64 -L /usr/aarch64-linux-gnu build/stage2/linux-arm64/bnl run
tools/test.bnl`, with `sudo apt install qemu-user libc6-arm64-cross`). Until a release has a
`linux-arm64` file, an ARM64 Linux has no stage0 to start from.

### `toolchain.conf`

```
stage0.version = 4.0.0
stage0.url = https://github.com/bnlang/bnl/releases/download/v4.0.0/
stage0.windows-x64 = bnl-4.0.0-windows-x64.zip <SHA-256>
...one line per system
backend.version = 1.0.0
backend.url = https://github.com/bnlang/bnl-backend/releases/download/v1.0.0/
backend.windows-x64 = bnl-backend-1.0.0-windows-x64.zip <SHA-256>
...one line per system
```

Plain `key = value` lines (`#` starts a comment), so PowerShell, `sh` and Bnlang read it with
nothing installed. Each file is downloaded from `<url><file>` and checked against its
SHA-256. `stage0.*` is the previous release; `backend.*` is the bnl-backend release for
stage1 and later, whose files every bnl release ships. The file changes only on purpose, in
its own commit ("stage0: 4.0.0"), after a new release.

## Building from nothing (bnl0)

`bnl0` is the first compiler, in the **bnl-bootstrap** repository. It is
**frozen**: it only builds the source of `v0.1.0`. Use it only if no release can be used
(all copies lost), or to check the releases (below).

```
bnl0 ──builds──> v0.1.0 ──builds──> v0.2.0 ──builds──> … ──> today's bnl
```

1. Check out both repositories at tag `v0.1.0` with LF line endings (see "Line endings") and
   build bnl-bootstrap (see its README), or take `bnl0.exe` from bnl-bootstrap's `v0.1.0`
   release: it makes `bnl.exe` 0.1.0.
2. With it as stage0, build each later release in order (check out its tag, build, use the
   result as the next stage0), up to the source you want.

The rules below make sure every step of this chain works.

## Line endings

The sources must have LF line endings. A multi-line string in a `.bnl` file is compiled as
written, so with CRLF endings (what Git for Windows makes by default, `core.autocrlf=true`)
the compiled bnl differs from the release. `.gitattributes` (`eol=lf`) makes every checkout
LF, and the build (`tools/build.bnl`) stops if it finds CRLF.

Tag `v0.1.0` has no `.gitattributes` yet: check it out with

```
git clone -c core.autocrlf=false --branch v0.1.0 https://github.com/bnlang/bnl
```

(and the same for bnl-bootstrap). Checked: bnl0 from its release zip, with an LF checkout of
`v0.1.0`, gives stage2 == stage3 == the released `bnl.exe`, byte for byte.

## The rules

### 1. The compiler's source may use only what stage0 understands

stage1 is compiled by stage0, an older compiler. So `src/compiler/` may use a new language
feature, or a new library function, only once a release that has it is stage0:

1. Add the feature (or library function) to bnl, with tests. Do not use it in `src/compiler/`.
2. Release.
3. Set `stage0.*` in `toolchain.conf` to that release.
4. Now `src/compiler/` may use it.

The library counts too: bnl has the library built in (`src/compiler/resolve/library_files.bnl`,
made from `src/library/` by `tools/embed_library.bnl`), and stage0 compiles the compiler with
**its own** library. The same holds for `tools/build.bnl` and `tools/embed_library.bnl`,
which stage0 runs. The other tools and the tests are compiled by the new bnl, so they may use new
things at once.

### 2. One LLVM per release

bnl uses LLVM through [bnl-backend](https://github.com/bnlang/bnl-backend): LLVM's C
functions (`bnl-backend.dll`, `libbnl-backend.dylib`, `libbnl-backend.so`) and LLD
(`bnl-ld`), built from an unchanged LLVM release for every system bnl runs on (Windows x64
and x86, macOS Apple Silicon and Intel, Linux x64, x86 and ARM64), shipped next to `bnl`. `backend.*` in
`toolchain.conf` pins one bnl-backend release: its URL and each file's SHA-256.
`LLVM_MAJOR` in `src/compiler/llvm/llvm.bnl` is the version bnl was written for; bnl stops with
a message if the bnl-backend next to it has a different major version.

Updating LLVM (about once a year, from a bug-fix release such as 24.1.x):

1. Build and publish a new bnl-backend release (its README: `llvm.pin`, one build per system).
2. Point `backend.*` in `toolchain.conf` to it; check that every LLVM function bnl uses still exists (the LLVM-C
   interface rarely changes; LLVM's release notes list changes). Change `LLVM_MAJOR`, fix
   what changed, bootstrap, run the tests.
3. Release bnl: its zip has the new bnl-backend files.

bnl is only Bnlang: the LLVM files are bnl-backend's builds of LLVM's own source.

### 3. bnl0 does not change

bnl0 only has to build `v0.1.0`. New features, keywords and library changes go into
bnl only. bnl0 may be changed only to keep it building `v0.1.0`, for example when a new
Visual Studio rejects some of bnl0's code or a new LLVM changes its interface. Such a fix must not
change what bnl0 does.

## When something breaks

| Problem | Way out |
|---|---|
| A bug in bnl | Fix it in Bnlang; the fixed compiler is built by stage0 as usual. |
| A bug in stage0 stops stage1 from building | Avoid the construct in `src/compiler/` (rule 1), or use an older or newer release as stage0. |
| A release is broken | Make a fixed release and point `stage0.*` to it; keep the broken one ([releasing.md](releasing.md)). |
| stage2 ≠ stage3 | Something depends on more than the source (time, memory addresses, map order): find and remove it. |
| The release download is gone | Use the second copy; else build from nothing (bnl0). |
| A new LLVM breaks bnl | Stay on the old LLVM (the release keeps its files) until bnl is fixed. |
| LLVM's C functions lack something bnl needs | Add it to bnl-backend (a patch in its `patches/`, a new build). |

## Checking the releases

Is a release really built from its source? Two checks, both possible at any time:

- **stage2 == stage3**, every build: the compiler reproduces itself.
- **Two paths**: build today's source once from the latest release, and once along the
  chain from bnl0. Both must give identical stage2 files. A wrong (or tampered) release
  would have to change itself the same way on both paths, which is practically impossible
  ("diverse double-compiling").

Releases, and pointing `stage0.*` to a new one: [releasing.md](releasing.md). Tests: [testing.md](testing.md).
