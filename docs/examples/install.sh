#!/bin/sh
# docs/examples/install.sh [--write] -- the commands the book Installation
# shows with their output, run again and compared with what the book prints
# (install.expected beside this script); docs/examples/run.sh runs it.
#
# It READS an installed Scaly (the installer's, in $SCALY_PREFIX, else
# ~/.scaly) and this tree's seed/; it installs nothing and fetches nothing.
# What it writes -- a program, the cache of compiled packages, a copy of
# seed/ -- lies in a directory of its own that it removes at the end.
# Passed over by name where no Scaly is installed, or the installed one is
# of another version than this tree's VERSION: the book shows the version
# it was written for.
#
# What is shown is an installation of ready-made programs. One built from
# the seed with a C compiler other than plain clang has a file CC in its
# toolchain as well, and one on Windows other names.
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
TREE="$(cd "$HERE/../.." && pwd)"
MODE="${1:-}"
PREFIX="${SCALY_PREFIX:-$HOME/.scaly}"
[ -x "$PREFIX/bin/scaly" ] || { echo "install: SKIP (no Scaly installed in $PREFIX)"; exit 0; }
has="$(cat "$PREFIX/toolchain/VERSION" 2>/dev/null)"
[ "$has" = "$(cat "$TREE/VERSION")" ] || { echo "install: SKIP (the installed Scaly is ${has:-of no version}, this tree $(cat "$TREE/VERSION"))"; exit 0; }

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export SCALY_CACHE="$WORK/cache"
unset SCALY_HOME
PATH="$PREFIX/bin:$PATH"; export PATH
OUT="$WORK/examples.out"

# show <title> <the command line as the book prints it> <the command>: the
# command is run with ~ standing for the directory the prefix lies in, and
# its output follows its line
show() {
  printf '== %s\n$ %s\n' "$1" "$2" >> "$OUT"
  ( cd "$WORK/run" && HOME="$(dirname "$PREFIX")" sh -c "$3" ) >> "$OUT" 2>&1
  printf '(status %s)\n' "$?" >> "$OUT"
}
mkdir -p "$WORK/run" "$WORK/tree"
cp -R "$TREE/seed" "$WORK/tree/seed"
S="$(basename "$PREFIX")"

show commands      "ls ~/$S/bin"                        "ls ~/$S/bin"
show link          "readlink ~/$S/bin/scaly"            "readlink ~/$S/bin/scaly"
show toolchain     "ls ~/$S/toolchain"                  "ls ~/$S/toolchain"
show programs      "ls ~/$S/toolchain/libexec"          "ls ~/$S/toolchain/libexec"
show version       "cat ~/$S/toolchain/VERSION"         "cat ~/$S/toolchain/VERSION"
show packages      "ls ~/$S/toolchain/packages"         "ls ~/$S/toolchain/packages"
show installed-seed "cd ~/$S/toolchain/seed && shasum -a 256 -c SHA256SUMS" \
                   "cd ~/$S/toolchain/seed && shasum -a 256 -c SHA256SUMS"
show hello-write   "printf 'print(\"Hello, World!\")\\n' > hello.scaly" \
                   "printf 'print(\"Hello, World!\")\\n' > hello.scaly"
show hello-run     "scaly run hello.scaly"              "scaly run hello.scaly"
show hello-build   "scaly build hello.scaly -o hello"   "scaly build hello.scaly -o hello"
show hello-built   "./hello"                            "./hello"
show tree-seed     "cd seed && shasum -a 256 -c SHA256SUMS" \
                   "cd '$WORK/tree/seed' && shasum -a 256 -c SHA256SUMS"

if [ "$MODE" = "--write" ]; then
  cp "$OUT" "$HERE/install.expected"
  echo "install: wrote $HERE/install.expected"
  exit 0
fi
if diff "$HERE/install.expected" "$OUT"; then
  echo "install: PASS ($(grep -c '^== ' "$OUT") commands as the book shows them)"
else
  echo "install: FAIL (above: the book's lines <, this run's >)"
  exit 1
fi
