#!/bin/bash
# web/repl/deploy-dazy.sh -- the pages on which dazy is tried in a browser
# (tools/site.sh of the dazy checkout beside this one, or DAZY_REPO) to
# https://scaly.io/play/dazy/: its start page, letter/ (the sample page)
# and book/ (a small book in DocBook, in the application's page without the
# program). The portal's own pages take their pieces from there:
# website/dazy/index.html the editor and website/dazzle/index.html the
# engine, both out of letter/ (core.wasm, engine.wasm and the modules beside
# them) -- so a change of a name there is a change of those two pages'
# live.mjs.
#
# What is built is the dazy checkout's HEAD, not its working tree: the
# commit is exported, the package opensp linked into the export from the
# dazzle checkout (DAZZLE_REPO, default the one beside this tree), and
# tools/site.sh run there. It builds with an INSTALLED Scaly (SCALY, else
# the scaly on the PATH) and needs a wasi-sdk and python3; the engine is
# DAZZLE_WEB (a directory with engine.wasm and engine.mjs, as dazzle's
# web/build.sh dazzle writes it), else built from that dazzle checkout as it
# stands.
#
# The libraries and the modules go up compressed under their plain names,
# with Content-Encoding: br (as web/repl/deploy.sh sends the compiler): 6 MB
# of files are 1.4 MB on their way, which the portal's pages say. Under
# /play/ the pages are sent cross-origin isolated, which costs nothing for
# files of one origin. docs/deploy.sh leaves play/ out of its sync.
#
#   web/repl/deploy-dazy.sh             build and upload
#   web/repl/deploy-dazy.sh --build <dir>   build into <dir> and upload nothing
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
TREE="$(cd "$HERE/../.." && pwd)"
DAZY_REPO="${DAZY_REPO:-$TREE/../dazy}"
DAZZLE_REPO="${DAZZLE_REPO:-$TREE/../dazzle}"
B=s3://scaly.io/play/dazy
DISTRIBUTION=E3INKQI1B221G9
[ -f "$DAZY_REPO/tools/site.sh" ] || { echo "web/repl/deploy-dazy.sh: no dazy checkout at $DAZY_REPO (set DAZY_REPO)" >&2; exit 3; }
[ -d "$DAZZLE_REPO/packages/opensp" ] || { echo "web/repl/deploy-dazy.sh: no dazzle checkout at $DAZZLE_REPO (set DAZZLE_REPO)" >&2; exit 3; }
DAZZLE_REPO="$(cd "$DAZZLE_REPO" && pwd)"
SCALY="${SCALY:-$(command -v scaly 2>/dev/null || true)}"
[ -n "$SCALY" ] || { echo "web/repl/deploy-dazy.sh: no installed scaly on the PATH (set SCALY)" >&2; exit 3; }
NODE="${NODE:-$(command -v node 2>/dev/null || true)}"
[ -n "$NODE" ] || { echo "web/repl/deploy-dazy.sh: no node, to compress the libraries and the modules with" >&2; exit 3; }

W="$(mktemp -d)"
trap 'rm -rf "$W"' EXIT
OUT="$W/site"
if [ "${1:-}" = --build ]; then OUT="${2:?usage: web/repl/deploy-dazy.sh --build <dir>}"; fi

commit="$(git -C "$DAZY_REPO" rev-parse --short=7 HEAD)"
mkdir -p "$W/dazy"
git -C "$DAZY_REPO" archive HEAD | tar -x -C "$W/dazy"
ln -s "$DAZZLE_REPO/packages/opensp" "$W/dazy/packages/opensp"
ulimit -s 65520 2>/dev/null || true
( cd "$W/dazy" && tools/site.sh "$OUT" "$SCALY" )
for f in index.html letter/index.html letter/core.wasm letter/engine.wasm letter/core.mjs letter/engine.mjs letter/editor.mjs letter/view.mjs letter/bar.mjs letter/pages.mjs letter/wasi.mjs book/index.html; do
  [ -f "$OUT/$f" ] || { echo "web/repl/deploy-dazy.sh: the built pages have no $f" >&2; exit 1; }
done
echo "web/repl/deploy-dazy.sh: built from dazy $commit ($(find "$OUT" -type f | wc -l | tr -d ' ') files)"
if [ "${1:-}" = --build ]; then exit 0; fi

type_of() {
  case "$1" in
    *.html) echo 'text/html; charset=utf-8' ;;
    *.mjs|*.js) echo 'text/javascript; charset=utf-8' ;;
    *.json) echo 'application/json' ;;
    *.wasm) echo 'application/wasm' ;;
    *.css) echo 'text/css; charset=utf-8' ;;
    *.svg) echo 'image/svg+xml' ;;
    *.png) echo 'image/png' ;;
    *.pdf) echo 'application/pdf' ;;
    *.xml|*.dtd|*.dcl|*.dsl|*.ed|*.md|*.aff|*.dic|*.outfit|*/catalog|*/LICENSE) echo 'text/plain; charset=utf-8' ;;
    *) echo 'application/octet-stream' ;;
  esac
}
( cd "$OUT" && find . -type f | sed 's|^\./||' | sort ) > "$W/files"
while IFS= read -r f; do
  case "$f" in
    *.wasm|*.mjs)
      "$NODE" "$HERE/compress.mjs" "$OUT/$f"
      aws s3 cp --only-show-errors "$OUT/$f.br" "$B/$f" --cache-control no-cache --content-type "$(type_of "$f")" --content-encoding br ;;
    *)
      aws s3 cp --only-show-errors "$OUT/$f" "$B/$f" --cache-control no-cache --content-type "$(type_of "$f")" ;;
  esac
done < "$W/files"
aws cloudfront create-invalidation --distribution-id "$DISTRIBUTION" --paths '/play/dazy/*' --query Invalidation.Id --output text
echo "web/repl/deploy-dazy.sh: https://scaly.io/play/dazy/ -- dazy $commit"
