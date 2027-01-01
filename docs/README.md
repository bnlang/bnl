# Bnlang documentation

Two groups of pages: for people who **write programs and libraries** in Bnlang, and for
people who **work on the compiler**. Full guides and the library reference are on the
website; these pages explain how things work and how to build on them.

## Writing Bnlang (`language/`)

Start with the first three; the rest when you need them.

| Page | |
|---|---|
| [syntax.md](language/syntax.md) | the whole language: values, functions, structs, enums, errors, generics, closures |
| [memory.md](language/memory.md) | owners, moving, borrowing, `drop`: how memory is safe without a collector |
| [tools.md](language/tools.md) | files and modules, `bnl` commands, tests, debugging, other systems |
| [foundation.md](language/foundation.md) | the library's layers, the shared interfaces, the hooks: how to build a library |
| [keywords.md](language/keywords.md) | every keyword in English and Bangla |
| [builtins.md](language/builtins.md) | types, the prelude, `List` and `Map`, the library's modules |
| [packages.md](language/packages.md) | using packages, making and publishing one |
| [ffi.md](language/ffi.md) | calling C, `bnl bind`, wrapping a C library, Bnlang as a library for others |
| [ipc.md](language/ipc.md) | other programs, pipes, local sockets, signals, threads |
| [microcontrollers.md](language/microcontrollers.md) | families, chips, chip packages, interrupts, adding a chip |
| [webassembly.md](language/webassembly.md) | `wasm32-wasi` in a runtime and in a web page, calling JavaScript |

## Working on the compiler (`compiler/`)

| Page | |
|---|---|
| [README.md](compiler/README.md) | how bnl is laid out, step by step from source to program |
| [building.md](compiler/building.md) | the bootstrap stages, the build scripts, `toolchain.conf`, the rules |
| [testing.md](compiler/testing.md) | the test runner and its folders, testing other systems |
| [library.md](compiler/library.md) | how the library is built into bnl, adding a module |
| [targets.md](compiler/targets.md) | adding an operating system or a processor family |
| [releasing.md](compiler/releasing.md) | the release files, publishing, the stage0 update |
