# Testing bnl

All tests run through one program, `tools/test.bnl`. `scripts/build.ps1` / `build.sh` run it
after every build; run it yourself while working:

```
bnl run tools/test.bnl                          # every test, with build/stage2/<this system>/bnl
bnl run tools/test.bnl -- fib                   # tests whose name has "fib"
bnl run tools/test.bnl -- --bin PATH            # with another bnl (one you just built)
bnl run tools/test.bnl -- --bless               # (re)write the expected outputs
bnl run tools/test.bnl -- --target x86-windows  # the run tests, built for that system
bnl run tools/test.bnl -- --target thumbv7em-none   # the microcontroller tests, in QEMU
bnl run tools/test_packages.bnl                 # packages: add, update, lock, cache (needs git)
```

## The folders

| Folder | What is run | What is compared |
|---|---|---|
| `tests/lex/` | `bnl tokens` | `NAME.stdout`, `NAME.stderr` |
| `tests/ast/` | `bnl ast` | `NAME.stdout`, `NAME.stderr` |
| `tests/ui/` | `bnl check` | `NAME.stderr`: the error messages |
| `tests/run/` | `bnl run`, in debug and release | the exit code; `NAME.stdout` if there is one |
| `tests/test/` | `bnl test` | the report, `NAME.stdout` |
| `tests/inline/` | `bnl run -e TEXT` and `bnl run -` with the file's text | `NAME.stdout`, `NAME.stderr` |
| `tests/ffi/` | with `NAME.c`, compiled by clang (skipped without it) | `NAME.stdout` |
| `tests/library/` | `--emit dll` and `--emit lib`, used by `NAME_use.bnl` | `NAME_use.stdout`; the header compiles as C |
| `tests/bind/` | `bnl bind NAME.h` | `NAME.bound`; then `NAME_use.bnl` runs through it |
| `tests/fmt/` | `bnl fmt` | `NAME.formatted`, which `bnl fmt` then leaves as it is |
| `tests/translate/` | `bnl translate --to bn`, then `--to en` | `NAME.bangla`, then `NAME.bnl` again |
| `tests/embedded/` | `bnl run --target <family>`, in QEMU | as `run` |

A missing expected file means "empty".

## Headers in a test file

```
// exit: 0                              the exit code (run, embedded)
// release-exit: 101                    when release differs from debug
// args: a "b c"                        command-line arguments
// arch: !wasm32 (needs a network)      skip on some targets (arm, riscv32, avr, wasm32, !...)
```

## Writing a test

- **A new feature:** a `tests/run/NAME.bnl` that prints what it does, and its
  `NAME.stdout` (`--bless NAME` writes it; read it before keeping it).
- **A new error message:** a `tests/ui/NAME.bnl` with the mistake, and its `NAME.stderr`.
- **Bangla:** `NAME_bn.bnl` next to `NAME.bnl`, the same program in Bangla keywords: lex
  tests must give the same tokens, ui tests errors on the same lines.
- A test that needs the network, threads or files says so with `// arch:` so the
  WebAssembly and microcontroller runs skip it.
- A test that starts a server ends with `process.exit(0)`: the server thread does not end
  on its own.

## Other systems

The build tests only this computer's system. Before a release, test the others on their own
systems, with their own stage2:

- **Linux on a Windows computer:** build `--target x86_64-linux`, then in WSL
  `bnl run tools/test.bnl -- --bin ./bnl`. WSL's `/mnt/c` has no local sockets: such tests
  use `process.temporaryFile`, which is in Linux's own `/tmp`.
- **Linux ARM64 on x64 Linux:** through QEMU (`qemu-aarch64 -L /usr/aarch64-linux-gnu`).
- **WebAssembly:** `--target wasm32-wasi` (needs wasmtime).
- **Microcontrollers:** `--target thumbv6m-none`, `riscv32imc-none`, `avr-none`, ... (needs
  `qemu-system-arm`, `-riscv32`, `-avr`). Real boards are tested by hand with the chip
  packages' examples.

## Checks beyond the tests

- **stage2 == stage3** after a change to the compiler (the build does it): build bnl with
  your bnl, then again with that one, and compare the files.
- **Packages:** `bnl test tests.bnl` in each package of `../packages`, and `bnl check` on the
  apps, after a change to the library.
