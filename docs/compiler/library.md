# The library inside bnl

`src/library/` (`core`, `alloc`, `std`, `prelude.bnl`) is compiled with every program. bnl
carries it inside itself, so it needs no files next to it and every program gets the library
of the bnl that compiles it.

## How it gets in

```
src/library/**/*.bnl  ──tools/embed_library.bnl──>  src/compiler/resolve/library_files.bnl
```

`library_files.bnl` holds each library file as a text constant. `resolve/load.bnl` reads
`import core.text` from there instead of from disk. It is made, not written: it is not kept
in git. `scripts/bootstrap` makes it after downloading stage0, and the build makes it again
before stage1. After changing the library, to try it without a full build, run:

```
bnl run tools/embed_library.bnl -- src/library src/compiler/resolve/library_files.bnl
```

then build bnl again. Without that, the new bnl still has the old library.

With `--debug`, bnl writes the library files a program uses to its cache folder, so a
debugger can show their source.

## The prelude

`prelude.bnl` is in every file without an import: `print`, `println`, `string`, `List`,
`Map`, `Error`, `ErrorKind`, `error(...)`, `Display`, `Future`, the buffered output and
`flush()`. Keep it small: every program compiles it.

## Adding a module

1. Pick the layer ([foundation.md](../language/foundation.md)): `core` if it needs nothing,
   `alloc` if it needs the heap, `std` if it needs the OS.
2. Write `src/library/<layer>/<name>.bnl`, starting with a comment that says what it is for
   and shows a short use.
3. Only what users need is `public`. Name things in plain words; give the most used ones a
   Bangla `@alias`, in the respectful form (`লিখুন`, not `লিখো`).
4. Errors are `T!` with an `ErrorKind`; nothing in the library stops the program for bad
   input.
5. Per system: `@os("windows")`, `@os("linux")`, `@os("macos")`, `@os("wasi")`, `@os("none")`.
   The OS calls live in `std/libc.bnl`, `std/linux.bnl` (Linux talks to the kernel directly,
   no C library) and `std/wasi.bnl`.
6. A test in `tests/run/`, then regenerate `library_files.bnl` and run all tests.

## The rule for the compiler's own source

stage0 compiles the compiler with **its own** library. So `src/compiler/`, `tools/build.bnl`
and `tools/embed_library.bnl` may use a new library function only after a release has it.
Tests and the other tools may use it at once.
