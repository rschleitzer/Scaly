#!/bin/sh
# docs/tools/set.sh -- The Scaly Book set by the engine: its three books as
# pages of HTML, or as a PDF each.
#
#   docs/tools/set.sh html <out-dir> [language] [-V <definition>]...
#   docs/tools/set.sh pdf  <out-dir> [language] [-V <definition>]...
#
#   html   the pages of the set, all in <out-dir>: index.html (the set,
#          with its three books and their contents), a page for each
#          book, part, chapter, appendix and index, each named after the
#          xml:id of its element with .htm behind it (tutorial.htm,
#          book-user.htm: the addresses the site has had for the
#          language book stay), and beside them dazy.css, dazy-search.js
#          and dazy-index.js, which the stylesheets write -- the search
#          of every page is over all three books -- and the look and the
#          scripts of Scaly's books, book.css, book.js, words.js and
#          runnable.js. The directory is made; what lies in it is written
#          over, and nothing is taken away.
#          Where docs/ has the set in another language too, every page has
#          a switch to the same page there -- at its head, by the name of
#          the language --, and none where the other set has not the page
#          (SET_ALTERNATES).
#   pdf    <out-dir>/scaly-install.pdf, scaly-user.pdf,
#          scaly-developer.pdf: a file for each book of the set, named
#          after the book's xml:id without its "book-" (what stands
#          before that is SET_PDF_PREFIX, what stands behind it
#          SET_PDF_SUFFIX). A reference into another book says the book
#          and is no link there.
#
#   language   en, or nothing: docs/scaly-book.xml, into <out-dir>.
#              Another (de): docs/scaly-book.<language>.xml, into
#              <out-dir>/<language>/, under the same names: its pages lead
#              to the top of the site by one directory more than the English
#              ones (%site% of dsssl/scaly-html.dsl). Asked for a language
#              docs/ has no set in, the script says so and fails.
#   -V <definition>
#              handed to the engine as it is, before the stylesheet: a
#              parameter of the stylesheets defined for this run.
#
#   DAZZLE     the engine, a program (default: `dazzle` on the PATH). For
#              html one with the output option -t sgml-html.
#   SCALY      for html: the tool, `scaly`. With it every listing of the
#              pages is run (docs/runnable.py) and the ones that run get
#              a Run button; without it none has one, and a line says so.
#   SET_PDFS   for html: where the PDFs lie, as a page says it -- `.`
#              beside the pages, `..`, or an address: a DIRECTORY, never a
#              file. Then the first page and the page of each book lead
#              to them. Without it no page names a PDF.
#   SET_PDF_PREFIX
#              what the name of each PDF begins with, before the name of
#              its book (default: `scaly-`, so scaly-user.pdf) -- for pdf
#              the files written, for html the files the pages lead to.
#              Letters, digits and . _ ~ @ % + - alone.
#   SET_PDF_SUFFIX
#              what stands between the name of the book and `.pdf` in the
#              name of each PDF (default: nothing), the same way: `.de`
#              where the books of two languages hang side by side,
#              scaly-user.pdf and scaly-user.de.pdf. The same characters.
#   SET_ALTERNATES
#              for html: the other languages the pages get a switch to.
#              Without it: every language docs/ has the set in
#              (scaly-book.xml is English, scaly-book.<language>.xml
#              another). `no`: none, and the pages say nothing of another
#              language. Or languages, with blanks between them (`de`). The
#              pages of the languages lie as this script lays them, English
#              in a directory and each other in one of its name under it.
#              Which pages the other set has is asked of the engine, which
#              reads that set once for it and writes nothing but their
#              names (%html-pages-list% of the stylesheets).
#   SET_FONTS  for pdf: a pattern (grep -E) one of the fonts each PDF is
#              set in must match (default: LMRoman, the Latin Modern of
#              docs/book/fonts, which the books are set in on every
#              machine; SET_FONTS= asks for none).
#
# Nothing is written into the tree: the document, the chapters, the
# stylesheets (docs/dsssl) and the copy of the outfit for DocBook
# (docs/docbook) are copied to a scratch directory and the engine is
# started there.
#
# An error of the engine fails the script (status 1), and so does a page
# or a file that is not there afterwards; what the engine says otherwise
# is shown and fails nothing. Status 2: asked wrongly.
#
# Needs a shell and the engine; python3 where SCALY is given.
set -eu
say() { echo "set: $*"; }
fail() { echo "set: FAIL -- $*" >&2; exit 1; }
usage() { sed -n '5,6p' "$0" | sed 's/^# *//' >&2; exit 2; }

what="${1:-}"
out="${2:-}"
[ -n "$what" ] && [ -n "$out" ] || usage
case "$what" in html|pdf) ;; *) usage ;; esac
shift 2
language=en
if [ $# -gt 0 ] && [ "$1" != -V ]; then language="$1"; shift; fi
n=0
for a in "$@"; do
  n=$((n + 1))
  # (what follows is pairs: -V and a definition)
  if [ $((n % 2)) = 1 ] && [ "$a" != -V ]; then usage; fi
done
[ $(($# % 2)) = 0 ] || usage
case "$language" in *[!a-z]*|'') usage ;; esac

HERE="$(cd "$(dirname "$0")" && pwd)"
BOOK="$(cd "$HERE/.." && pwd)"

if [ "$language" = en ]; then document=scaly-book.xml; else document="scaly-book.$language.xml"; fi
[ -f "$BOOK/$document" ] || fail "there is no set in \"$language\": docs/$document is not there"

DAZZLE="${DAZZLE:-$(command -v dazzle 2> /dev/null || true)}"
[ -n "$DAZZLE" ] || fail "no engine: set DAZZLE to the program dazzle, or put it on the PATH"
case "$DAZZLE" in /*) ;; *) DAZZLE="$PWD/$DAZZLE" ;; esac
[ -x "$DAZZLE" ] || fail "no program at $DAZZLE"
[ -f "$BOOK/docbook/xml.dcl" ] && [ -f "$BOOK/docbook/dsssl/html.dsl" ] || fail "the outfit for DocBook is not in docs/docbook"

mkdir -p "$out" || fail "$out cannot be made"
out="$(cd "$out" && pwd)"
if [ "$language" != en ]; then out="$out/$language"; mkdir -p "$out"; fi

W="$(mktemp -d)"
trap 'rm -rf "$W"' EXIT
export SP_ENCODING=utf-8

# ---- the set, its chapters and stylesheets, beside the copy of the outfit
mkdir "$W/docs"
cp "$BOOK"/scaly-book*.xml "$W/docs/"
cp -R "$BOOK/scaly" "$BOOK/dsssl" "$BOOK/docbook" "$W/docs/"

# what the engine said of a run: an error fails, the rest is shown
heard() {
  if grep -q ':E: ' "$W/said"; then grep ':E: ' "$W/said" | head -12 >&2; fail "the engine says errors of $1"; fi
  if [ -s "$W/said" ]; then say "the engine said of $1 ($(wc -l < "$W/said" | tr -d ' ') lines):"; head -5 "$W/said" | sed 's/^/  /'; fi
}

# ---- the books of the set, by their IDs: book-install is "install"
books="$(sed -n 's/^ *<book [^>]*xml:id="book-\([a-z0-9-]*\)".*/\1/p' "$W/docs/$document" | tr '\n' ' ')"
[ -n "$books" ] || fail "docs/$document has no book with an ID that begins with book-"
# (what the name of a book's PDF begins with)
prefix="${SET_PDF_PREFIX:-scaly-}"
case "$prefix" in *[!A-Za-z0-9._~@%+-]*) fail "SET_PDF_PREFIX is what the NAME of a PDF begins with (letters, digits, . _ ~ @ % + -), no path: $prefix" ;; esac
suffix="${SET_PDF_SUFFIX:-}"
case "$suffix" in *[!A-Za-z0-9._~@%+-]*) fail "SET_PDF_SUFFIX is what stands before .pdf in the NAME of a PDF (letters, digits, . _ ~ @ % + -), no path: $suffix" ;; esac

if [ "$what" = pdf ]; then
  # the text and the formulas in the faces of docs/book/fonts, laid
  # before those of the system
  FONTS="$BOOK/book/fonts"
  for d in /System/Library/Fonts/Supplemental /System/Library/Fonts /Library/Fonts /usr/share/fonts /usr/local/share/fonts; do
    [ ! -d "$d" ] || FONTS="$FONTS:$d"
  done
  wanted="${SET_FONTS-LMRoman}"
  for book in $books; do
    name="$prefix$book$suffix.pdf"
    file="$out/$name"
    rm -f "$file"
    ( cd "$W/docs" && DAZZLE_FONTS="$FONTS" "$DAZZLE" -t pdf -o "$file" -V "(define %set-book% \"book-$book\")" "$@" -d dsssl/scaly-print.dsl docbook/xml.dcl "$document" ) > "$W/said" 2>&1 \
      || { head -12 "$W/said" >&2; fail "$name is not set"; }
    heard "$name"
    [ "$(head -c 5 "$file" 2> /dev/null)" = "%PDF-" ] || fail "$name is no PDF"
    # the fonts it is set in, embedded (the name of each as the file says
    # it, without the six letters of a subset)
    fonts="$(LC_ALL=C grep -a -o '/BaseFont */[A-Za-z0-9+_-]*' "$file" | sed 's|^/BaseFont */||; s|^[A-Z]\{6\}+||' | sort -u | tr '\n' ' ')"
    # (its pages: the objects of that type -- the page tree's own is /Pages)
    pages="$(LC_ALL=C grep -a -o '/Type */Page[^s]' "$file" | wc -l | tr -d ' ')"
    # (a PDF that is refused does not stay where a good one is looked for)
    [ "$pages" -gt 2 ] || { rm -f "$file"; fail "$name has $pages pages: a title page and nothing behind it"; }
    if [ -n "$wanted" ]; then
      echo "$fonts" | tr ' ' '\n' | grep -E -q "$wanted" || { rm -f "$file"; fail "none of the fonts of $name is one of \"$wanted\" (it is set in ${fonts:-fonts the file does not name}): the faces of docs/book/fonts were not taken"; }
    fi
    say "$name: $pages pages, set in ${fonts:-fonts the file does not name in the clear}"
  done
  say "OK -> $out ($(for book in $books; do printf '%s%s%s.pdf ' "$prefix" "$book" "$suffix"; done | sed 's/ $//'))"
  exit 0
fi

# ---- html
# (the output option the stylesheets are written for: an engine without
# it takes the option for another and writes other pages without a word,
# so it is asked first)
printf '(declare-flow-object-class element "UNREGISTERED::James Clark//Flow Object Class::element")\n(root (make element gi: "p" (literal "\n" "x")))\n' > "$W/option.dsl"
printf '<!DOCTYPE d [<!ELEMENT d (#PCDATA)>]><d>x</d>\n' > "$W/option.sgml"
[ "$("$DAZZLE" -t sgml-html -d "$W/option.dsl" "$W/option.sgml" 2> /dev/null | tr -d '\r\n')" = "<p>x</p>" ] \
  || fail "the engine at $DAZZLE has no output option -t sgml-html: the pages are made by a dazzle of 2026-12-25 or newer"
pdfs=""
if [ -n "${SET_PDFS:-}" ]; then
  case "$SET_PDFS" in .) at="" ;; */) at="$SET_PDFS" ;; *) at="$SET_PDFS/" ;; esac
  pdfs="(define %book-pdfs% \"$at\") (define %book-pdf-prefix% \"$prefix\") (define %book-pdf-suffix% \"$suffix\")"
fi
# (the way from a page to the top of the site: the pages of another
# language lie one directory deeper)
site=""
[ "$language" = en ] || site="(define %site% \"../../\")"
# ---- the same set in other languages: the switch of every page leads to
# the same page there, where that set has the page
others=""
case "${SET_ALTERNATES-all}" in
  no|'') ;;
  all)
    [ "$language" = en ] || others="en"
    for f in "$W"/docs/scaly-book.*.xml; do
      [ -f "$f" ] || continue
      l="$(basename "$f" .xml)"; l="${l#scaly-book.}"
      case "$l" in *[!a-z]*|'') continue ;; esac
      [ "$l" = "$language" ] || others="$others $l"
    done ;;
  *)
    for l in $SET_ALTERNATES; do
      case "$l" in *[!a-z]*) fail "SET_ALTERNATES names languages (de), or says no: $SET_ALTERNATES" ;; esac
      [ "$l" = "$language" ] || others="$others $l"
    done ;;
esac
others="$(echo $others)"
alternates=""
mkdir "$W/lists"
for l in $others; do
  if [ "$l" = en ]; then theirs=scaly-book.xml; else theirs="scaly-book.$l.xml"; fi
  [ -f "$W/docs/$theirs" ] || fail "there is no set in \"$l\" to switch to: docs/$theirs is not there"
  # (the pages that set has, said by the engine with the stylesheet the
  # pages are made with: one rule for what is a page and how it is named)
  ( cd "$W/docs" && "$DAZZLE" -t sgml-html -V "(define %html-dir% \"../lists\") (define %html-pages-list% \"$l\")" "$@" -d dsssl/scaly-html.dsl docbook/xml.dcl "$theirs" ) > "$W/said" 2>&1 \
    || { head -12 "$W/said" >&2; fail "the pages of the set in \"$l\" are not known (SET_ALTERNATES=no sets without a switch)"; }
  heard "the pages of the set in \"$l\""
  [ -s "$W/lists/$l" ] || fail "the engine named no page of the set in \"$l\""
  if grep -q '[^A-Za-z0-9._/-]' "$W/lists/$l"; then fail "a page of the set in \"$l\" has a name a switch cannot say: $(grep '[^A-Za-z0-9._/-]' "$W/lists/$l" | head -1)"; fi
  # (the way from these pages to those)
  if [ "$language" = en ]; then way="$l/"; elif [ "$l" = en ]; then way="../"; else way="../$l/"; fi
  alternates="$alternates (list \"$l\" \"$way\" '($(sed 's/.*/"&"/' "$W/lists/$l" | tr '\n' ' ')))"
done
[ -z "$alternates" ] || alternates="(define %html-alternates% (list$alternates))"
# (into a directory beside the document, named from there: a path in a
# definition is a string to the shell of a Windows system, which hands an
# absolute one on as it is, and the engine there knows no /tmp)
mkdir "$W/pages"
( cd "$W/docs" && "$DAZZLE" -t sgml-html -V "(define %html-dir% \"../pages\")" ${site:+-V "$site"} ${pdfs:+-V "$pdfs"} ${alternates:+-V "$alternates"} "$@" -d dsssl/scaly-html.dsl docbook/xml.dcl "$document" ) > "$W/said" 2>&1 \
  || { head -12 "$W/said" >&2; fail "the pages are not written"; }
heard "the pages"
cp -R "$W/pages/." "$out/" || fail "the pages are not laid into $out"
for f in index.html dazy.css dazy-search.js dazy-index.js; do
  [ -s "$out/$f" ] || fail "no $f among the pages"
done
for book in $books; do
  [ -s "$out/book-$book.htm" ] || fail "no book-$book.htm among the pages"
  grep -q "href=\"book-$book.htm\"" "$out/index.html" || fail "the first page does not lead to book-$book.htm"
done
# the look and the scripts of Scaly's books, which every page names
cp "$BOOK/book/book.css" "$BOOK/book/book.js" "$BOOK/book/words.js" "$out/" || fail "docs/book is not laid beside the pages"
if [ -n "${SCALY:-}" ]; then
  [ -x "$SCALY" ] || fail "no program at $SCALY"
  command -v python3 > /dev/null 2>&1 || fail "no python3, which runs the listings"
  python3 "$BOOK/runnable.py" "$out" "$SCALY" || fail "the listings are not run"
else
  printf '// runnable.js - no listing was run: the pages were set without the tool\nwindow.SCALY_RUNNABLE = [];\n' > "$out/runnable.js"
  say "no SCALY: no listing has a Run button"
fi
say "OK -> $out ($(ls "$out" | grep -c -E '\.html?$') pages of $(echo "$books" | wc -w | tr -d ' ') books${others:+, each with a switch to the same page in: $others})"
