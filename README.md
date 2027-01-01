<p align="center">
  <img src="https://raw.githubusercontent.com/bnlang/.github/master/profile/images/logo.png" alt="Bnlang" width="160">
</p>

<h1 align="center">Bangla Programming Language</h1>

<p align="center">
  Write code in Bangla or English and build fast, memory-safe programs for Windows, Linux,
  macOS, WebAssembly and microcontrollers.
</p>

<p align="center">
  <a href="https://bnlang.dev">bnlang.dev</a> ·
  <a href="https://github.com/bnlang/bnl/releases">Releases</a> ·
  <a href="docs/README.md">Docs</a>
</p>

---

```
function main() {
    let name = "Bnlang"
    println("Hello, {name}!")
}
```

```
ফাংশন main() {
    ধরি নাম = "বাংলা"
    লাইনলিখুন("হ্যালো, {নাম}!")
}
```

## Install

Download the file for your system from the
[releases](https://github.com/bnlang/bnl/releases), check it against `SHA256SUMS.txt`,
unpack it, and add the folder to PATH.

## Get started

```
bnl new hello
cd hello
bnl run
bnl test
bnl build --release
```

## Documentation

- [The language](docs/README.md): syntax, memory, keywords, packages, C, microcontrollers,
  WebAssembly
- [The compiler](docs/compiler/README.md): how bnl is built, tested and released

## Building from source

```
./scripts/bootstrap.ps1    # or: sh scripts/bootstrap.sh
./scripts/build.ps1        # or: sh scripts/build.sh
```

See [docs/compiler/building.md](docs/compiler/building.md).

## Contributing

Contributions are welcome: bug reports, fixes, library modules, docs and Bangla names. Read
[CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request, and follow the
[Code of Conduct](CODE_OF_CONDUCT.md).

## Author

Bnlang is created and maintained by [Mamun](https://github.com/zobayerhossainmamun). Website:
[bnlang.dev](https://bnlang.dev).

## License

Copyright (c) 2026 Mamun and the Bnlang contributors (see [COPYRIGHT](COPYRIGHT)).
Dual-licensed under the [MIT license](LICENSE-MIT) or the
[Apache License 2.0](LICENSE-APACHE), at your option.
