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
# The start page goes up with three things laid over it here (the python
# below): the portal's two faces from /fonts/ and its colours; a line that
# leads to dazy's pages on the portal; and the commit and the day it was
# built from, which tools/site.sh asks git for and cannot learn in an
# export. A start page whose text has changed so that one of the pieces
# finds no place stops the script. letter/ and book/ are the editor's own
# pages and stay as the application has them, in the system's faces.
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

# the start page dressed: each piece goes in at a place that is in it exactly once
day="$(git -C "$DAZY_REPO" log -1 --format=%cd --date=format:%Y-%m-%d)"
python3 - "$OUT/index.html" "$commit" "$day" <<'DRESSED'
import sys
path, commit, day = sys.argv[1:4]
page = open(path, encoding='utf-8').read()

def at(place, text, before=False, instead=False):
    global page
    if page.count(place) != 1:
        sys.exit('web/repl/deploy-dazy.sh: the start page of the dazy checkout has %d times, not once: %s' % (page.count(place), place))
    page = page.replace(place, text if instead else text + place if before else place + text)

# the portal's faces, before the page's own style
at('<style>\n', '<link rel="stylesheet" href="../../fonts/fonts.css">\n', before=True)
# ... and its colours, behind the page's own rules
at('</style>\n', '''  /* scaly.io's faces and colours over the page's own */
  html { background: #fafaf9; }
  body { color: #1c1917; font-family: 'DM Sans', ui-sans-serif, system-ui, sans-serif; }
  .lead, .note, footer { color: #6b645f; }
  a, .tries strong { color: #047857; }
  .tries a { border-color: #e7e5e4; box-shadow: 0 1px 2px rgba(28, 25, 23, .06), 0 4px 16px rgba(28, 25, 23, .06); }
  .tries a:hover, .tries a:focus { border-color: #059669; }
  pre { border-color: #e7e5e4; }
  pre, code { font-family: 'JetBrains Mono', ui-monospace, monospace; font-variant-ligatures: none; }
''', before=True)
# where dazy is told of on the portal
at('<div class="tries">\n', '''<p>On scaly.io: <a href="../../dazy/">what dazy is and how it is installed</a>, <a href="../../dazy/docbook/">a book in DocBook</a>,
<a href="../../dazy/book/">The dazy Book</a>.</p>

''', before=True)
# what an export of the commit cannot say of itself
at('built from the commit unknown of an unknown day.', 'built from the commit %s of %s.' % (commit, day), instead=True)
open(path, 'w', encoding='utf-8').write(page)
DRESSED
echo "web/repl/deploy-dazy.sh: built from dazy $commit of $day ($(find "$OUT" -type f | wc -l | tr -d ' ') files)"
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
