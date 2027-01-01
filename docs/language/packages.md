# Packages

A package is a folder of `.bnl` files that other programs import, from a git repository or a
folder on this computer. This page is about using them and making your own.

## Using a package

```
bnl add https://github.com/bnlang/websocket        # the newest version
bnl add https://github.com/bnlang/rp@0.3           # 0.3.x
bnl add ../shapes                                      # a folder
bnl add ws --git https://github.com/bnlang/websocket    # under a name of your own
```

The name comes from the package's own `bnl.toml` (`[package] name`); without one, from the
end of the URL or folder (`bnl-shapes.git` is `shapes`). That writes `bnl.toml`:

```toml
[dependencies]
websocket = { git = "https://github.com/bnlang/websocket", version = "0.2" }
shapes = { path = "../shapes" }
```

```
import websocket.ws         // ws.bnl of the package websocket
import shapes.area { square }
```

- **Versions** are the repository's git tags (`v0.3.1`). `"0.3"` allows 0.3.0 up to, not
  with, 0.4.0; `"1.2"` allows up to 2.0.0; `"=1.2.3"` only that one.
- **`bnl.lock`** records the exact version, commit and SHA-256 of each package. Keep it in git:
  every build then uses the same files. `bnl update [name]` moves to the newest allowed.
- `bnl build` downloads what is missing (with the system's git, so private repositories work).
  `bnl fetch` only downloads; `--offline` never downloads; `--locked` stops if `bnl.lock`
  would change. The cache: `%LOCALAPPDATA%\bnl`, `~/.cache/bnl`, `~/Library/Caches/bnl`, or
  `$BNL_HOME`.

## Making one

```
greet/
  bnl.toml            [package] name, version, description; its own [dependencies]
  hello.bnl           import greet.hello
  format/
    names.bnl         import greet.format.names
  tests.bnl           @test functions:  bnl test tests.bnl
  examples/
    basic/            a program that uses the package (its own bnl.toml)
  README.md
  LICENSE
```

```toml
[package]
name = "greet"
version = "0.1.0"
description = "Greetings in English and Bangla"
```

- No `main` is needed: a package is imported, not run.
- Inside the package, `app` is the package's own folder: `hello.bnl` imports
  `app.format.names`. Users import it as `greet.format.names`.
- Only `public` declarations are visible to users. Keep helpers private, so you can change
  them later without breaking anyone.
- `public import` passes a name on: `hello.bnl` can offer `names.Person` as its own.

### Tests and examples

```
// tests.bnl
import app.hello

@test
function saysHello() {
    assert(hello.greet("Mina") == "Hello, Mina")
}
```

```
bnl test tests.bnl
```

An example uses the package by path, so it always builds against the code next to it:

```toml
# examples/basic/bnl.toml
[package]
name = "basic"
version = "0.1.0"

[dependencies]
greet = { path = "../.." }
```

### Publishing

1. Push the folder to a git repository.
2. Tag a version: `git tag v0.1.0`, `git push --tags`.
3. Users `bnl add <url>`: the `name` in your `bnl.toml` is the name they import.

A tag is never moved after others use it: a fix is a new version (`v0.1.1`). Change the
middle number (`0.2.0`) when a change can break users' code.

## Tools

A tool is a program for this computer that a `bnl.toml` names in `[tools]`, in the same form
as a dependency:

```toml
[tools]
mcflash = { git = "https://github.com/someone/mcflash", version = "0.1" }
```

bnl builds it (its `main.bnl`, with `--release`) the first time it is needed, and keeps it in
the cache: `tools/<repository>/<version>/<system>/`. `bnl.lock` pins its version like a
package's. A package's tools are there for the programs that use it too: a chip's package
names the program that writes to its boards, and its chip file says `run = tool mcflash ...`
([microcontrollers.md](microcontrollers.md)).

| Command | |
|---|---|
| `bnl add --tool URL[@version]`, `bnl add --tool FOLDER` | writes the line in `[tools]` (made if there is none) and gets the tool; it is built the first time it runs |
| `bnl update NAME` | moves the tool to the newest version its line allows, as for a package |
| `bnl tool NAME [arguments]` | runs a tool of the program in this folder (or of a package it uses) |
| `bnl install URL[@version]`, `bnl install FOLDER` | builds a program into bnl's folder for programs, to run it from anywhere |
| `bnl uninstall NAME` | removes a program `bnl install` made |

`bnl install` puts programs in `%LOCALAPPDATA%\bnl\bin` on Windows and `~/.local/bin` on Linux
and macOS (`$BNL_HOME/bin` when `BNL_HOME` is set), and says how to put that folder on the PATH
if it is not there yet. It does not replace a program there that it did not make.

## Native files

A package that wraps a C library can bring the library's prebuilt files with it: its
`bnl.toml` names, for each target, an archive to download and the libraries in it.

```toml
[package]
name = "onnx"
version = "0.1.0"

[[native.x86_64-windows]]
url = "https://github.com/microsoft/onnxruntime/releases/download/v1.20.0/onnxruntime-win-x64-1.20.0.zip"
sha256 = "…"                                      # of the downloaded file
libraries = ["onnxruntime-win-x64-1.20.0/lib/*.dll"]
license = "onnxruntime-win-x64-1.20.0/LICENSE"   # optional

[[native.x86_64-linux]]
url = "…/onnxruntime-linux-x64-1.20.0.tgz"
sha256 = "…"
libraries = ["onnxruntime-linux-x64-1.20.0/lib/libonnxruntime.so*"]
```

| Key | |
|---|---|
| `url` | the file to download (HTTPS; redirects are followed) |
| `sha256` | its SHA-256: a file that differs is refused |
| `libraries` | the files to use, as paths inside the archive; `*` is any characters but `/` |
| `license` | optional: a file copied to `licenses/<package>/` beside the program |
| `mirror` | optional: tried when `url` fails (the same file, the same `sha256`) |

Each `[[native.TARGET]]` is one download (the target names of `--target`); a target may have
several, such as a library and a small wrapper around it. An archive is a `.zip` or a
`.tar.gz`; links in a `.tar.gz` (`libx.so -> libx.so.1`) become copies. Any other file is kept
as it is.

When the files are downloaded:

| Command | |
|---|---|
| `bnl build`, `bnl run`, `bnl test` | the files of the target being built, when the cache does not have them yet |
| `bnl fetch` | the files for this computer, so later builds need no network |
| `--offline` | the cache only: an error names the file that is missing |

bnl downloads them itself (no other program is needed) into the cache, `native/<sha256>/`,
shared by every program that uses them. `bnl build` copies the libraries beside the program
it makes, and the licenses into `licenses/`: ship that folder, and the program finds its
libraries there. `bnl run` and `bnl test` put the cache's folders first on the library path
(`PATH`, `LD_LIBRARY_PATH`, `DYLD_LIBRARY_PATH`) of the program they start.

A program built for a target the package has no files for is an error, which names the
targets it has.

## Making it portable

A package that imports only `core` and `alloc` works on every target: Windows, Linux, macOS,
WebAssembly and microcontrollers. See [foundation.md](foundation.md).

- Take a `Reader` / `Writer` instead of opening files or sockets yourself.
- Return `T!` with an `ErrorKind`, never stop the program for a bad input.
- Keep OS-only parts apart (a file of their own, or `@os("windows")` / `@os("none")` on what
  differs), so the rest still builds for a chip.
- A chip package adds `chips/NAME.chip`: see [microcontrollers.md](microcontrollers.md).
- A package that wraps a C library: see [ffi.md](ffi.md).
