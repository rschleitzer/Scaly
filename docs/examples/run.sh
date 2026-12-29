#!/bin/bash
# docs/examples/run.sh [compiler] -- what the books show a reader besides
# the tour and the part on scaling, run again and held against what they
# print. Three parts, each says its line, and the status is 1 where one of
# them fails:
#
#   book     the chapters of the User's Guide that were written with the
#            set and whose listings are whole programs with their output
#            (CHAPTERS below): tests/book/run.sh, given their names
#   hand     hand/<name>/: what that suite cannot hold -- a program of two
#            files, one a signal ends, one the compiler itself fails on,
#            one whose output means nothing. A directory has the program's
#            files, `command` (one line, run in a copy of the directory;
#            its first word `scaly` is the tool beside the compiler, and
#            $ROOT this tree, for a program that is a fixture of a suite) and
#            `expected.txt`: what the command wrote to both outputs, then
#            a last line `status <n>`. Every program there is a listing
#            of one of the chapters, character for character, unless the
#            directory's file `not-printed` names it: a file the book
#            only describes, one name a line.
#   install  install.sh: the commands the book Installation shows, asked
#            of an installed Scaly; passed over by name where none is
#            installed or it is of another version than this tree
#
#   docs/examples/run.sh                     the compiler of this tree's build
#   docs/examples/run.sh ~/.scaly/bin/scalyc an installed one
#   docs/examples/run.sh <compiler> --write  write every expected.txt of
#                                            hand/ and install.expected anew
#
# A status a signal gives (139) and the words of a failure are those of the
# system the examples were written on, macOS on arm64.
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
BIN="${1:-$ROOT/scalyc/build/scalyc}"
WRITE="${2:-}"
SCALY=$("$ROOT/tools/scaly-of.sh" "$BIN")
CHAPTERS="testing editors playground pitfalls failures"
cd "$ROOT"
bad=0

# book
names=()
for c in $CHAPTERS; do names+=("docs/scaly/chapters/$c.xml"); done
tests/book/run.sh "$BIN" "${names[@]}" || bad=1

# hand
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export SCALY_CACHE="$TMP/cache"
export SCALY_HOME="$ROOT"
export ROOT
pass=0; fail=0
python3 - "$HERE/hand" "${names[@]}" <<'PY' || fail=$((fail+1))
import html, os, re, sys
hand, chapters = sys.argv[1], sys.argv[2:]
listings = set()
for chapter in chapters:
    text = open(chapter, encoding='utf-8').read()
    for m in re.finditer(r'<programlisting[^>]*>(.*?)</programlisting>', text, re.S):
        listings.add(html.unescape(m.group(1)).strip('\n') + '\n')
missing = 0
for name in sorted(os.listdir(hand)):
    d = os.path.join(hand, name)
    if not os.path.isdir(d):
        continue
    described = []
    if os.path.exists(os.path.join(d, 'not-printed')):
        described = open(os.path.join(d, 'not-printed'), encoding='utf-8').read().split()
    for f in sorted(os.listdir(d)):
        if not f.endswith('.scaly'):
            continue
        printed = open(os.path.join(d, f), encoding='utf-8').read() in listings
        if f in described and printed:
            print('FAIL hand/%s/%s: named in not-printed, and a chapter prints it' % (name, f))
            missing += 1
        if f not in described and not printed:
            print('FAIL hand/%s/%s: no chapter prints this program' % (name, f))
            missing += 1
sys.exit(1 if missing else 0)
PY
mkdir -p "$TMP/hand"
for d in "$HERE"/hand/*/; do
  d=${d%/}; name=$(basename "$d")
  [ -f "$d/command" ] || continue
  cp -R "$d" "$TMP/hand/$name"
  cmd=$(cat "$d/command")
  cmd="\"$SCALY\" ${cmd#scaly }"
  got=$( (cd "$TMP/hand/$name" && bash -c "$cmd" < /dev/null 2>&1) 2>/dev/null; echo "status $?")
  if [ "$WRITE" = "--write" ]; then printf '%s\n' "$got" > "$d/expected.txt"; fi
  if [ "$got" = "$(cat "$d/expected.txt")" ]; then pass=$((pass+1)); else
    fail=$((fail+1)); echo "FAIL hand/$name"
    diff "$d/expected.txt" <(printf '%s\n' "$got") | head -8 | sed 's/^/    /'
  fi
done
echo "hand: $pass PASS, $fail FAIL"
[ "$fail" = 0 ] || bad=1

# install
if [ "$WRITE" = "--write" ]; then sh "$HERE/install.sh" --write || bad=1; else sh "$HERE/install.sh" || bad=1; fi

exit $bad
