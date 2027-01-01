# Adding a target

What goes in the compiler and what goes in a package. Most hardware is a package: a chip is a
chip file ([microcontrollers.md](../language/microcontrollers.md)). Only a new operating
system or a new processor family needs the compiler.

| New | Where |
|---|---|
| a chip of a known family (an STM32, an ESP32-C6) | a package: `chips/NAME.chip` |
| a board | a package, on the chip's package |
| a processor family (MSP430, Xtensa, 64-bit RISC-V without an OS) | the compiler |
| an operating system (FreeBSD, Android) | the compiler and `src/library/std` |

## The files

| File | What it holds |
|---|---|
| `src/compiler/codegen/target.bnl` | the target list: name, LLVM triple, CPU, pointer size, OS, default memory |
| `src/compiler/codegen/runtime/` | start-up code, the small runtime (division, memcpy where missing) |
| `src/compiler/codegen/codegen.bnl` | the vector table, interrupts |
| `src/compiler/codegen/abi.bnl` | how structs are passed to and from C on that system |
| `src/compiler/codegen/link.bnl` | how LLD is run: the object format, a linker script for chips, the output file (UF2, bin, ESP image) |
| `src/library/core/mcu.bnl` | software floats and atomics, for processors without them |
| `src/compiler/cli/run.bnl` | `bnl run` for that target: QEMU, a WASI runtime |
| `tools/build.bnl`, `tools/package.bnl` | the system names, for an OS bnl itself runs on |
| bnl-backend | LLVM's code generator for it, if not built in yet |

## A processor family

1. `target.bnl`: the name (`riscv64gc-none`), triple, CPU, `usize` size, the memory a
   chip gets when no chip file says.
2. `codegen/runtime/`: the start code (stack, copy the variables, clear the rest, call `main`);
   `codegen.bnl`: the vector table, `@interrupt` names. Look at the closest family and copy its shape.
3. `link.bnl`: the linker script (flash, RAM, sections `.head` and `.after_vectors`).
4. `core/mcu.bnl`: whatever the processor lacks (`f64`, atomics, 64-bit division).
5. `cli/run.bnl`: a QEMU machine for `bnl run`, so the tests run without a board.
6. `tests/embedded/`: run `tools/test.bnl -- --target NAME`; add `// arch:` names if some
   tests do not fit.
7. `docs/language/microcontrollers.md`: the family in the table.

## An operating system

1. `target.bnl`: the triple and object format (ELF, Mach-O, PE).
2. `link.bnl`: what to link (or nothing, as on Linux, where bnl talks to the kernel itself).
3. `src/library/std`: the system calls behind `fs`, `net`, `thread`, `time`, `process`,
   `random`, `signal`, under `@os("NAME")`. Start with `print`, `exit` and files; the rest
   one module at a time, each with its tests.
4. To ship bnl itself there: a bnl-backend build for that system, and the system's name in
   `tools/build.bnl` and `tools/package.bnl`. The first bnl for it is cross-compiled
   ([releasing.md](releasing.md)).

A program can be built for a system long before bnl runs on it: building programs needs
only steps 1 to 3.
