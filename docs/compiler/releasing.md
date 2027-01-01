# Releasing bnl

How the release files are made, what a release must keep, and how the next build starts from
it.

## Making the release files

Build every system, then `tools/package.bnl` packs each `build/stage2/<system>/` with the
licenses and a README into the seven release files and `SHA256SUMS.txt`. It also prints the
`stage0.*` lines of the new release, for `toolchain.conf` once it is published:

```powershell
.\scripts\bootstrap.ps1 --target all
.\scripts\build.ps1 --target all
.\build\stage2\windows-x64\bnl.exe run --release tools\package.bnl -- OUT_DIR
```

The files are `bnl-<version>-<system>.zip` on Windows and `.tar.gz` elsewhere, each with
bnl, the bnl-backend library and `bnl-ld`. Then test each file on its own system (macOS on a
Mac), publish, and point `stage0.*` to it.

## Before publishing

1. The version: `src/compiler/bnl.toml` and `VERSION` in `src/compiler/main.bnl` (the same).
2. `../releases/<version>/release-notes.md`: what is new, and what may need edits in users'
   code.
3. Each file tested on its own system: `bnl run tools/test.bnl` from the unpacked folder.
4. The tag is the exact commit the files were built from.

## After publishing

1. Check the published files against `SHA256SUMS.txt`.
2. Put the printed `stage0.*` lines into `toolchain.conf`, in a commit of its own
   (`stage0: 0.15.0`).
3. `bootstrap` and `build` again: the new release now builds the source. From here on
   `src/compiler/` may use what that release added.

## Rules

- A release file holds `bnl`, the bnl-backend library and `bnl-ld` (from the pinned
  bnl-backend release), `LICENSE-MIT`, `LICENSE-APACHE` and a README. (Up to 0.6.0: LLVM's own
  `LLVM-C.dll` and `lld.exe`.)
- Its SHA-256 goes into `toolchain.conf` (and the release notes). A download that does not match is
  refused.
- Every release stays available: on GitHub Releases, and a second copy elsewhere. A release
  that is part of the chain is never deleted or replaced. A bad release gets a fixed new
  version; the old one stays.
- Each release is a git tag (`v0.1.0`) of the exact source it was built from.

## A new platform

A new platform (another OS or processor) gets its first `bnl` by cross-compiling: bnl on a
system that has a release builds `--target <platform>` from the source, and the result, with
that platform's bnl-backend files, goes into the next release. From then on that platform can
build itself. `linux-arm64` started this way in 0.14.0.
