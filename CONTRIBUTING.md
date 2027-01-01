# Contributing to Bnlang

Thank you for helping. This page says how to report a problem, how to make a change, and what
a change needs before it is merged.

## Reporting a problem

Open an issue with:

- what you ran (the smallest program that shows it, and the `bnl` command),
- what happened and what you expected,
- `bnl --version` and your system (Windows, Linux, macOS; x64, ARM64).

A security problem goes to the maintainers privately (a GitHub security advisory), not to a
public issue.

## Making a change

1. Open an issue first for anything bigger than a small fix, so we can agree on the approach.
2. Fork the repository and make a branch.
3. Build and test (see [docs/compiler/building.md](docs/compiler/building.md)):

   ```
   ./scripts/bootstrap.ps1     # once
   ./scripts/build.ps1         # builds bnl and runs all tests
   ```

4. Open a pull request that says what changed and why.

## What a change needs

- **Tests.** A new feature gets a test in `tests/run/`; a new error message one in
  `tests/ui/` ([docs/compiler/testing.md](docs/compiler/testing.md)). All tests pass.
- **The compiler still builds itself.** stage2 and stage3 must be identical; the build
  checks it.
- **Only what stage0 has.** `src/compiler/` may use a new language feature or library
  function only after a release has it ([building.md](docs/compiler/building.md), rule 1).
- **LF line endings** in every source file.
- **Docs.** A change users see is in `docs/language/`, and in the release notes.

## Style

- Names in plain words: `readLine`, not `rdln`. Public names get a Bangla `@alias` where they
  are used often.
- Bangla names use the respectful form: `লিখুন`, `থামুন`, `চলুন`, never `লিখো`, `থামো` or `দেখাও`.
- Errors are values (`T!`): the library never stops a program for bad input.
- Comments say what the code does and why, for the next reader. They do not describe how the
  change was made.
- Docs and comments are about Bnlang itself: no comparisons with other languages.
- Keep it small and fast: no new dependency, no work a program does not ask for.

## License

By contributing, you agree that your contribution is licensed under the
[MIT license](LICENSE-MIT) and the [Apache License 2.0](LICENSE-APACHE), as the rest of
Bnlang is.
