# The Scaly seed

Scaly's compiler is written in Scaly, so building it takes a compiler. These
files are that compiler: the programs of the toolchain compiled to LLVM IR,
as text, from which LLVM and a C compiler make them on any of the systems
below.

| file | emitted from | what it is |
|---|---|---|
| `main.ll` | `packages/scalyc/<version>/main.scaly` | the entry of the compiler, `scalyc` |
| `scaly_main.ll` | `packages/scalyc/<version>/scaly_main.scaly` | the entry of the tool, `scaly` |
| `scalyc.ll` | `packages/scalyc/<version>/scalyc.scaly` | the package both are made of |
| `scaly.ll` | `packages/scaly/<version>/scaly.scaly` | the standard library |
| `scalyls_main.ll` | `packages/scalyls/<version>/main.scaly` | the entry of the language server, `scalyls` |
| `scalyls.ll` | `packages/scalyls/<version>/scalyls.scaly` | the language server |
| `json.ll` | `packages/json/<version>/json.scaly` | the json package, which the language server uses |
| `SHA256SUMS` | | the checksums of the seven |

All seven are generated and never edited by hand.

## Building from it

With LLVM 21 and a C compiler, at the root of the repository:

```sh
tools/build-from-seed.sh     # -> scalyc/build/scalyc, scaly and scalyls
tools/verify-seed.sh         # the compiler just built, tried on this machine
```

The first script checks the files against `SHA256SUMS`, links and optimises
them with LLVM's tools, and has the new compiler make the runtime library
that programs are linked with.
No Scaly compiler has to be there. The installer does the same on a system
without ready-made programs.

## One seed for every system

The text carries no `target triple`; LLVM compiles it for the machine it runs
on, and the compiler built from it asks at run time which machine that is.
The toolchain is built from it for macOS, Linux and Windows, each on x86-64
and on arm64. The files do have a `target datalayout` line, because they are
always emitted for one named target, `arm64-apple-darwin`, and with SIMD
operations in their target-neutral form, whatever machine they are written
on. That is why the same sources give the same bytes everywhere. A program
for WebAssembly is compiled by the compiler, not made from the seed.

## Writing it anew

A change to the compiler, the standard library or the language server is done
when the seed it gives is committed with it. `tools/bar.sh`, which runs every
suite of the repository, writes the files that moved; by hand it is

```sh
tools/seed.sh           # emits the seven, checks them, writes dist/seed
tools/install-seed.sh   # copies them here and writes SHA256SUMS
trust/emit.sh           # writes the compiler as C++ from the same sources
```

`tools/seed.sh` also checks the fixed point: the compiler built from the new
seed must emit the compiler's own files again, byte for byte.

## Whether to trust it

Nobody reads this much generated text. `trust/` holds the same compiler as
C++, and `trust/check.sh` builds it with a C++ compiler of your choice and
compares what it emits with the files here: `trust/README.md` says what that
proves.

The Developer's Guide has the whole account, in its chapter
[The Seed and the Bootstrap](https://scaly.io/lang/dev-seed.htm).
