#!/bin/bash
# The dazy Book and The dazzle Book on the web, each set from its own
# repository by the Scaly DSSSL engine with the dazy stylesheets for DocBook
# -- html.dsl of the outfit for DocBook, in the dazy checkout -- into
# website/dazy/book/ and website/dazzle/book/: a page for each part, chapter
# and appendix, index.html with the contents, the index of the book as a
# page, and beside them the style sheet, the script of the search and the
# file it searches (dazy.css, dazy-search.js, dazy-index.js), which the
# stylesheets write. Then each book as PDF beside its pages, dazy-book.pdf
# and dazzle-book.pdf, set with the book's own stylesheet as its repository
# says. The pages are written anew each time; what is in book/ before goes.
#
#   docs/books.sh              both books
#   docs/books.sh dazy         one of them
#   BOOKS_PDF=no docs/books.sh the pages alone
#
# What is set is what is COMMITTED in the two checkouts, not what lies in
# them: each HEAD is exported, and the books are set from the exports, so a
# chapter somebody is writing on does not go up half written.
# BOOKS_TREE=working sets the checkouts as they stand.
#
# What it needs:
#   DAZZLE       the engine (default ../scalyc/build/dazzle, as html.sh): one
#                with the output option -t sgml-html, a dazzle of 2026-12-25
#                or newer
#   DAZY_REPO    the dazy checkout (default ../../dazy): the outfit for
#                DocBook in docbook/ with its html.dsl, and the book in book/
#   DAZZLE_REPO  the dazzle checkout (default ../../dazzle): its book in book/
#
# Every page names three files outside its book directory, which are the
# portal's and not the stylesheets': ../../fonts/fonts.css (the two faces of
# scaly.io, served by the site itself), ../book-look.css (the colours and
# the faces of scaly.io over those of dazy.css) and ../book-look.js (the way
# back from a book to its pages on the portal). The last two and site.css,
# site.js are the same files under dazy/ and dazzle/; this script says so
# where they are not.
cd "$(dirname "$0")" || exit 1
export SP_ENCODING=utf-8

DAZZLE="${DAZZLE:-../scalyc/build/dazzle}"
[ -x "$DAZZLE" ] || { echo "books.sh: no engine at $DAZZLE -- run ./mkp with the dazzle checkout beside this one, or set DAZZLE"; exit 1; }
case "$DAZZLE" in /*) ;; *) DAZZLE="$PWD/$DAZZLE" ;; esac
DAZY_REPO="$(cd "${DAZY_REPO:-../../dazy}" 2>/dev/null && pwd)" || { echo "books.sh: no dazy checkout (set DAZY_REPO)"; exit 1; }
DAZZLE_REPO="$(cd "${DAZZLE_REPO:-../../dazzle}" 2>/dev/null && pwd)" || { echo "books.sh: no dazzle checkout (set DAZZLE_REPO)"; exit 1; }

T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
if [ "${BOOKS_TREE:-head}" != working ]; then
  for one in dazy dazzle; do
    if [ "$one" = dazy ]; then from="$DAZY_REPO"; else from="$DAZZLE_REPO"; fi
    mkdir -p "$T/$one"
    git -C "$from" archive HEAD | tar -x -C "$T/$one" || { echo "books.sh: the HEAD of $from is not exported"; exit 1; }
    echo "books.sh: $one at $(git -C "$from" rev-parse --short=7 HEAD)"
  done
  DAZY_REPO="$T/dazy"; DAZZLE_REPO="$T/dazzle"
  # the dazy Book names a copy of the outfit that is not in its repository
  # (its document type is read from there, for the pages as for the PDF):
  # the outfit's script lays it, here into the export
  if [ ! -d "$DAZY_REPO/book/docbook" ]; then
    python3 "$DAZY_REPO/docbook/outfit.py" "$DAZY_REPO/book/docbook" > /dev/null || { echo "books.sh: the outfit is not laid beside the dazy Book (python3 docbook/outfit.py)"; exit 1; }
  fi
fi
OUTFIT="$DAZY_REPO/docbook"
[ -f "$OUTFIT/dsssl/html.dsl" ] || { echo "books.sh: $OUTFIT/dsssl/html.dsl is not there -- this dazy has no stylesheets for HTML yet"; exit 1; }

for f in site.css site.js book-look.css book-look.js; do
  cmp -s "website/dazy/$f" "website/dazzle/$f" || { echo "books.sh: website/dazy/$f and website/dazzle/$f differ -- they are one file, kept twice"; exit 1; }
done

# book <name> <repository>: the pages into website/<name>/book, then the PDF
book() {
  name="$1"; repo="$2"
  out="$PWD/website/$name/book"
  [ -f "$repo/book/$name-book.xml" ] || { echo "books.sh: no $repo/book/$name-book.xml"; return 1; }
  rm -rf "$out"
  mkdir -p "$out"
  # the pages are written where the engine is started; two parameters are
  # given for this run: the portal's style sheets and script, named by
  # every page behind the stylesheets' own
  ( cd "$out" && "$DAZZLE" -t sgml-html \
      -V "(define %html-css-more% '(\"../../fonts/fonts.css\" \"../book-look.css\"))" \
      -V "(define %html-script-more% '(\"../book-look.js\"))" \
      -d "$OUTFIT/dsssl/html.dsl" "$OUTFIT/xml.dcl" "$repo/book/$name-book.xml" ) \
    || { echo "books.sh: the engine did not set $name-book.xml as HTML (has it -t sgml-html?)"; return 1; }
  for f in index.html index-index.html dazy.css dazy-search.js dazy-index.js; do
    [ -s "$out/$f" ] || { echo "books.sh: no $f among the pages of the $name book"; return 1; }
  done
  echo "books.sh: the $name book -- $(ls "$out"/*.html | wc -l | tr -d ' ') pages in website/$name/book ($(du -sh "$out" | cut -f1 | tr -d ' '))"
  [ "${BOOKS_PDF:-yes}" = no ] && return 0
  # the PDF as the book's repository sets it: its own stylesheet over its
  # copy of the outfit, started in book/
  [ -f "$repo/book/docbook/xml.dcl" ] || { echo "books.sh: $repo/book/docbook is not there -- lay the outfit there first (python3 docbook/outfit.py book/docbook, in the dazy checkout)"; return 1; }
  ( cd "$repo/book" && "$DAZZLE" -t pdf -o "$out/$name-book.pdf" -d "style/$name-book.dsl" docbook/xml.dcl "$name-book.xml" ) \
    || { echo "books.sh: the engine did not set $name-book.xml as PDF"; return 1; }
  head -c 5 "$out/$name-book.pdf" | grep -q '%PDF-' || { echo "books.sh: $name-book.pdf is no PDF"; return 1; }
  echo "books.sh: $name-book.pdf ($(du -h "$out/$name-book.pdf" | cut -f1 | tr -d ' '))"
}

case "${1:-both}" in
  dazy) book dazy "$DAZY_REPO" || exit 1 ;;
  dazzle) book dazzle "$DAZZLE_REPO" || exit 1 ;;
  both) book dazy "$DAZY_REPO" || exit 1; book dazzle "$DAZZLE_REPO" || exit 1 ;;
  *) echo "usage: docs/books.sh [dazy|dazzle]"; exit 2 ;;
esac
