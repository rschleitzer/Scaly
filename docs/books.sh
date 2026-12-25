#!/bin/bash
# The books of the site, each set by the Scaly DSSSL engine with the dazy
# stylesheets for DocBook as pages of HTML -- a page for each part, chapter
# and appendix, index.html with the contents, the index of the book as a
# page, and beside them the style sheet, the script of the search and the
# file it searches (dazy.css, dazy-search.js, dazy-index.js), which the
# stylesheets write -- and as PDF beside its pages:
#
#   lang    The Scaly Programming Language (scaly-spec.xml) into
#           website/lang/, with scaly-spec.pdf
#   ml      Machine Learning with Scaly in English and in German
#           (scaly-ml.xml, scaly-ml.de.xml), both into website/ml/ -- the
#           German pages beside the English ones as field.de.htm,
#           index.de.html, dazy-index.de.js --, with scaly-ml.pdf and
#           scaly-ml.de.pdf, the pictures in fig/ and the formulas' font in
#           fonts/
#   dazy    The dazy Book, from the dazy checkout, into website/dazy/book/,
#           with dazy-book.pdf
#   dazzle  The dazzle Book, from the dazzle checkout, into
#           website/dazzle/book/, with dazzle-book.pdf
#
#   docs/books.sh              all four
#   docs/books.sh lang         one of them (lang, ml, dazy, dazzle)
#   docs/books.sh scaly        the two of this repository, lang and ml
#   docs/books.sh both         the two of the other repositories, dazy and dazzle
#   BOOKS_PDF=no docs/books.sh the pages alone
#
# The two books of this repository are set with the outfit for DocBook as
# it lies in docbook/ -- a copy, which `python3 <dazy>/docbook/outfit.py
# docs/docbook` lays and renews; docbook/dazy.outfit says its version -- and
# with a stylesheet of their own over it: dsssl/scaly-html.dsl for the pages
# (the names of the files, which are the addresses the site has had; the
# portal's look, book/book.css; the script of the listings, book/book.js)
# and dsssl/scaly-print.dsl for the PDFs, whose text is set in the Latin
# Modern of book/fonts. They are set as they lie in the working tree. Their
# pages are written anew each time; then docs/runnable.py runs every
# listing with this tree's tool and writes runnable.js -- the ones that run
# get a Run button --, and for ml docs/figures.py runs the pictures'
# programs (ml/fig/) into fig/, beside the pictures of pages (ml/shot/).
#
# The dazy Book and The dazzle Book are set from their own repositories
# with html.dsl of the outfit in the dazy checkout and each with the
# stylesheet its repository has for its PDF. What is set is what is
# COMMITTED in the two checkouts, not what lies in them: each HEAD is
# exported, and the books are set from the exports, so a chapter somebody
# is writing on does not go up half written. BOOKS_TREE=working sets the
# checkouts as they stand. The pages are written anew each time; what is in
# book/ before goes.
#
# What it needs:
#   DAZZLE       the engine (default ../scalyc/build/dazzle, which ./mkp
#                builds out of the dazzle checkout beside this one): one
#                with the output option -t sgml-html and the breaks of a
#                long name, a dazzle of 2026-12-25 or newer
#   SCALY        this tree's tool, for lang and ml (default
#                ../scalyc/build/scaly, which ./build.sh builds)
#   DAZY_REPO    for dazy and dazzle: the dazy checkout (default
#                ../../dazy), the outfit for DocBook in docbook/ with its
#                html.dsl, and the book in book/
#   DAZZLE_REPO  for dazzle: the dazzle checkout (default ../../dazzle),
#                its book in book/
#
# Every page of The dazy Book and The dazzle Book names three files outside
# its book directory, which are the portal's and not the stylesheets':
# ../../fonts/fonts.css (the two faces of scaly.io, served by the site
# itself), ../book-look.css (the colours and the faces of scaly.io over
# those of dazy.css) and ../book-look.js (the way back from a book to its
# pages on the portal). The last two and site.css, site.js are the same
# files under dazy/ and dazzle/; this script says so where they are not.
cd "$(dirname "$0")" || exit 1
export SP_ENCODING=utf-8

DAZZLE="${DAZZLE:-../scalyc/build/dazzle}"
[ -x "$DAZZLE" ] || { echo "books.sh: no engine at $DAZZLE -- run ./mkp with the dazzle checkout beside this one, or set DAZZLE"; exit 1; }
case "$DAZZLE" in /*) ;; *) DAZZLE="$PWD/$DAZZLE" ;; esac
WHAT="${1:-all}"
case "$WHAT" in
  all|scaly|both|lang|ml|dazy|dazzle) ;;
  *) echo "usage: docs/books.sh [all|scaly|both|lang|ml|dazy|dazzle]"; exit 2 ;;
esac

T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT

# The output option the stylesheets are written for: a line end behind a
# start tag written as a line end. An engine without it takes the option
# for -t sgml and writes other pages without a word, so it is asked first.
printf '(declare-flow-object-class element "UNREGISTERED::James Clark//Flow Object Class::element")\n(root (make element gi: "p" (literal "\n" "x")))\n' > "$T/option.dsl"
printf '<!DOCTYPE d [<!ELEMENT d (#PCDATA)>]><d>x</d>\n' > "$T/option.sgml"
[ "$("$DAZZLE" -t sgml-html -d "$T/option.dsl" "$T/option.sgml" 2> /dev/null | tr -d '\r\n')" = "<p>x</p>" ] \
  || { echo "books.sh: the engine at $DAZZLE has no -t sgml-html -- it is older than 2026-12-25; ./mkp builds today's out of the dazzle checkout beside this one, or set DAZZLE"; exit 1; }

# ---------------------------------------- the two books of other repositories

# the checkouts of dazy and dazzle, exported at their HEADs; the files of
# the portal that are kept twice
others() {
  DAZY_REPO="$(cd "${DAZY_REPO:-../../dazy}" 2>/dev/null && pwd)" || { echo "books.sh: no dazy checkout (set DAZY_REPO)"; return 1; }
  DAZZLE_REPO="$(cd "${DAZZLE_REPO:-../../dazzle}" 2>/dev/null && pwd)" || { echo "books.sh: no dazzle checkout (set DAZZLE_REPO)"; return 1; }

  if [ "${BOOKS_TREE:-head}" != working ]; then
    for one in dazy dazzle; do
      if [ "$one" = dazy ]; then from="$DAZY_REPO"; else from="$DAZZLE_REPO"; fi
      mkdir -p "$T/$one"
      git -C "$from" archive HEAD | tar -x -C "$T/$one" || { echo "books.sh: the HEAD of $from is not exported"; return 1; }
      echo "books.sh: $one at $(git -C "$from" rev-parse --short=7 HEAD)"
    done
    DAZY_REPO="$T/dazy"; DAZZLE_REPO="$T/dazzle"
    # the dazy Book names a copy of the outfit that is not in its repository
    # (its document type is read from there, for the pages as for the PDF):
    # the outfit's script lays it, here into the export
    if [ ! -d "$DAZY_REPO/book/docbook" ]; then
      python3 "$DAZY_REPO/docbook/outfit.py" "$DAZY_REPO/book/docbook" > /dev/null || { echo "books.sh: the outfit is not laid beside the dazy Book (python3 docbook/outfit.py)"; return 1; }
    fi
  fi
  OUTFIT="$DAZY_REPO/docbook"
  [ -f "$OUTFIT/dsssl/html.dsl" ] || { echo "books.sh: $OUTFIT/dsssl/html.dsl is not there -- this dazy has no stylesheets for HTML yet"; return 1; }

  for f in site.css site.js book-look.css book-look.js; do
    cmp -s "website/dazy/$f" "website/dazzle/$f" || { echo "books.sh: website/dazy/$f and website/dazzle/$f differ -- they are one file, kept twice"; return 1; }
  done
}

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

# ------------------------------------------------ the two books of this one

HERE="$PWD"
OWN_HTML="$HERE/dsssl/scaly-html.dsl"
OWN_PRINT="$HERE/dsssl/scaly-print.dsl"

# what both need: the copy of the outfit, the tool, the fonts of the PDFs
own() {
  [ -f docbook/dsssl/html.dsl ] && [ -f docbook/xml.dcl ] || { echo "books.sh: the outfit for DocBook is not in docs/docbook -- python3 <dazy>/docbook/outfit.py docs/docbook lays it"; return 1; }
  echo "books.sh: the outfit in docs/docbook is $(sed -n 's/^version: /version /p' docbook/dazy.outfit) of $(sed -n 's/^date: //p' docbook/dazy.outfit)"
  SCALY="${SCALY:-../scalyc/build/scaly}"
  [ -x "$SCALY" ] || { echo "books.sh: no tool at $SCALY for the Run buttons and the pictures -- ./build.sh builds it, or set SCALY"; return 1; }
  case "$SCALY" in /*) ;; *) SCALY="$PWD/$SCALY" ;; esac
  # the text and the formulas of the PDFs are set in the faces of book/fonts,
  # laid before those of the system
  FONTS="$HERE/book/fonts"
  for d in /System/Library/Fonts/Supplemental /System/Library/Fonts /Library/Fonts /usr/share/fonts /usr/local/share/fonts; do
    [ -d "$d" ] && FONTS="$FONTS:$d"
  done
  return 0
}

# pages <directory> <book.xml> [suffix]: the pages of a book, written where
# the engine is started; a book in another language has its suffix (".de")
# in the names of its files
pages() {
  dir="$1"; doc="$2"; suffix="${3:-}"
  ( cd "$dir" && "$DAZZLE" -t sgml-html ${suffix:+-V "(define %html-name-suffix% \"$suffix\")"} \
      -d "$OWN_HTML" "$HERE/docbook/xml.dcl" "$HERE/$doc" ) \
    || { echo "books.sh: the engine did not set $doc as HTML (has it -t sgml-html?)"; return 1; }
  for f in "index$suffix.html" "index-index$suffix.htm" dazy.css dazy-search.js "dazy-index$suffix.js"; do
    [ -s "$dir/$f" ] || { echo "books.sh: no $f among the pages of $doc"; return 1; }
  done
}

# pdf <directory to start in> <book.xml> <file.pdf>
pdf() {
  ( cd "$1" && DAZZLE_FONTS="$FONTS" "$DAZZLE" -t pdf -o "$3" -d "$OWN_PRINT" "$HERE/docbook/xml.dcl" "$HERE/$2" ) \
    || { echo "books.sh: the engine did not set $2 as PDF"; return 1; }
  head -c 5 "$3" | grep -q '%PDF-' || { echo "books.sh: $3 is no PDF"; return 1; }
  grep -aq "LMRoman10" "$3" || { echo "books.sh: $3 is not set in the Latin Modern of book/fonts"; return 1; }
  echo "books.sh: $(basename "$3") ($(du -h "$3" | cut -f1 | tr -d ' '))"
}

# The pages a directory has before it is written anew are addresses the
# site has: each must be among the pages written, or a link from somewhere
# leads nowhere. (A chapter is named by its xml:id.) BOOKS_ADDRESSES=free
# lets one go -- then leave a page at its address that forwards.
pages_before() { ( cd "$1" 2> /dev/null && ls *.htm index*.html 2> /dev/null ); }
pages_kept() {
  gone=0
  for page in $2; do
    [ -s "$1/$page" ] || { echo "books.sh: $(basename "$1")/$page was a page of the site and is not written any more"; gone=1; }
  done
  [ $gone = 0 ] || [ "${BOOKS_ADDRESSES:-kept}" = free ] || { echo "books.sh: an address that goes breaks links -- give the chapter its xml:id back, or set BOOKS_ADDRESSES=free and leave a page there that forwards"; return 1; }
}

# what the pages written before were, and what is laid beside them: gone
# before a book is set, so that a page whose chapter went does not stay
clear_pages() {
  rm -f "$1"/*.htm "$1"/index*.html "$1"/dazy.css "$1"/dazy-search.js "$1"/dazy-index*.js \
        "$1"/book.css "$1"/book.js "$1"/words.js "$1"/runnable.js "$1"/theme.js "$1"/searchindex*.js
}

lang() {
  out="$HERE/website/lang"
  mkdir -p "$out"
  before="$(pages_before "$out")"
  clear_pages "$out"
  pages "$out" scaly-spec.xml || return 1
  pages_kept "$out" "$before" || return 1
  cp book/book.css book/book.js book/words.js "$out/" || return 1
  python3 runnable.py "$out" "$SCALY" || return 1
  echo "books.sh: the language book -- $(ls "$out"/*.htm "$out"/index.html | wc -l | tr -d ' ') pages in website/lang"
  [ "${BOOKS_PDF:-yes}" = no ] && return 0
  pdf "$HERE" scaly-spec.xml "$out/scaly-spec.pdf"
}

ml() {
  out="$HERE/website/ml"
  mkdir -p "$out"
  before="$(pages_before "$out")"
  clear_pages "$out"
  rm -rf "$out/fig" "$out/fonts"
  pages "$out" scaly-ml.xml || return 1
  pages "$out" scaly-ml.de.xml .de || return 1
  pages_kept "$out" "$before" || return 1
  cp book/book.css book/book.js book/words.js "$out/" || return 1
  cp -R book/fonts "$out/" || return 1
  python3 figures.py "$out" "$SCALY" ml/fig/*.scaly || return 1
  cp ml/shot/*.png "$out/fig/" || return 1
  python3 runnable.py "$out" "$SCALY" || return 1
  echo "books.sh: the ML book -- $(ls "$out"/*.htm "$out"/index*.html | wc -l | tr -d ' ') pages in website/ml, English and German"
  [ "${BOOKS_PDF:-yes}" = no ] && return 0
  # the pictures are those of the pages: the book is set where fig/ lies
  pdf "$out" scaly-ml.xml "$out/scaly-ml.pdf" || return 1
  pdf "$out" scaly-ml.de.xml "$out/scaly-ml.de.pdf"
}

case "$WHAT" in
  lang) own && lang || exit 1 ;;
  ml) own && ml || exit 1 ;;
  scaly) own && lang && ml || exit 1 ;;
  dazy) others && book dazy "$DAZY_REPO" || exit 1 ;;
  dazzle) others && book dazzle "$DAZZLE_REPO" || exit 1 ;;
  both) others && book dazy "$DAZY_REPO" && book dazzle "$DAZZLE_REPO" || exit 1 ;;
  all) own && lang && ml && others && book dazy "$DAZY_REPO" && book dazzle "$DAZZLE_REPO" || exit 1 ;;
esac
