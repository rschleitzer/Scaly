# Releasing Scaly

What goes out, what its numbers mean, and the steps in order.

## What is released

- **The toolchain**: the three programs `scalyc` (the compiler), `scaly` (the
  tool: REPL, `run`, `build`, `test`, `install`, `next`, `publish`) and `scalyls` (the
  language server), as one archive per system with LLVM linked in, and one
  source archive that every system takes: the packages of this tree and the
  **seed** — the three programs as LLVM IR, from which the installer builds
  them where no ready-made archive fits.
- **The packages** of this tree, each under `packages/<name>/<version>/`.
- **The documentation** on scaly.io.

| archive | system |
|---|---|
| `scaly-<v>-darwin-arm64.tar.gz` | macOS 26 and newer, Apple silicon |
| `scaly-<v>-darwin-x86_64.tar.gz` | macOS 15 and newer, Intel |
| `scaly-<v>-linux-x86_64.tar.gz` | Linux with glibc 2.35 and newer (RHEL 9, Debian 12, Ubuntu 22.04), a processor of the level x86-64-v2 |
| `scaly-<v>-linux-aarch64.tar.gz` | Linux with glibc 2.35 and newer, on arm64 |
| `scaly-<v>-windows-x86_64.zip` | Windows 10 and newer |
| `scaly-<v>-windows-arm64.zip` | Windows 11 on arm64 |
| `scaly-<v>.tar.gz` | every system: packages and seed |

## The numbers

**The toolchain has a version of its own**, the file `VERSION` at the root.
It says what a user of the programs gets. The distribution scripts, the
release workflow and the installer gate read it; the installers ask for none
and take what `downloads/latest` names (`SCALY_VERSION` picks another).

**A published toolchain version does not change.** Its archives are out,
installed and cached under their names. `tools/publish-install.sh` refuses to
put other files under a version whose checksums are at scaly.io, so every
release begins with raising `VERSION`. (`--overwrite` exists for a version
that went out with a wrong file in it, not for a change.)

**Each package has its own version**, by the rules `scaly publish` checks:

- A version is a directory. Published is what `packages/<name>/published`
  names — version, commit, git tree of the directory.
- A published version does not change. `tools/published.sh`, a step of the
  bar, refuses an edit to a published directory, uncommitted ones included.
- The number says what changed, compared by declarations: below 1.0 a
  declaration that is gone or reads differently takes the second number,
  anything else the third; from 1.0 on the first and the second.
- The tree holds ONE directory per package. The first change after a publish
  begins the next version:

  ```sh
  scaly next <package> <version>
  ```

  (`tools/next-version.sh` is that with this tree's own tool.) It renames
  the directory and rewrites every tracked file that names it.
  What it cannot see is a path built from a variable or a glob, and an
  expectation in a test that speaks of something else with the same
  spelling: run the bar after it and read the diff of the tests.
- Declarations do not follow. `package scaly 0.2.0` names a minimum, and the
  loader gives it the highest version of that line that is there.

The toolchain's number and the standard library's are different numbers on
purpose: every package declares `package scaly <version>`, the line is part
of a package's identity, and so the library's line moves only when its
declarations break.

## The steps

1. **The bar.** `tools/bar.sh` — bootstrap, seed refresh, every suite, the
   published directories unchanged, and `trust/check.sh`. Commit what it
   refreshed (`seed/` and `trust/`).
2. **The packages.** `scaly publish --check` at the root: every published
   version is what its record names, every new version's number says its
   change. `scaly publish` when a package's new version is done — it writes
   the record, commits and pushes. Not every release publishes packages.
3. **The version.** Raise `VERSION`, commit, push.
4. **The installer gate.** `tests/install/run.sh` — archives of this tree
   into a scratch prefix by both routes (ready-made programs, the seed).
   `tests/install/run-windows.sh` on a Windows machine, or
   `gh workflow run windows-check`: it and the suites of the bar on GitHub's
   Windows machines, x64 and arm64; it publishes nothing.
5. **The programs.** `gh workflow run release` first runs
   `trust/check-gcc.sh` (below, *The compiler as C++*) and goes no further
   when the seed does not come out of the C++; then it builds the six archives on
   GitHub's runners from the pushed commit (the version is the `VERSION`
   file's unless one is given) and hangs each on the GitHub release
   `v<version>`, a prerelease so far. Wait for all six. It keeps no
   workflow artifacts — they count against the account's Actions storage —
   and refuses a version scaly.io already has.
6. **The upload.** `tools/publish-install.sh --run <run id>` fetches the
   run's archives, makes the source archive of THIS tree, and uploads: the
   seven files, then `SHA256SUMS-<version>` -- from there on the version is
   published, and without it no installer installs it --, then
   `SHA256SUMS` and `downloads/latest`, the two installers last; then it
   marks the GitHub release as the latest. `--dry-run` shows the uploads,
   says whether the version is published already and sends nothing. It says
   so when the run's commit and this tree's differ. An upload that broke
   off is run again as it was.
7. **The documentation.** `docs/books.sh` sets the books anew -- the
   pages and the PDFs of Scaly's own three handbooks from the set
   `docs/scaly-book.xml`, whose cards it writes onto
   `docs/website/scaly/index.html`, those of the ML book, and from their
   checkouts the books of the other projects its table names -- the
   handbooks of dazy and of pdf, whose cards it writes onto each
   project's page under `docs/website/`, and the book of dazzle; commit
   the pages; `docs/deploy.sh` puts the website up. After a release of
   dazzle, `tools/publish-dsssl-vscode.sh` goes before it: it lays that
   release's seven packages of the DSSSL extension under `downloads/`, under
   names that stay.

A push proves nothing by itself: no workflow verifies a commit. The bar on a
machine is the gate; the release workflow checks one thing, the seed against
the C++, and otherwise builds.

## The seed

The committed `seed/` is the compiler, the tool and the language server as
textual LLVM IR, with checksums. It is what the repository bootstraps from
(`tools/bootstrap.sh`, `./build.sh`) and what the installer builds from on a
system without a ready-made archive. One seed serves every target.

`tools/seed.sh` emits it with a freshly bootstrapped compiler and verifies
it: a clean link, `hello`, the AOT corpus, and that the compiler built from
the seed emits the seed again byte for byte. The bar runs it and refreshes
`seed/` when the emission moved; a change to the compiler, the standard
library or the language server is not done before that is committed.

LLVM 21 is required to build from the seed (`llc`, `libLLVM`) and any clang
to link.

## The compiler as C++

`trust/` holds the compiler and the standard library as C++, written by
`scalyc --emit-cpp` (`trust/emit.sh`). The bar writes it again with every
seed refresh, from the same tree, and like the seed it is never merged, only
written anew. `trust/check.sh` builds a compiler from it with any C++20
compiler and checks that it emits `seed/` byte for byte: a seed that carried
anything the sources do not say would have to come out of the C++ too, where
it can be read. `trust/check-gcc.sh` does it with GCC in an AlmaLinux 9
container without clang, and the release workflow runs that before it builds
anything. `trust/README.md` has what it proves and what stays trusted.
