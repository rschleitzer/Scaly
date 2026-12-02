#!/bin/bash
# web/fractals/build.sh [out-dir] [scalyc-binary] -- the fractal showcase:
# index.html and runner.mjs of this directory, the program (fractals.scaly,
# shown on the page too) built for wasm32-wasip1-threads with --gpu as
# fractals.wasm, and beside them the standard library's page
# hosts (web/ of its version: the WASI host, the threads', the card's). Into
# out-dir, default this directory's site/ (not in the repository). The tool
# is the one beside the compiler (tools/scaly-of.sh; default
# scalyc/build/scalyc). Needs a wasi-sdk ($WASI_SDK, else ~/opt/wasi-sdk-*);
# answers 3 without one. Then serve it cross-origin isolated -- its threads
# share memory:
#
#   web/fractals/build.sh && node web/repl/serve.mjs web/fractals/site 8766
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
TREE="$(cd "$HERE/../.." && pwd)"
OUT="${1:-$HERE/site}"
COMPILER="${2:-$TREE/scalyc/build/scalyc}"
cd "$TREE"
W="${WASI_SDK:-}"
if [ -z "$W" ]; then
  for cand in "$HOME"/opt/wasi-sdk-*; do [ -d "$cand" ] && W="$cand"; done
fi
if [ -z "$W" ] || [ ! -x "$W/bin/clang" ]; then
  echo "web/fractals/build.sh: no wasi-sdk (set WASI_SDK)" >&2
  exit 3
fi
TOOL=$(tools/scaly-of.sh "$COMPILER")
WEB="packages/scaly/$(tools/version.sh scaly)/web"
mkdir -p "$OUT"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
# On Windows the clang itself: the tool starts the C compiler through
# cmd.exe, which runs no shell script, and the clang.cfg beside it names
# the same sysroot (the short spelling survives a space in the path)
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*) WASI_CC=$(cygpath -ms "$W/bin/clang.exe") ;;
  *) printf '#!/bin/sh\nexec "%s/bin/clang" --sysroot="%s/share/wasi-sysroot" "$@"\n' "$W" "$W" > "$WORK/cc"
     chmod 755 "$WORK/cc"; WASI_CC="$WORK/cc" ;;
esac
SCALY_CC="$WASI_CC" SCALY_CACHE="${SCALY_CACHE:-$WORK/cache}" \
  "$TOOL" build --release --target wasm32-wasip1-threads --gpu "$HERE/fractals.scaly" -o "$OUT/fractals.wasm"
cp "$HERE/index.html" "$HERE/runner.mjs" "$HERE/fractals.scaly" "$OUT/"
cp "$WEB/wasi.mjs" "$WEB/threads.mjs" "$WEB/thread.mjs" "$WEB/gpu.mjs" "$WEB/gpu-host.mjs" "$WEB/gpu-worker.mjs" "$OUT/"
echo "web/fractals/build.sh: $OUT ($(du -h "$OUT/fractals.wasm" | cut -f1) the program)"
