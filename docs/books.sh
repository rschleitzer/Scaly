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
#   dazy    The dazy Book, a set of three handbooks -- Installation, the
#           User's Guide, the Developer's Guide --, from the dazy checkout
#           into website/dazy/book/: the pages of all three in that one
#           directory, with dazy-install.pdf, dazy-user.pdf and
#           dazy-developer.pdf beside them; and the cards of the three on
#           website/dazy/index.html
#   dazzle  The dazzle Book, from the dazzle checkout, into
#           website/dazzle/book/, with dazzle-book.pdf
#
#   docs/books.sh              all of them
#   docs/books.sh lang         one of them (lang, ml, dazy, dazzle)
#   docs/books.sh scaly        the two of this repository, lang and ml
#   docs/books.sh others       those of the other repositories (OTHERS
#                              below; "both" is the old word for it)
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
# The books of another repository are set from what is COMMITTED in its
# checkout, not from what lies in it: the HEAD is exported, and the books
# are set from the export, so a chapter somebody is writing on does not go
# up half written. BOOKS_TREE=working sets the checkouts as they stand.
#
# HANDBOOKS. A project whose repository has book/tools/set.sh sets its
# books itself, and this script only says where to and with which look.
# What it relies on, which is what dazy's script does:
#
#   book/<name>-book.xml         the set; book/<name>-book.<language>.xml
#                                the same set in another language
#   set.sh html <dir> [language] [-V <definition>]...
#                                the pages of all its books flat in <dir>
#                                (another language in <dir>/<language>/):
#                                index.html the set's first page,
#                                book-<x>.html the first page of the book
#                                with the xml:id book-<x>, and with
#                                SET_PDFS=. links to the PDFs beside them
#   set.sh pdf <dir> [language]  <dir>/<name>-<x>.pdf for each book
#   DAZZLE                       the engine it sets with
#
# The pages and the PDFs of every language the repository has a set in are
# written to a directory of their own first and laid into
# website/<name>/book/ when all of them are there: a run that fails leaves
# the site as it was. Every page that lay there before must be written
# again (an address the site has had: BOOKS_ADDRESSES=free lets one go).
# Then docs/handbooks.py writes the cards of the books into
# website/<name>/index.html, between two comments that mark the place:
# titles and what a book is for from the set's document, the number of
# pages, the sizes and the languages from what was just built. With
# BOOKS_PDF=no the PDFs that lie there stay, and the cards with them.
# A project is added by its name in OTHERS, a directory website/<name>/
# with the two comments in its index.html, and book-look.css and
# book-look.js beside it.
#
# A project without that script (dazzle, until it has its set) has one
# book, book/<name>-book.xml, set with html.dsl of the outfit in the dazy
# checkout and with the stylesheet its repository has for its PDF. The
# pages are written anew each time; what is in book/ before goes.
#
# What it needs:
#   DAZZLE       the engine (default ../scalyc/build/dazzle, which ./mkp
#                builds out of the dazzle checkout beside this one): one
#                with the output option -t sgml-html and the breaks of a
#                long name, a dazzle of 2026-12-25 or newer
#   SCALY        this tree's tool, for lang and ml (default
#                ../scalyc/build/scaly, which ./build.sh builds)
#   DAZY_REPO    the dazy checkout (default ../../dazy): its handbooks,
#                and for a project without a set the outfit for DocBook
#                in docbook/ with its html.dsl
#   DAZZLE_REPO  the dazzle checkout (default ../../dazzle), its book in
#                book/; and so <NAME>_REPO for every name in OTHERS
#
# Every page of these books names three files outside its book directory,
# which are the portal's and not the stylesheets': fonts/fonts.css at the
# top of the site (the two faces of scaly.io, served by the site itself),
# book-look.css beside the book directory (the colours and the faces of
# scaly.io over those of dazy.css) and book-look.js there (the way back
# from a book to its pages on the portal). The last two and site.css,
# site.js are the same files under dazy/ and dazzle/ (and under the
# directory of every project in OTHERS that has them); this script says so
# where they are not.
cd "$(dirname "$0")" || exit 1
export SP_ENCODING=utf-8

DAZZLE="${DAZZLE:-../scalyc/build/dazzle}"
[ -x "$DAZZLE" ] || { echo "books.sh: no engine at $DAZZLE -- run ./mkp with the dazzle checkout beside this one, or set DAZZLE"; exit 1; }
case "$DAZZLE" in /*) ;; *) DAZZLE="$PWD/$DAZZLE" ;; esac
# The projects whose books come from a repository of their own: each the
# name of its directory under website/ and of its checkout beside this one.
OTHERS="dazy dazzle"

WHAT="${1:-all}"
case " all scaly others both lang ml $OTHERS " in
  *" $WHAT "*) ;;
  *) echo "usage: docs/books.sh [all|scaly|others|lang|ml|$(echo $OTHERS | tr ' ' '|')]"; exit 2 ;;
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

# ------------------------------------------ the books of other repositories

# checkout <name>: REPO becomes the project's checkout -- <NAME>_REPO, else
# ../../<name> --, exported at its HEAD unless BOOKS_TREE=working
checkout() {
  var="$(echo "$1" | tr a-z A-Z)_REPO"
  from="$(cd "${!var:-../../$1}" 2> /dev/null && pwd)" || { echo "books.sh: no $1 checkout (set $var)"; return 1; }
  if [ "${BOOKS_TREE:-head}" = working ]; then
    REPO="$from"
    echo "books.sh: $1 as its checkout stands, not as it is committed"
    return 0
  fi
  if [ ! -d "$T/$1" ]; then
    mkdir -p "$T/$1"
    git -C "$from" archive HEAD | tar -x -C "$T/$1" || { echo "books.sh: the HEAD of $from is not exported"; return 1; }
    [ -d "$T/$1/book" ] || { echo "books.sh: the HEAD of $from is not exported, or has no book/"; return 1; }
    echo "books.sh: $1 at $(git -C "$from" rev-parse --short=7 HEAD)"
  fi
  REPO="$T/$1"
}

# the files of the portal that every project's directory has a copy of
twice() {
  for kept in $OTHERS; do
    for f in site.css site.js book-look.css book-look.js; do
      [ ! -f "website/$kept/$f" ] || cmp -s "website/dazy/$f" "website/$kept/$f" || { echo "books.sh: website/dazy/$f and website/$kept/$f differ -- they are one file, kept in each directory"; return 1; }
    done
  done
}

# pages_under <directory>: the pages that lie in it and under it
pages_under() { ( cd "$1" 2> /dev/null && find . -name '*.html' | sed 's|^\./||' | sort ); }

# handbooks <name> <repository>: the books of a project whose repository
# sets them itself (HANDBOOKS above), into website/<name>/book, and their
# cards onto website/<name>/index.html
handbooks() {
  name="$1"; repo="$2"
  site="$PWD/website/$name"; out="$site/book"
  [ -f "$repo/book/$name-book.xml" ] || { echo "books.sh: no $repo/book/$name-book.xml"; return 1; }
  for f in index.html book-look.css book-look.js; do
    [ -f "$site/$f" ] || { echo "books.sh: no website/$name/$f -- the pages of the $name books name it"; return 1; }
  done
  python3 handbooks.py place "$site" || return 1
  new="$T/$name-book"
  mkdir "$new" || return 1
  said=""
  for doc in "$repo/book/$name-book.xml" "$repo/book/$name-book".*.xml; do
    [ -f "$doc" ] || continue
    language="$(basename "$doc" .xml)"; language="${language#"$name-book"}"; language="${language#.}"
    # the way from a page to the directory of the project: a language
    # other than the first lies one directory further down
    up="../"; dir="$new"
    if [ -n "$language" ]; then up="../../"; dir="$new/$language"; fi
    # two parameters are given for this run: the portal's style sheets and
    # script, named by every page behind the stylesheets' own
    DAZZLE="$DAZZLE" SET_PDFS=. sh "$repo/book/tools/set.sh" html "$new" $language \
        -V "(define %html-css-more% '(\"$up../fonts/fonts.css\" \"${up}book-look.css\"))" \
        -V "(define %html-script-more% '(\"${up}book-look.js\"))" \
      || { echo "books.sh: the $name books${language:+ in $language} are not set as HTML"; return 1; }
    for f in index.html dazy.css dazy-search.js dazy-index.js; do
      [ -s "$dir/$f" ] || { echo "books.sh: no $f among the pages of the $name books${language:+ in $language}"; return 1; }
    done
    for f in "$up../fonts/fonts.css" "${up}book-look.css" "${up}book-look.js"; do
      grep -q "\"$f\"" "$dir/index.html" || { echo "books.sh: the pages of the $name books${language:+ in $language} do not name $f -- does the books' own stylesheet define %html-css-more% or %html-script-more% again?"; return 1; }
    done
    if [ "${BOOKS_PDF:-yes}" = no ]; then
      # the PDFs the site has stay: the pages lead to them
      for pdf in "$out${language:+/$language}"/*.pdf; do
        [ ! -f "$pdf" ] || cp -p "$pdf" "$dir/" || return 1
      done
    else
      DAZZLE="$DAZZLE" sh "$repo/book/tools/set.sh" pdf "$new" $language \
        || { echo "books.sh: the $name books${language:+ in $language} are not set as PDF"; return 1; }
    fi
    said="$said ${language:-en}"
    [ -z "$language" ] || sets=("${sets[@]}" "$language" "$doc")
  done
  # every page the directory had is an address the site has
  gone=0
  for page in $(pages_under "$out"); do
    [ -s "$new/$page" ] || { echo "books.sh: $name/book/$page was a page of the site and is not written any more"; gone=1; }
  done
  [ $gone = 0 ] || [ "${BOOKS_ADDRESSES:-kept}" = free ] || { echo "books.sh: an address that goes breaks links -- give the chapter its xml:id back, or set BOOKS_ADDRESSES=free and leave a page there that forwards"; return 1; }
  rm -rf "$out"
  mkdir -p "$out" && cp -R "$new/." "$out/" || return 1
  echo "books.sh: the $name books -- $(pages_under "$out" | wc -l | tr -d ' ') pages in website/$name/book ($(du -sh "$out" | cut -f1 | tr -d ' ') with $(find "$out" -name '*.pdf' | wc -l | tr -d ' ') PDFs), in$said"
  if [ "${BOOKS_PDF:-yes}" = no ]; then
    echo "books.sh: BOOKS_PDF=no -- the PDFs and the cards of website/$name/index.html are left as they were"
    return 0
  fi
  python3 handbooks.py block "$name" "$site" "$repo/book/$name-book.xml" "${sets[@]}"
}

# with_outfit: OUTFIT is the outfit for DocBook in the dazy checkout, with
# its stylesheets for HTML -- for a book whose repository does not set it
with_outfit() {
  checkout dazy || return 1
  OUTFIT="$REPO/docbook"
  [ -f "$OUTFIT/dsssl/html.dsl" ] || { echo "books.sh: $OUTFIT/dsssl/html.dsl is not there -- this dazy has no stylesheets for HTML yet"; return 1; }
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
  [ -f "$repo/book/docbook/xml.dcl" ] || { echo "books.sh: $repo/book/docbook is not there -- the book's copy of the outfit (python3 docbook/outfit.py <book>/docbook, in the dazy checkout, lays one)"; return 1; }
  ( cd "$repo/book" && "$DAZZLE" -t pdf -o "$out/$name-book.pdf" -d "style/$name-book.dsl" docbook/xml.dcl "$name-book.xml" ) \
    || { echo "books.sh: the engine did not set $name-book.xml as PDF"; return 1; }
  head -c 5 "$out/$name-book.pdf" | grep -q '%PDF-' || { echo "books.sh: $name-book.pdf is no PDF"; return 1; }
  echo "books.sh: $name-book.pdf ($(du -h "$out/$name-book.pdf" | cut -f1 | tr -d ' '))"
}

# other <name>: the books of another repository, by what it has
other() {
  twice && checkout "$1" || return 1
  if [ -f "$REPO/book/tools/set.sh" ]; then
    sets=()
    handbooks "$1" "$REPO"
  else
    # (a page that has the cards of handbooks is not given one book again)
    if grep -q 'class="handbooks"' "website/$1/index.html" 2> /dev/null; then
      echo "books.sh: website/$1/index.html has the cards of handbooks, and this $1 has no book/tools/set.sh -- what is committed there is older than its handbooks (BOOKS_TREE=working sets a checkout as it stands)"
      return 1
    fi
    repo="$REPO"
    with_outfit || return 1
    # a book names a copy of the outfit beside itself (its document type
    # is read from there); where its repository keeps none, the outfit's
    # script lays it, into the export
    if [ ! -d "$repo/book/docbook" ] && [ "${BOOKS_TREE:-head}" != working ]; then
      python3 "$OUTFIT/outfit.py" "$repo/book/docbook" > /dev/null || { echo "books.sh: the outfit is not laid beside the $1 book (python3 docbook/outfit.py)"; return 1; }
    fi
    book "$1" "$repo"
  fi
}
others() {
  for one in $OTHERS; do
    other "$one" || return 1
  done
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
  others|both) others || exit 1 ;;
  all) own && lang && ml && others || exit 1 ;;
  *) other "$WHAT" || exit 1 ;;
esac
