# Working on bnl

`bnl` is written in Bnlang and builds itself. It uses LLVM for code generation and LLD for
linking, through [bnl-backend](https://github.com/bnlang/bnl-backend); everything else is
in this repository.

| Page | |
|---|---|
| [building.md](building.md) | the bootstrap stages, `scripts/`, `toolchain.conf`, the rules |
| [testing.md](testing.md) | `tools/test.bnl`, the test folders and their headers |
| [library.md](library.md) | how `src/library` is built into bnl, adding a module |
| [targets.md](targets.md) | adding an operating system or a processor family |
| [releasing.md](releasing.md) | making the release files, the stage0 update |

## How a program is compiled

```
 source  ──lex──>  tokens  ──parse──>  AST  ──resolve──>  HIR  ──check──>  types
                                                                              |
 program  <──link──  object  <──codegen (LLVM)──  MIR  <──build, moves, borrows──┘
```

| Step | Folder | What it does |
|---|---|---|
| lex | `src/compiler/lex/` | UTF-8 source to tokens; English and Bangla keywords map to the same kinds (`token.bnl`) |
| parse | `src/compiler/parse/` | tokens to the syntax tree (`src/compiler/ast/ast.bnl`); every error with a span |
| resolve | `src/compiler/resolve/` | loads imported files (the library from `library_files.bnl`, packages from the cache), binds names, `@alias`, `@os`/`@arch`/`@chip` |
| check | `src/compiler/types/` | types, inference, generics, interfaces, `T!`/`T?` wrapping, closures, `Send` |
| MIR | `src/compiler/mir/` | `build.bnl` and `build/` lower to a control-flow graph; `moves.bnl` and `borrows.bnl` check ownership and borrowing on it |
| codegen | `src/compiler/codegen/` | MIR to LLVM IR (`codegen.bnl` and `codegen/`), the C calling rules (`abi.bnl`), targets (`target.bnl`), the start code of each system (`runtime/`), headers for `--emit dll` (`header.bnl`) |
| link | `src/compiler/codegen/link.bnl` | runs LLD: Windows, ELF, Mach-O, WebAssembly, linker scripts for chips, UF2 / bin / ESP images |

Around them:

| Folder | |
|---|---|
| `src/compiler/main.bnl` | the command line: `build`, `run`, `test`, `check`, `new`, `bind`, `fmt`, `translate`, packages and tools; `VERSION` |
| `src/compiler/cli/` | the options, the package and tool commands, running what was built (`bnl run`, `bnl test`) |
| `src/compiler/basic/` | diagnostics (the error messages), source files, UTF-8, interning, SHA-256 |
| `src/compiler/llvm/llvm.bnl` | the LLVM C functions bnl uses; `LLVM_MAJOR` |
| `src/compiler/package/` | `bnl.toml`, `bnl.lock`, versions, git downloads, the cache |
| `src/compiler/bind/` | `bnl bind`: a small C preprocessor and header reader |
| `src/compiler/fmt/` | `bnl fmt` |
| `src/compiler/translate/` | `bnl translate` |
| `src/compiler/web.bnl` | the `.js` runner written next to a WebAssembly program |
| `src/library/` | `core`, `alloc`, `std`, `prelude.bnl`: compiled with every program |
| `tools/` | `build.bnl`, `test.bnl`, `test_packages.bnl`, `embed_library.bnl`, `package.bnl`, `update_roots.bnl` |

## Where to start for a change

| Change | Touch |
|---|---|
| a keyword or operator | `lex/token.bnl`, `parse/parser.bnl` and `parse/parser/`; `docs/language/keywords.md` |
| a new expression or statement | `ast/ast.bnl`, `parse/`, `resolve/`, `types/check/`, `mir/build/`, `codegen/codegen/` |
| an error message | `types/check/` (types), `mir/moves.bnl` / `borrows.bnl` (ownership); a test in `tests/ui/` |
| a library function | `src/library/...`, then [library.md](library.md) |
| a command or option | `main.bnl`, `cli/` |
| a target | [targets.md](targets.md) |

Two rules from [building.md](building.md) matter for every change:

- `src/compiler/` may use a language feature or library function only once a released bnl
  (stage0) has it.
- stage2 and stage3 must be identical: nothing in the output may depend on time, addresses or
  map order.
