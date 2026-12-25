#!/bin/bash
# web/repl/deploy-dazzle.sh -- the plain page on which a stylesheet and a
# document of one's own are set (web/dazzle/ of the dazzle checkout beside
# this one, or DAZZLE_REPO) to https://scaly.io/play/dazzle/: files typed or
# opened, fonts, options, the engine as a program for WebAssembly run once
# for every change. It is the oldest of the pages that show dazzle and stays
# for what the others do not do; the portal leads with them
# (website/dazzle/index.html, where a stylesheet sets its page at the head
# of the page, and website/dazy/, the editor), and this page says so.
#
# The page and pages.mjs are those of the dazzle checkout's HEAD, not of its
# working tree. The engine, dazzle.wasm with the WASI host beside it, is
# taken from DAZZLE_WEB (a directory as dazzle's web/build.sh dazzle writes
# it), else built from that checkout as it stands through its web/build.sh,
# with an INSTALLED Scaly (SCALYC, else the scalyc on the PATH) and a
# wasi-sdk -- not with this tree's compiler, which is as old as its last
# build.
#
# What goes up is the page of the repository with three things laid over it
# here (the python below): the portal's two faces from /fonts/ and its
# colours, light and dark; the links at its head, which lead to the
# portal's pages; and a line under its first paragraph that says what this
# page is and where the newer things are. The addresses are relative
# (../../fonts/fonts.css), so the page is read under any path, and it asks
# no other host for anything. A page whose text has changed so that one of
# the pieces finds no place stops the script.
#
# The page needs no cross-origin isolation (it runs dazzle on its own
# thread); under /play/ it gets it anyway, which costs nothing for files of
# one origin. docs/deploy.sh leaves play/ out of its sync.
#
#   web/repl/deploy-dazzle.sh                 build and upload
#   web/repl/deploy-dazzle.sh --build <dir>   build into <dir> and upload nothing
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
TREE="$(cd "$HERE/../.." && pwd)"
DAZZLE_REPO="${DAZZLE_REPO:-$TREE/../dazzle}"
B=s3://scaly.io/play/dazzle
DISTRIBUTION=E3INKQI1B221G9
if [ ! -f "$DAZZLE_REPO/web/dazzle/index.html" ]; then
  echo "web/repl/deploy-dazzle.sh: no dazzle checkout at $DAZZLE_REPO (set DAZZLE_REPO)" >&2
  exit 3
fi
DAZZLE_REPO="$(cd "$DAZZLE_REPO" && pwd)"

W="$(mktemp -d)"
trap 'rm -rf "$W"' EXIT
OUT="$W/page"
if [ "${1:-}" = --build ]; then OUT="${2:?usage: web/repl/deploy-dazzle.sh --build <dir>}"; fi
mkdir -p "$OUT"

# the engine
if [ -n "${DAZZLE_WEB:-}" ]; then
  for f in dazzle.wasm wasi.mjs; do
    [ -f "$DAZZLE_WEB/$f" ] || { echo "web/repl/deploy-dazzle.sh: no $f in $DAZZLE_WEB (DAZZLE_WEB: what dazzle's web/build.sh dazzle writes)" >&2; exit 3; }
  done
  engine="$DAZZLE_WEB"
  from="DAZZLE_WEB"
else
  SCALYC="${SCALYC:-$(command -v scalyc 2>/dev/null || true)}"
  [ -n "$SCALYC" ] || { echo "web/repl/deploy-dazzle.sh: no installed scalyc on the PATH (set SCALYC, or DAZZLE_WEB to an engine that is built)" >&2; exit 3; }
  engine="$W/engine"
  ulimit -s 65520 2>/dev/null || true
  "$DAZZLE_REPO/web/build.sh" dazzle "$engine" "$SCALYC"
  from="the checkout as it stands"
fi
cp "$engine/dazzle.wasm" "$engine/wasi.mjs" "$OUT/"

# the page, as its repository has it
commit="$(git -C "$DAZZLE_REPO" rev-parse --short=7 HEAD)"
git -C "$DAZZLE_REPO" show HEAD:web/dazzle/pages.mjs > "$OUT/pages.mjs"
git -C "$DAZZLE_REPO" show HEAD:web/dazzle/index.html > "$W/index.html"

# ... dressed: each piece goes in at a place that is in the page exactly once
python3 - "$W/index.html" "$OUT/index.html" <<'DRESSED'
import sys
page = open(sys.argv[1], encoding='utf-8').read()

def at(place, text, before=False, instead=False):
    global page
    if page.count(place) != 1:
        sys.exit('web/repl/deploy-dazzle.sh: the page of the dazzle checkout has %d times, not once: %s' % (page.count(place), place))
    page = page.replace(place, text if instead else text + place if before else place + text)

# the icons from where the page lies, not from the top of a host
for icon in ('favicon.svg', 'favicon.ico', 'apple-touch-icon.png'):
    at('href="/%s"' % icon, 'href="../../%s"' % icon, instead=True)
# the portal's faces, before the page's own style
at('<style>\n', '<link rel="stylesheet" href="../../fonts/fonts.css">\n', before=True)
# ... and its colours, stone and emerald, light or dark, behind the page's own rules
at('</style>\n', '''  /* scaly.io's faces and colours over the page's own */
  :root {
    --bg: #fafaf9; --panel: #ffffff; --ink: #1c1917; --muted: #6b645f; --line: #e7e5e4;
    --accent: #047857; --ok: #047857; --bad: #b91c1c; --code: #f1f1ef; --desk: #e9e9ec;
  }
  @media (prefers-color-scheme: dark) {
    :root {
      --bg: #131715; --panel: #1a1f1c; --ink: #e7e5e4; --muted: #a8a29e; --line: #2a302d;
      --accent: #6ee7b7; --ok: #6ee7b7; --bad: #f87171; --code: #0a0c0b; --desk: #0d100f;
    }
    button.primary { color: #052e1f; }
  }
  body { font-family: 'DM Sans', ui-sans-serif, system-ui, -apple-system, 'Segoe UI', sans-serif; }
  #filename, #args, #env, textarea, .cmd, pre, code {
    font-family: 'JetBrains Mono', ui-monospace, SFMono-Regular, Menlo, Consolas, monospace; }
  .sheet a:hover, .sheet a:focus-visible { background: rgba(5, 150, 105, .12); outline-color: rgba(5, 150, 105, .4); }
  p.where { margin: -12px 0 20px; }
''', before=True)
# the links at its head: the portal's pages, then the source
at('''      <a href="https://github.com/rschleitzer/dazzle">dazzle on GitHub</a>
      <a href="https://scaly.io/">scaly.io</a>
''', '''      <a href="../../dazzle/">dazzle</a>
      <a href="../../dazy/">dazy</a>
      <a href="../../dazzle/book/">The dazzle Book</a>
      <a href="https://github.com/rschleitzer/dazzle">GitHub</a>
      <a href="../../">scaly.io</a>
''', instead=True)
at('<a href="https://scaly.io/scaly/">Scaly</a>', '<a href="../../scaly/">Scaly</a>', instead=True)
# what this page is, and where the newer things are
at('''  leaves the page.</p>
''', '''  <p class="lead where">A plain page to try a stylesheet of your own, with files, fonts and options. Newer:
  <a href="../../dazzle/">dazzle's own pages</a> begin with a stylesheet that sets its page as you type and hands you
  the PDF, <a href="../../dazy/">dazy</a> is the editor in which you type into the page itself, and
  <a href="../../dazzle/book/">The dazzle Book</a> teaches the language.</p>
''')
open(sys.argv[2], 'w', encoding='utf-8').write(page)
DRESSED

for f in index.html pages.mjs wasi.mjs dazzle.wasm; do
  [ -s "$OUT/$f" ] || { echo "web/repl/deploy-dazzle.sh: the built page has no $f" >&2; exit 1; }
done
echo "web/repl/deploy-dazzle.sh: the page of dazzle $commit, the engine ($(wc -c < "$OUT/dazzle.wasm" | tr -d ' ') bytes) from $from"
if [ "${1:-}" = --build ]; then exit 0; fi

up() { aws s3 cp --only-show-errors "$OUT/$1" "$B/$1" --cache-control no-cache --content-type "$2"; }
up index.html 'text/html; charset=utf-8'
for f in pages.mjs wasi.mjs; do up "$f" 'text/javascript; charset=utf-8'; done
up dazzle.wasm application/wasm
aws cloudfront create-invalidation --distribution-id "$DISTRIBUTION" --paths '/play/dazzle/*' --query Invalidation.Id --output text
echo "web/repl/deploy-dazzle.sh: https://scaly.io/play/dazzle/"
