#!/bin/bash
# tests/mlbook/run.sh [compiler] -- Machine Learning with Scaly (docs/scaly-ml.xml):
# every program of the book runs and prints what its screen says
# (tests/book/run.sh does that, with the pool and with one worker), and the
# German book (docs/scaly-ml.de.xml) is the English one translated: the same
# chapters and sections, by id and in order, and in each the same programs
# and screens, character for character, and the same formulas (parity.py);
# every formula reaches the page as MathML a browser sets (mathml.py) and
# both books' pages have the names the site has for them, every picture's
# program draws its picture (docs/figures.py), and both books set as PDF
# with their formula font (docs/books.sh's way: the dazy stylesheets for
# DocBook in docs/docbook under docs/dsssl/scaly-html.dsl and
# scaly-print.dsl), and every program beside the book (docs/ml/prog/)
# prints what it must.
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
BIN="${1:-$ROOT/scalyc/build/scalyc}"
cd "$ROOT" || exit 1
# on Windows: TMP stays this shell's own, not the system's scratch directory
. tests/platform.sh || exit 1
[ "$SCALY_COFF" = 1 ] && export PYTHONUTF8=1
# what Python prints, as the LF text it is compared with (print writes CR LF
# on Windows); its status stays the status
py_lf() { ( set -o pipefail; python3 "$@" | tr -d '\r' ); }
rc=0
python3 "$HERE/parity.py" docs/scaly-ml.xml docs/scaly-ml.de.xml || rc=1
# the pages as the stylesheets set them (docs/books.sh's way), where the
# engine is and has the output option they are written for: both
# languages into one directory, the German pages with .de in their names,
# without a word of the engine; every page the site has had is among them
# (a chapter is its id and .htm: an address that goes breaks a link), and
# the formulas are MathML a browser sets (mathml.py). An engine without
# -t sgml-html takes the option for -t sgml and writes other pages: the
# part is SKIPPED by name with it.
DAZZLE="${DAZZLE:-$ROOT/scalyc/build/dazzle}"
html_engine() {
  printf '(declare-flow-object-class element "UNREGISTERED::James Clark//Flow Object Class::element")\n(root (make element gi: "p" (literal "\n" "x")))\n' > "$1/option.dsl"
  printf '<!DOCTYPE d [<!ELEMENT d (#PCDATA)>]><d>x</d>\n' > "$1/option.sgml"
  [ "$("$DAZZLE" -t sgml-html -d "$1/option.dsl" "$1/option.sgml" 2>/dev/null | tr -d '\r\n')" = "<p>x</p>" ]
}
if [ ! -x "$DAZZLE" ]; then
  echo "pages: SKIPPED (no engine at $DAZZLE -- ./mkp builds it)"
else
  TMP="$(mktemp -d)"
  if ! html_engine "$TMP"; then
    echo "pages: SKIPPED (the engine at $DAZZLE has no -t sgml-html, a dazzle of 2026-12-25 -- ./mkp builds it from the dazzle checkout)"
  else
    mkdir "$TMP/ml"
    for book in scaly-ml.xml: scaly-ml.de.xml:.de; do
      suffix=${book#*:}; book=${book%%:*}
      if ! (cd "$TMP/ml" && SP_ENCODING=utf-8 "$DAZZLE" -t sgml-html ${suffix:+-V "(define %html-name-suffix% \"$suffix\")"} \
              -d "$ROOT/docs/dsssl/scaly-html.dsl" "$ROOT/docs/docbook/xml.dcl" "$ROOT/docs/$book" 2> "$TMP/$book.err") \
         || [ -s "$TMP/$book.err" ]; then
        echo "mlbook: the pages of $book do not set"; head -5 "$TMP/$book.err"; rc=1
      fi
    done
    gone=0
    for page in index.html index.de.html index-index.htm index-index.de.htm dazy-index.js dazy-index.de.js dazy.css dazy-search.js \
                $(git ls-files docs/website/ml 2> /dev/null | sed -n 's|^docs/website/ml/\([^/]*\.html*\)$|\1|p'); do
      [ -s "$TMP/ml/$page" ] || { echo "mlbook: $page is not among the pages -- the site has that address"; gone=1; rc=1; }
    done
    [ $gone = 0 ] && echo "pages: $(ls "$TMP/ml"/*.htm "$TMP/ml"/index*.html | wc -l | tr -d ' ') pages in both languages, every address of the site among them"
    python3 "$HERE/mathml.py" "$TMP/ml"/*.htm || rc=1
  fi
  rm -rf "$TMP"
fi
CHAPTERS=($(py_lf "$HERE/parity.py" --chapters docs/scaly-ml.xml))
# every picture's program (docs/ml/fig) runs and writes its picture
# (docs/figures.py)
FIG="$(mktemp -d)"
python3 docs/figures.py "$FIG" "$("$ROOT/tools/scaly-of.sh" "$BIN")" docs/ml/fig/*.scaly || rc=1
# the books as PDF (docs/books.sh's way, beside those pictures): the engine
# sets both without a word on stderr, with the formulas' font embedded
# and the text in the Latin Modern of docs/book/fonts
if [ -x "$DAZZLE" ]; then
  cp docs/ml/shot/*.png "$FIG/fig/"
  FONTS="$ROOT/docs/book/fonts"
  for d in /System/Library/Fonts/Supplemental /System/Library/Fonts /Library/Fonts /usr/share/fonts; do
    [ -d "$d" ] && FONTS="$FONTS:$d"
  done
  for book in scaly-ml scaly-ml.de; do
    if ! (cd "$FIG" && DAZZLE_FONTS="$FONTS" SP_ENCODING=utf-8 "$DAZZLE" -t pdf -o "$book.pdf" \
            -d "$ROOT/docs/dsssl/scaly-print.dsl" "$ROOT/docs/docbook/xml.dcl" "$ROOT/docs/$book.xml" 2> "$book.err") \
       || [ -s "$FIG/$book.err" ]; then
      echo "mlbook: the PDF $book does not set"; head -5 "$FIG/$book.err"; rc=1
    elif ! grep -aq "/FontFile3" "$FIG/$book.pdf"; then
      echo "mlbook: the PDF $book has no formula font"; rc=1
    elif ! grep -aq "LMRoman10" "$FIG/$book.pdf"; then
      echo "mlbook: the PDF $book is not set in the Latin Modern of docs/book/fonts"; rc=1
    fi
  done
  [ $rc -eq 0 ] && echo "pdf: both books set"
else
  echo "pdf: SKIPPED (no engine at $DAZZLE)"
fi
rm -rf "$FIG"
# every picture the books show has its program (docs/ml/fig) or is a picture
# of a page (docs/ml/shot)
for ref in $(grep -ho 'fileref="fig/[^"]*"' docs/ml/*.xml docs/ml/de/*.xml | sed 's/fileref="fig\/\(.*\)"/\1/' | sort -u); do
  [ -f "docs/ml/fig/${ref%.*}.scaly" ] || [ -f "docs/ml/shot/$ref" ] || { echo "mlbook: no source for fig/$ref"; rc=1; }
done
# the programs beside the book (docs/ml/prog/), each against what it says it
# matches: circle.scaly, the circle learned with matrices, prints what the
# field's own program prints for it (`field 0 500`), digit for digit
SCALY="$("$ROOT/tools/scaly-of.sh" "$BIN")"
"$SCALY" run docs/ml/prog/circle.scaly > "$FIG.circle" 2>&1
"$SCALY" run web/field/field.scaly 0 500 > "$FIG.field" 2>&1
if [ -s "$FIG.circle" ] && cmp -s "$FIG.circle" "$FIG.field"; then
  echo "prog: circle.scaly prints what field 0 500 prints"
else
  echo "mlbook: circle.scaly does not print what field 0 500 prints"; diff "$FIG.field" "$FIG.circle" | head -5; rc=1
fi
# the Python versions beside it (chapter 1 says so): circle.py prints what
# circle.scaly prints up to the 200th step, digit for digit (after that the
# system's tanh and Scaly's differ in a last place), and both Python versions
# get the same test points right
"$SCALY" run docs/ml/prog/circle.scaly > "$FIG.circle" 2>&1
if command -v python3 > /dev/null; then
  py_lf docs/ml/prog/circle.py > "$FIG.py" 2>&1
  if [ "$(head -3 "$FIG.py")" = "$(head -3 "$FIG.circle")" ] && [ "$(tail -1 "$FIG.py")" = "$(tail -1 "$FIG.circle")" ]; then
    echo "prog: circle.py prints what circle.scaly prints to step 200, and its last line"
  else
    echo "mlbook: circle.py does not print what circle.scaly prints"; diff "$FIG.circle" "$FIG.py" | head -5; rc=1
  fi
  if python3 -c "import numpy" 2> /dev/null; then
    py_lf docs/ml/prog/circle_numpy.py > "$FIG.py" 2>&1
    if [ "$(tail -1 "$FIG.py")" = "$(tail -1 "$FIG.circle")" ]; then
      echo "prog: circle_numpy.py gets the same test points right"
    else
      echo "mlbook: circle_numpy.py ends otherwise: $(tail -1 "$FIG.py")"; rc=1
    fi
  else
    echo "prog: circle_numpy.py SKIPPED (no numpy)"
  fi
  rm -f "$FIG.py"
else
  echo "prog: circle.py SKIPPED (no python3)"
fi
# the programs of chapter 4, each against its expected output and against
# the program whose numbers it must reproduce: tape.scaly, the circle
# learned with a tape, against circle.scaly, and relu.scaly, the same with
# ReLU in the hidden layers, against the field's own program with ReLU,
# whose way back is written by hand. The expected outputs are what chapter
# 4 tells (its table shows three lines of tape.expected, its last section
# what relu.expected says about steps 500, 2000, 2500 and 3000), so a line
# that moves owes a look at the chapter. Against the other program every
# loss agrees within a few last places (the sums are rounded in another
# order), and the last line is the same.
# The numbers of the book are those of a machine that multiplies and adds with
# one rounding (every arm64). A program for the generic x86_64 rounds twice and
# its last places are others, always the same ones: <program>.apart.expected.
FUSED="$("$SCALY" run tests/math/fused.scaly 3 2>&1 | tr -d '\r')"
case "$FUSED" in
  fused) EXPECTED=expected ;;
  apart) EXPECTED=apart.expected; echo "prog: this machine multiplies and adds with two roundings: tape and relu against their .apart.expected" ;;
  *) echo "mlbook: tests/math/fused.scaly does not say how this machine rounds: $FUSED"; EXPECTED=expected; rc=1 ;;
esac
"$SCALY" run web/field/field.scaly relu 0 3000 > "$FIG.relu.field" 2>&1
for pair in "tape:$FIG.circle" "relu:$FIG.relu.field"; do
  p=${pair%%:*}; other=${pair#*:}
  SCALY_POISON=1 "$SCALY" run docs/ml/prog/$p.scaly > "$FIG.$p" 2>&1
  if ! cmp -s "$FIG.$p" tests/mlbook/$p.$EXPECTED; then
    echo "mlbook: $p.scaly's numbers moved (tests/mlbook/$p.$EXPECTED):"; diff tests/mlbook/$p.$EXPECTED "$FIG.$p" | head -8; rc=1
  elif python3 - "$other" "$FIG.$p" <<'NEAR'
import re, sys
a, b = (open(f).read().split('\n') for f in sys.argv[1:3])
num = re.compile(r'[0-9.]+e?-?[0-9]*')
ok = len(a) == len(b) and a[-2] == b[-2] and a[-2].startswith('test right')
for x, y in zip(a[:-2], b[:-2]):
    nx, ny = x.split(), y.split()
    ok = ok and len(nx) == len(ny) and all(
        u == v or (num.fullmatch(u) and abs(float(u) - float(v)) <= 1e-14 * abs(float(u)))
        for u, v in zip(nx, ny))
sys.exit(0 if ok else 1)
NEAR
  then
    echo "prog: $p.scaly prints what it must, to the last places"
  else
    echo "mlbook: $p.scaly does not print what it must"; diff "$other" "$FIG.$p" | head -5; rc=1
  fi
  rm -f "$FIG.$p"
done
rm -f "$FIG.relu.field"
rm -f "$FIG.circle" "$FIG.field"
# digits.scaly (chapter 5) where MNIST lies unpacked ($MNIST, default
# ~/.scaly/data/mnist; SKIPPED by name without it -- the data is not ours to
# ship): built --release, it learns five epochs and prints what
# tests/mlbook/digits.expected holds -- the numbers chapter 5 tells, so a
# line that moves owes a look at the chapter --, and the three pictures it
# draws are the ones the book shows (docs/ml/shot/digits-*.png), byte for
# byte
MNIST="${MNIST:-$HOME/.scaly/data/mnist}"
if [ "$FUSED" = apart ]; then
  echo "prog: digits.scaly SKIPPED (chapter 5's numbers are those of one rounding, this machine has two)"
elif [ -f "$MNIST/train-images-idx3-ubyte" ] && [ -f "$MNIST/t10k-labels-idx1-ubyte" ]; then
  DIG="$(mktemp -d)"
  if ! "$SCALY" build --release docs/ml/prog/digits.scaly -o "$DIG/digits" > "$DIG/build.log" 2>&1; then
    echo "mlbook: digits.scaly does not build"; head -5 "$DIG/build.log"; rc=1
  else
    (cd "$DIG" && ./digits "$MNIST" 5 pictures > out.txt 2>&1)
    python3 docs/figures.py --png "$DIG" "$DIG"/digits-*.rgba
    bad=0
    cmp -s "$DIG/out.txt" tests/mlbook/digits.expected || { echo "mlbook: digits.scaly's numbers moved (tests/mlbook/digits.expected):"; diff tests/mlbook/digits.expected "$DIG/out.txt" | head -8; bad=1; }
    for pic in digits-samples digits-weights digits-wrong; do
      cmp -s "$DIG/$pic.png" "docs/ml/shot/$pic.png" || { echo "mlbook: digits.scaly draws $pic otherwise than docs/ml/shot/$pic.png"; bad=1; }
    done
    # and the run chapter 5 shows is this run's beginning
    python3 - "$DIG/out.txt" docs/ml/digits.xml docs/ml/de/digits.xml <<'SHOWN' || bad=1
import html, re, sys
out = open(sys.argv[1]).read().split('\n')
for f in sys.argv[2:]:
    for m in re.finditer(r'<screen>(.*?)</screen>', open(f).read(), re.S):
        lines = [l for l in html.unescape(m.group(1)).split('\n') if not l.startswith('$')]
        if any('test right' in l for l in lines) and lines != out[:len(lines)]:
            print('mlbook: the run %s shows is not what digits.scaly prints' % f)
            sys.exit(1)
SHOWN
    if [ $bad = 0 ]; then echo "prog: digits.scaly prints what chapter 5 tells and draws its pictures"; else rc=1; fi
  fi
  rm -rf "$DIG"
else
  echo "prog: digits.scaly SKIPPED (no MNIST in $MNIST)"
fi
# the model page's numbers (model_check.py: web/model/model.scaly's routines
# on web/model/index.html's start), which chapter 2's boxes tell in words:
#   descent       two of six right, all six after a good twenty steps, the
#                 goal after a good eighty
#   descent_slow  with the rate 0.01 "much slower"
#   saturated     w1 = w2 = -3: almost all wrong, stops after a hundred steps
#   disc_plain    a disc and a ring for the plain neuron: it stops, no headway
#   squares       given x² and y²: all right after a good twenty steps, the
#                 goal after a good two hundred
#   xor           the network: half right, all twelve after nearly thirty
#                 steps, the goal after a good hundred
# A line that moves owes a look at the sentence that tells it.
if NODE=$(tools/node.sh 2> /dev/null); then
  if py_lf tests/mlbook/model_check.py "$NODE" "$SCALY" > "$FIG.model" 2>&1 && cmp -s "$FIG.model" tests/mlbook/model.expected; then
    echo "prog: the model page's numbers are the ones chapter 2 tells"
  else
    echo "mlbook: the model page's numbers moved (tests/mlbook/model.expected):"; diff tests/mlbook/model.expected "$FIG.model" | head -8; rc=1
  fi
  rm -f "$FIG.model"
else
  echo "prog: the model page's numbers SKIPPED (no node that starts)"
fi
# every program beside the book builds (product.scaly prints times, so it is
# built, not run)
for p in docs/ml/prog/*.scaly; do
  if ! "$SCALY" build "$p" -o "$FIG.prog" > "$FIG.prog.log" 2>&1; then
    echo "mlbook: $p does not build"; head -5 "$FIG.prog.log"; rc=1
  fi
done
rm -f "$FIG.prog" "$FIG.prog.log"
# every piece of a program the books show (role="fragment") stands in a
# program beside the book (docs/ml/prog/), character for character
python3 - "${CHAPTERS[@]}" docs/ml/de/*.xml <<'PY' || rc=1
import glob, html, re, sys
progs = [open(p).read() for p in glob.glob('docs/ml/prog/*.scaly')]
bad = n = 0
for f in sys.argv[1:]:
    for m in re.finditer(r'<programlisting role="fragment">(.*?)</programlisting>', open(f).read(), re.S):
        n += 1
        if not any(html.unescape(m.group(1)) in p for p in progs):
            bad += 1
            print('mlbook: a piece of %s stands in no program of docs/ml/prog: %s' % (f, m.group(1).split('\n')[0]))
print('prog: %d pieces of programs, each in its program' % n if not bad else '', end='' if bad else '\n')
sys.exit(1 if bad else 0)
PY
# the chapters that hold a whole program (the code of the pages is not the
# book's to run, and a piece of a program, role="fragment", is checked
# above with the program it is cut from)
LISTED=()
for c in "${CHAPTERS[@]}"; do grep '<programlisting' "$c" | grep -vq 'role="fragment"' && LISTED+=("$c"); done
if [ ${#LISTED[@]} -gt 0 ]; then
  BOOK_NAME=mlbook tests/book/run.sh "$BIN" "${LISTED[@]}" || rc=1
else
  echo "mlbook: no program in the book"
fi
exit $rc
