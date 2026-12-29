#!/bin/bash
# web/repl/build.sh [out-dir] -- the REPL's page and the Scaly Playground:
# index.html, playground.html (tour.html, the tour's old address, leads
# there), worker.mjs, side.mjs, load.mjs and notes.mjs of this directory, and beside
# them in out-dir (default: this directory) what is built or taken from the
# tree --
#   scaly.wasm    the tool built for WebAssembly (tools/wasm/repl.sh build;
#                 SCALY_WASM_LLVM, default ~/scaly-wasm) without its names
#                 and the C library's DWARF: 54 MB become 31 (llvm-strip)
#   wasi.mjs      the page's WASI host, web/wasi.mjs of the standard library,
#                 and beside it the host of the page's graphics card
#                 (gpu-host.mjs, gpu-worker.mjs, gpu.mjs), for a program
#                 run with `scaly run --gpu`
#   stdlib.json   the standard library's files, which the REPL compiles every
#                 entry against: path under /scaly (SCALY_HOME) -> base64
#   playground.json  what the compiler in a page needs to BUILD a program for
#                 wasm32-wasip1-threads (web/fractals's editor): the
#                 standard library compiled for it, as the compiler's own
#                 cache holds it, its C files compiled, and the C library --
#                 made by running that compiler (tools/wasm/precache.mjs),
#                 which also builds and runs a program with it
#   tour-steps.htm  the tour's steps, set from the tutorial's "A Tour of
#                 Scaly" by the DSSSL engine (docs/dsssl/scaly-tour.dsl; the
#                 engine ./mkp builds, scalyc/build/dazzle, or DAZZLE): the
#                 playground's first chapter
#   playground-steps.htm  the playground's own chapters, set from
#                 docs/scaly-playground.xml (docs/dsssl/scaly-playground.dsl)
#   playground-steps.de.htm  the playground in German, the tour translated
#                 as its first chapter (docs/scaly-playground.de.xml)
#   lizard.svg    Scaly's lizard (docs/website/scaly-lizard.svg)
# and these compressed beside them (compress.mjs; scaly.wasm.br is 6.4 MB),
# which serve.mjs sends where the browser accepts it. Needs a
# wasi-sdk ($WASI_SDK, else ~/opt/wasi-sdk-*) for its llvm-strip.
# Then serve it cross-origin isolated:
#
#   web/repl/build.sh && node web/repl/serve.mjs
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
TREE="$(cd "$HERE/../.." && pwd)"
OUT="${1:-$HERE}"
L="${SCALY_WASM_LLVM:-$HOME/scaly-wasm}"
W="${WASI_SDK:-}"
if [ -z "$W" ]; then
  for cand in "$HOME"/opt/wasi-sdk-*; do [ -d "$cand" ] && W="$cand"; done
fi
cd "$TREE"
STDLIB="packages/scaly/$(tools/version.sh scaly)"
if [ ! -f "$L/scaly.wasm" ]; then
  echo "web/repl/build.sh: no $L/scaly.wasm -- build it with tools/wasm/repl.sh build" >&2
  exit 3
fi
mkdir -p "$OUT"
if [ "$OUT" != "$HERE" ]; then
  cp "$HERE/index.html" "$HERE/playground.html" "$HERE/tour.html" "$HERE/worker.mjs" "$HERE/runner.mjs" "$HERE/side.mjs" "$HERE/load.mjs" "$HERE/notes.mjs" \
     "$HERE/serve.mjs" "$HERE/compress.mjs" "$OUT/"
fi
"$W/bin/llvm-strip" -o "$OUT/scaly.wasm" "$L/scaly.wasm"
cp "$STDLIB/web/wasi.mjs" "$STDLIB/web/gpu.mjs" "$STDLIB/web/gpu-host.mjs" "$STDLIB/web/gpu-worker.mjs" \
   "$STDLIB/web/threads.mjs" "$STDLIB/web/thread.mjs" "$OUT/"
# a node that STARTS (tools/node.sh): one that is merely there can abort in the loader
NODE=$(tools/node.sh) || { echo "web/repl/build.sh: no node that starts" >&2; exit 3; }
"$NODE" "$HERE/stdlib.mjs" "$TREE" "$STDLIB" > "$OUT/stdlib.json"
"$NODE" --no-warnings --stack-size=65500 "$TREE/tools/wasm/precache.mjs" "$L/scaly.wasm" "$TREE" "$OUT/playground.json"
"$NODE" "$HERE/compress.mjs" "$OUT/scaly.wasm" "$OUT/stdlib.json" "$OUT/playground.json"
DAZZLE="${DAZZLE:-$TREE/scalyc/build/dazzle}"
if [ ! -x "$DAZZLE" ]; then
  echo "web/repl/build.sh: no DSSSL engine at $DAZZLE for the tour -- run ./mkp with the dazzle checkout beside this one" >&2
  exit 3
fi
# in docs/, each read with the declaration of the outfit for DocBook
# (docbook/xml.dcl, named before the document), the file moved out
(cd "$TREE/docs" && rm -f tour-steps.htm && SP_ENCODING=utf-8 "$DAZZLE" -t sgml -d dsssl/scaly-tour.dsl docbook/xml.dcl scaly-book.xml)
mv "$TREE/docs/tour-steps.htm" "$OUT/tour-steps.htm"
for doc in scaly-playground.xml scaly-playground.de.xml; do
  (cd "$TREE/docs" && rm -f playground-steps*.htm && SP_ENCODING=utf-8 "$DAZZLE" -t sgml -d dsssl/scaly-playground.dsl docbook/xml.dcl "$doc")
  mv "$TREE"/docs/playground-steps*.htm "$OUT/"
done
cp "$TREE/docs/website/scaly-lizard.svg" "$OUT/lizard.svg"
size() { du -sh "$1" | cut -f1; }
echo "web/repl/build.sh: $OUT -- the compiler $(size "$OUT/scaly.wasm") ($(size "$OUT/scaly.wasm.br") brotli), the standard library $(size "$OUT/stdlib.json") ($(size "$OUT/stdlib.json.br")), for a build $(size "$OUT/playground.json") ($(size "$OUT/playground.json.br"))"
