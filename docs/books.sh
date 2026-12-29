#!/bin/bash
# The books of the site, each set by the Scaly DSSSL engine with the dazy
# stylesheets for DocBook as pages of HTML -- a page for each part, chapter
# and appendix, index.html with the contents, the index of the book as a
# page, and beside them the style sheet, the script of the search and the
# file it searches (dazy.css, dazy-search.js, dazy-index.js), which the
# stylesheets write -- and as PDF beside its pages:
#
#   lang    The Scaly Book, a set of three handbooks -- Installation, the
#           User's Guide (the book the site has had as The Scaly
#           Programming Language), the Developer's Guide --
#           (scaly-book.xml) into website/lang/: the pages of all three
#           in that one directory, with scaly-install.pdf,
#           scaly-user.pdf and scaly-developer.pdf beside them (and
#           scaly-spec.pdf, the name the User's Guide has had); the same set
#           in German (scaly-book.de.xml) into website/lang/de/ under the
#           same names; and the cards of the three on
#           website/scaly/index.html
#   ml      Machine Learning with Scaly in English and in German
#           (scaly-ml.xml, scaly-ml.de.xml), both into website/ml/ -- the
#           German pages beside the English ones as field.de.htm,
#           index.de.html, dazy-index.de.js --, with scaly-ml.pdf and
#           scaly-ml.de.pdf, the pictures in fig/ and the formulas' font in
#           fonts/
#   dazy    The dazy Book, a set of three handbooks, from the dazy
#           checkout into website/dazy/book/: the pages of all three in
#           that one directory, with dazy-install.pdf, dazy-user.pdf and
#           dazy-developer.pdf beside them; and the cards of the three on
#           website/dazy/index.html
#   pdf     The pdf Book, a set of three handbooks, from the pdf
#           checkout into website/pdf/book/, with pdf-install.pdf,
#           pdf-user.pdf and pdf-developer.pdf beside the pages; and the
#           cards of the three on website/pdf/index.html
#   dazzle  The dazzle Book, from the dazzle checkout, into
#           website/dazzle/book/ -- and so every project of PROJECTS
#           below
#
#   docs/books.sh              all of them
#   docs/books.sh lang         one of them (lang, ml, or the name of a
#                              project: dazy, pdf, dazzle, ...)
#   docs/books.sh scaly        the two of this repository, lang and ml
#   docs/books.sh others       those of the other repositories ("both" is
#                              the old word for it)
#   BOOKS_PDF=no docs/books.sh the pages alone
#
# The books of this repository are set with the outfit for DocBook as it
# lies in docbook/ -- a copy, which `python3 <dazy>/docbook/outfit.py
# docs/docbook` lays and renews; docbook/dazy.outfit says its version -- and
# with a stylesheet of their own over it: dsssl/scaly-html.dsl for the pages
# (the names of the files, which are the addresses the site has had; the
# portal's look, book/book.css; the script of the listings, book/book.js)
# and dsssl/scaly-print.dsl for the PDFs, whose text is set in the Latin
# Modern of book/fonts. They are set as they lie in the working tree. Then
# docs/runnable.py runs every listing with this tree's tool and writes
# runnable.js -- the ones that run get a Run button --, and for ml
# docs/figures.py runs the pictures' programs (ml/fig/) into fig/, beside
# the pictures of pages (ml/shot/).
#
# The books of another repository are set from what is COMMITTED in its
# checkout, not from what lies in it: the HEAD is exported, and the books
# are set from the export, so a chapter somebody is writing on does not go
# up half written. BOOKS_TREE=working sets the checkouts as they stand.
#
# HANDBOOKS. A project that has a set of handbooks sets its books itself,
# with a script of its repository, and this script only says where to and
# with which look. A project is a line of PROJECTS below. What is relied
# on, which is what dazy's script does:
#
#   <set directory>/<name>-book.xml
#                                the set; <name>-book.<language>.xml
#                                the same set in another language
#   <set directory>/tools/set.sh html <dir> [language] [-V <definition>]...
#                                the pages of all its books flat in <dir>
#                                (another language in <dir>/<language>/):
#                                index.html the set's first page,
#                                book-<x>.html (or .htm) the first page
#                                of the book with the xml:id book-<x>, and
#                                with SET_PDFS=. links to the PDFs beside
#                                them
#   <set directory>/tools/set.sh pdf <dir> [language]
#                                <dir>/<name>-<x>.pdf for each book
#   DAZZLE                       the engine it sets with
#   OUTFIT                       docbook/outfit.py of the dazy checkout:
#                                the script that lays the outfit for
#                                DocBook, with the outfit beside it. A
#                                project need keep no copy of the outfit
#                                in its repository, so its script is told
#                                where the outfit is -- every project but
#                                dazy, whose own it is, and this
#                                repository, whose copy is docs/docbook
#
# The pages and the PDFs of every language the repository has a set in are
# written to a directory of their own first and laid into the project's
# directory of pages when all of them are there: a run that fails leaves
# the site as it was. Every page that lay there before must be written
# again (an address the site has had: BOOKS_ADDRESSES=free lets one go).
# Then docs/handbooks.py writes the cards of the books into
# website/<name>/index.html, between two comments that mark the place:
# titles and what a book is for from the set's document, the number of
# pages, the sizes and the languages from what was just built. With
# BOOKS_PDF=no the PDFs that lie there stay, and the cards with them.
#
# A NEW PROJECT gets its handbooks onto the site so:
#   1. a line in PROJECTS below: its name, its checkout, the directory of
#      its set there, the directory of its pages under website/, the look
#   2. website/<name>/index.html, its page, with the two comments where
#      the cards are to stand (docs/handbooks.py says them). The page
#      names the portal's style sheet and script where they lie,
#      ../dazy/site.css and ../dazy/site.js (LOOK below), which have the
#      rules for the cards: nothing is copied into website/<name>/
#   3. docs/books.sh <name>
# and that is all: the pages of its books are told the portal's
# book-look.css and book-look.js where they lie, the PDFs of
# website/<name>/book/ are kept out of the repository by one line of
# .gitignore for all projects, and docs/deploy.sh asks the pages which
# PDFs must be there. The card of the project on the start page,
# website/index.html, is written by hand.
#
# A project of PROJECTS whose repository has no tools/set.sh yet has one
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
#   <NAME>_REPO  the checkout of a project (DAZY_REPO, DAZZLE_REPO, ...),
#                where it is not the one PROJECTS names; DAZY_REPO is
#                also where a project without a set finds the outfit for
#                DocBook with its html.dsl
#
# Every page of the books of another repository names three files outside
# its book directory, which are the portal's and not the stylesheets':
# fonts/fonts.css at the top of the site (the two faces of scaly.io,
# served by the site itself), book-look.css (the colours and the faces of
# scaly.io over those of dazy.css) and book-look.js (the way back from a
# book to its pages on the portal). The last two, and site.css and site.js
# of a project's page, are the portal's, one file each, in website/dazy/
# (LOOK below). A project's directory may hold copies of them from before
# -- dazy's own, dazzle's --, and then its pages name those; this script
# says so where a copy is not the same file.
cd "$(dirname "$0")" || exit 1
export SP_ENCODING=utf-8

DAZZLE="${DAZZLE:-../scalyc/build/dazzle}"
[ -x "$DAZZLE" ] || { echo "books.sh: no engine at $DAZZLE -- run ./mkp with the dazzle checkout beside this one, or set DAZZLE"; exit 1; }
case "$DAZZLE" in /*) ;; *) DAZZLE="$PWD/$DAZZLE" ;; esac
# The projects that have handbooks, a line each:
#   name      website/<name>/index.html is its page, where the cards stand
#   checkout  from docs/ (<NAME>_REPO says another); ".." is this repository
#   set       the directory of its set in the checkout: <set>/<name>-book.xml,
#             <set>/tools/set.sh
#   pages     the directory under website/ its pages and PDFs are laid in
#   look      portal: the pages name the portal's fonts.css, book-look.css
#             and book-look.js; own: the set's stylesheet has its look
PROJECTS="
scaly   ..            docs  lang         own
dazy    ../../dazy    book  dazy/book    portal
pdf     ../../pdf     book  pdf/book     portal
dazzle  ../../dazzle  book  dazzle/book  portal
tscaly  ../../tscaly  book  tscaly/book  portal
fire    ../../fire    book  fire/book    portal
dazzle-net  ../../dazzle-net  book  dazzle-net/book  portal
"
# The directory under website/ that holds the portal's files for a
# project's page and for the pages of its books: site.css, site.js,
# book-look.css, book-look.js
LOOK=dazy
# of_project <name> <column>: what the table says of a project
of_project() { echo "$PROJECTS" | awk -v name="$1" -v column="$2" '$1 == name { print $column }'; }
# The projects whose books come from a repository of their own
OTHERS="$(echo "$PROJECTS" | awk '$2 != ".." && NF { print $1 }' | tr '\n' ' ')"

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
# what PROJECTS says --, exported at its HEAD unless BOOKS_TREE=working
checkout() {
  var="$(echo "$1" | tr a-z A-Z)_REPO"
  default="$(of_project "$1" 2)"
  from="$(cd "${!var:-${default:-../../$1}}" 2> /dev/null && pwd)" || { echo "books.sh: no $1 checkout (set $var)"; return 1; }
  if [ "${BOOKS_TREE:-head}" = working ]; then
    REPO="$from"
    echo "books.sh: $1 as its checkout stands, not as it is committed"
    return 0
  fi
  if [ ! -d "$T/$1" ]; then
    mkdir -p "$T/$1"
    git -C "$from" archive HEAD | tar -x -C "$T/$1" || { echo "books.sh: the HEAD of $from is not exported"; return 1; }
    setdir="$(of_project "$1" 3)"
    [ -d "$T/$1/${setdir:-book}" ] || { echo "books.sh: the HEAD of $from is not exported, or has no ${setdir:-book}/"; return 1; }
    echo "books.sh: $1 at $(git -C "$from" rev-parse --short=7 HEAD)"
  fi
  REPO="$T/$1"
}

# the files of the portal a project's directory has a copy of are the
# portal's
twice() {
  for kept in $OTHERS; do
    for f in site.css site.js book-look.css book-look.js; do
      [ ! -f "website/$kept/$f" ] || cmp -s "website/$LOOK/$f" "website/$kept/$f" || { echo "books.sh: website/$LOOK/$f and website/$kept/$f differ -- they are one file, and website/$kept/ has a copy of it"; return 1; }
    done
  done
}

# look_from <name>: the way from website/<name>/ to the portal's
# book-look.css and book-look.js -- nothing where the project's directory
# has copies of its own, else to those of LOOK
look_from() {
  if [ -f "website/$1/book-look.css" ] || [ -f "website/$1/book-look.js" ]; then echo ""; else echo "../$LOOK/"; fi
}

# pages_under <directory>: the pages that lie in it and under it
pages_under() { ( cd "$1" 2> /dev/null && find . \( -name '*.html' -o -name '*.htm' \) | sed 's|^\./||' | sort ); }

# handbooks <name> <repository>: the books of a project whose repository
# sets them itself (HANDBOOKS above), into its directory of pages, and
# their cards onto website/<name>/index.html
handbooks() {
  name="$1"; repo="$2"
  book="$repo/$(of_project "$name" 3)"
  look="$(of_project "$name" 5)"
  site="$PWD/website/$name"; out="$PWD/website/$(of_project "$name" 4)"
  [ -f "$book/$name-book.xml" ] || { echo "books.sh: no $book/$name-book.xml"; return 1; }
  [ -f "$site/index.html" ] || { echo "books.sh: no website/$name/index.html -- the cards of the $name books stand there"; return 1; }
  lookat=""
  if [ "$look" = portal ]; then
    lookat="$(look_from "$name")"
    for f in book-look.css book-look.js; do
      [ -f "$site/$lookat$f" ] || { echo "books.sh: no website/$name/$lookat$f -- the pages of the $name books name it"; return 1; }
    done
  fi
  python3 handbooks.py place "$site" || return 1
  # the outfit for DocBook the set is set with: dazy's is its own, this
  # repository's the copy in docs/docbook; every other project's script
  # is told the outfit of the dazy checkout (OUTFIT, in HANDBOOKS above)
  outfit=""
  if [ "$name" != dazy ] && [ "$(of_project "$name" 2)" != ".." ]; then
    checkout dazy || return 1
    outfit="$REPO/docbook/outfit.py"
    [ -f "$outfit" ] || { echo "books.sh: no docbook/outfit.py in the dazy checkout -- the $name books are set with its outfit for DocBook"; return 1; }
  fi
  new="$T/$name-book"
  mkdir "$new" || return 1
  said=""
  for doc in "$book/$name-book.xml" "$book/$name-book".*.xml; do
    [ -f "$doc" ] || continue
    language="$(basename "$doc" .xml)"; language="${language#"$name-book"}"; language="${language#.}"
    # the way from a page to the directory of the project: a language
    # other than the first lies one directory further down
    up="../"; dir="$new"
    if [ -n "$language" ]; then up="../../"; dir="$new/$language"; fi
    if [ "$look" = portal ]; then
      # two parameters are given for this run: the portal's style sheets
      # and script, named by every page behind the stylesheets' own
      OUTFIT="$outfit" DAZZLE="$DAZZLE" SET_PDFS=. sh "$book/tools/set.sh" html "$new" $language \
          -V "(define %html-css-more% '(\"$up../fonts/fonts.css\" \"${up}${lookat}book-look.css\"))" \
          -V "(define %html-script-more% '(\"${up}${lookat}book-look.js\"))" \
        || { echo "books.sh: the $name books${language:+ in $language} are not set as HTML"; return 1; }
      for f in "$up../fonts/fonts.css" "${up}${lookat}book-look.css" "${up}${lookat}book-look.js"; do
        grep -q "\"$f\"" "$dir/index.html" || { echo "books.sh: the pages of the $name books${language:+ in $language} do not name $f -- does $(of_project "$name" 3)/tools/set.sh of $name hand its -V definitions on to the engine?"; return 1; }
      done
    else
      OUTFIT="$outfit" DAZZLE="$DAZZLE" SET_PDFS=. sh "$book/tools/set.sh" html "$new" $language \
        || { echo "books.sh: the $name books${language:+ in $language} are not set as HTML"; return 1; }
    fi
    for f in index.html dazy.css dazy-search.js dazy-index.js; do
      [ -s "$dir/$f" ] || { echo "books.sh: no $f among the pages of the $name books${language:+ in $language}"; return 1; }
    done
    if [ "${BOOKS_PDF:-yes}" = no ]; then
      # the PDFs the site has stay: the pages lead to them
      for pdf in "$out${language:+/$language}"/*.pdf; do
        [ ! -f "$pdf" ] || cp -p "$pdf" "$dir/" || return 1
      done
    else
      OUTFIT="$outfit" DAZZLE="$DAZZLE" sh "$book/tools/set.sh" pdf "$new" $language \
        || { echo "books.sh: the $name books${language:+ in $language} are not set as PDF"; return 1; }
      # what a project lays beside its PDFs: a function laid_<name>
      if [ "$(type -t "laid_$name")" = function ]; then "laid_$name" "$dir" "$language" || return 1; fi
    fi
    said="$said ${language:-en}"
    [ -z "$language" ] || sets=("${sets[@]}" "$language" "$doc")
  done
  # every page the directory had is an address the site has
  gone=0
  for page in $(pages_under "$out"); do
    [ -s "$new/$page" ] || { echo "books.sh: $(of_project "$name" 4)/$page was a page of the site and is not written any more"; gone=1; }
  done
  [ $gone = 0 ] || [ "${BOOKS_ADDRESSES:-kept}" = free ] || { echo "books.sh: an address that goes breaks links -- give the chapter its xml:id back, or set BOOKS_ADDRESSES=free and leave a page there that forwards"; return 1; }
  rm -rf "$out"
  mkdir -p "$out" && cp -R "$new/." "$out/" || return 1
  echo "books.sh: the $name books -- $(pages_under "$out" | wc -l | tr -d ' ') pages in website/$(of_project "$name" 4) ($(du -sh "$out" | cut -f1 | tr -d ' ') with $(find "$out" -name '*.pdf' | wc -l | tr -d ' ') PDFs), in$said"
  if [ "${BOOKS_PDF:-yes}" = no ]; then
    echo "books.sh: BOOKS_PDF=no -- the PDFs and the cards of website/$name/index.html are left as they were"
    return 0
  fi
  python3 handbooks.py block "$name" "$site" "$out" "$book/$name-book.xml" "${sets[@]}"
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
  lookat="$(look_from "$name")"
  ( cd "$out" && "$DAZZLE" -t sgml-html \
      -V "(define %html-css-more% '(\"../../fonts/fonts.css\" \"../${lookat}book-look.css\"))" \
      -V "(define %html-script-more% '(\"../${lookat}book-look.js\"))" \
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
  if [ -f "$REPO/$(of_project "$1" 3)/tools/set.sh" ]; then
    sets=()
    handbooks "$1" "$REPO"
  else
    # (a page that has the cards of handbooks is not given one book again)
    if grep -q 'class="handbooks"' "website/$1/index.html" 2> /dev/null; then
      echo "books.sh: website/$1/index.html has the cards of handbooks, and this $1 has no $(of_project "$1" 3)/tools/set.sh -- what is committed there is older than its handbooks (BOOKS_TREE=working sets a checkout as it stands)"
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

# ---------------------------------------------------- the books of this one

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
  # (the set's own script runs the listings with it)
  export SCALY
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

# The Scaly Book: the set of this repository, set by docs/tools/set.sh as
# the working tree has it, its pages with the Run buttons (SCALY).
lang() {
  sets=()
  handbooks scaly "$HERE/.."
}

# The User's Guide is the book the site has had as scaly-spec.pdf: the
# address stays, the same file under its old name.
laid_scaly() {
  [ -n "$2" ] || cp "$1/scaly-user.pdf" "$1/scaly-spec.pdf"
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
