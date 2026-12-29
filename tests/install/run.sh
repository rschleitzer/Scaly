#!/bin/bash
# tests/install/run.sh — the public installer:
# the two archives made of this tree — the packages and the seed
# (tools/make-dist.sh), the programs for this system with LLVM linked in
# (tools/make-bindist.sh) — installed by docs/website/install.sh into a scratch
# prefix, and what a newcomer does with the result, from a directory OUTSIDE
# the tree with SCALY_HOME unset.
#   checks     tests/install/checks.sh: an archive that cannot be checked
#              against its published sum stops the installer
#   publish    tests/install/publish.sh: the order of the upload, and what
#              counts as published
#   payload    the tarball carries the seed and the standard packages and none
#              of the compiler's, the language server's or the ports' sources
#   license    the installer shows LICENSE and installs nothing without its
#              acceptance: refused with no terminal to ask on, refused on
#              "n", goes on on "y" (SCALY_ACCEPT_LICENSE=1 for the rest)
#   programs   the archive of programs is built, carries LICENSE and
#              THIRD-PARTY-LICENSES.txt, and the programs load nothing but
#              the system's own libraries (make-bindist checks it). With
#              They are built with a profile, made on the way unless
#              $SCALY_PGO_PROFILE names one (=none: without), and everything
#              below runs on those -- what a release hands out
#   install    the installer takes the READY-MADE programs and ends with rc 0
#              (its own check ran and built a program), both archives checked
#              against the SHA256SUMS beside them, leaves bin/ and
#              toolchain/ and no toolchain.new; the three commands are LINKS
#              to the programs, not scripts
#   scalyc     `scalyc -o` links a program against the installed runtime archive
#   build      `scaly build`, the program run with arguments
#   run        `scaly run`, arguments handed on (the in-process JIT finds the
#              runtime in the installed program)
#   release    `scaly build --release`, the binary smaller than the plain one
#   packages   a program declaring only `package https` builds: the standard
#              packages come out of the installed toolchain
#   json       a program using the json package builds and runs
#   test       `scaly test` names a failing test and answers rc 1
#   repl       `scaly` alone answers an expression
#   scalyls    the language server answers `initialize`
#   moved      the toolchain directory copied elsewhere, its programs started
#              DIRECTLY (no script, SCALY_HOME unset): they find their
#              packages beside themselves (cli.adopt_home) and build, link
#              and run a program
#   compiler   a toolchain whose CC file names a C compiler builds with that
#              one (what the installer writes where it found no plain clang)
#   checksum   a SHA256SUMS whose line for the package archive is wrong: the
#              installer stops before unpacking, the installation in place runs
#   seed       a second installation over the first, offered programs that do
#              not start: the installer says so, builds from the SEED, and the
#              result runs and links; its runtime archive has the members of
#              the ready-made one
# The installer's seed route repeats the recipe of tools/build-from-seed.sh; this suite is
# what notices when the two have drifted apart (the installer on scaly.io did
# not link for weeks in 2026-09 and nothing was red).
# Not in the bar: it tests the INSTALLER, and costs six whole-program
# optimisations beside the lanes. Run it before tools/publish-install.sh.
# Nothing is written into the tree; the user's ~/.scaly is not touched.
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
set -u

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export SCALY_CACHE="$TMP/cache"
unset SCALY_HOME
PREFIX="$TMP/prefix"
B="$PREFIX/bin"

pass=0; fail=0; failures=()
ok() { pass=$((pass+1)); }
bad() { fail=$((fail+1)); failures+=("$1"); }

# install <base directory> <log>
install() {
  SCALY_ACCEPT_LICENSE=1 SCALY_PREFIX="$PREFIX" SCALY_INSTALL_BASE="file://$1" SCALY_NO_MODIFY_PATH=1 \
    sh "$ROOT/docs/website/install.sh" > "$2" 2>&1
}

# license_run <answer> <log>: the installer without SCALY_ACCEPT_LICENSE,
# <answer> typed at a terminal of its own when it asks -- or, for `-`, in a
# session of its own, with no terminal to ask on
license_run() {
  env -u SCALY_ACCEPT_LICENSE python3 - "$1" "$2" "$ROOT/docs/website/install.sh" <<'PY'
import os, pty, sys
answer, log, script = sys.argv[1:4]
if answer == '-':
    pid = os.fork()
    if pid == 0:
        os.setsid()
        fd = os.open(log, os.O_WRONLY | os.O_CREAT | os.O_TRUNC)
        os.dup2(fd, 1); os.dup2(fd, 2)
        os.execvp('sh', ['sh', script])
    sys.exit(os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1]))
pid, master = pty.fork()
if pid == 0:
    os.execvp('sh', ['sh', script])
out, sent = b'', False
while True:
    try:
        data = os.read(master, 4096)
    except OSError:
        break
    if not data:
        break
    out += data
    if not sent and b'[y/N]' in out:
        os.write(master, answer.encode() + b'\n'); sent = True
open(log, 'wb').write(out)
sys.exit(os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1]))
PY
}

# license: shown, and nothing installed without acceptance -- refused where
# there is no terminal, refused on "n"; on "y" the installer goes on (to a
# base that has nothing, so it stops right after)
LP="$TMP/prefix-license"
mkdir -p "$TMP/nothing"
lic=""
export SCALY_PREFIX="$LP" SCALY_INSTALL_BASE="file://$TMP/nothing" SCALY_NO_MODIFY_PATH=1
if license_run - "$TMP/license-none.log"; then lic="$lic no-terminal:rc0"; fi
grep -q 'there is no terminal to ask on' "$TMP/license-none.log" || lic="$lic no-terminal:message"
grep -q 'WITHOUT WARRANTY OF ANY KIND' "$TMP/license-none.log" || lic="$lic no-terminal:text"
if license_run n "$TMP/license-no.log"; then lic="$lic n:rc0"; fi
grep -q 'the license was not accepted; nothing was installed' "$TMP/license-no.log" || lic="$lic n:message"
grep -q 'WITHOUT WARRANTY OF ANY KIND' "$TMP/license-no.log" || lic="$lic n:text"
license_run y "$TMP/license-yes.log"
grep -q 'scaly-install: the license is accepted' "$TMP/license-yes.log" || lic="$lic y:not-accepted"
[ -e "$LP" ] && lic="$lic prefix-made"
unset SCALY_PREFIX SCALY_INSTALL_BASE SCALY_NO_MODIFY_PATH
[ -z "$lic" ] && ok || bad "license:$lic"

# checks, publish: the two that need no build
for part in checks publish; do
  if "$HERE/$part.sh" > "$TMP/$part.log" 2>&1; then ok; else bad "$part: $(tr '\n' ' ' < "$TMP/$part.log")"; fi
done

# The toolchain's version is the tree's (the VERSION file); the installer is
# asked for none and takes what downloads/latest names, as a user's does.
VER="$(cat "$ROOT/VERSION")"

# payload
if "$ROOT/tools/make-dist.sh" "$VER" "$TMP/base/downloads" > "$TMP/dist.log" 2>&1; then
  printf '%s\n' "$VER" > "$TMP/base/downloads/latest"
  tar -tzf "$TMP/base/downloads/scaly-$VER.tar.gz" > "$TMP/payload.txt"
  private=$(grep -cE 'packages/(scalyc|scalyls|scalygpu)/|\.o$|/\._|CLAUDE' "$TMP/payload.txt")
  missing=""
  for f in seed/main.ll seed/scaly_main.ll seed/scalyc.ll seed/scaly.ll seed/scalyls.ll seed/scalyls_main.ll \
           seed/json.ll seed/SHA256SUMS packages/scaly/0.2.1/scaly.scaly packages/http/0.2.1/http.scaly \
           packages/https/0.2.0/https.scaly packages/tls/0.2.0/tls.scaly packages/json/0.2.0/json.scaly \
           LICENSE VERSION; do
    grep -q "^\./$f" "$TMP/payload.txt" || missing="$missing $f"
  done
  # every package of the tree that is not the toolchain's own goes out: one
  # that make-dist's list forgot is missing from every installation (sqlite
  # was, in 0.2.8)
  for d in "$ROOT"/packages/*/; do
    n=$(basename "$d")
    case "$n" in scalyc|scalyls|scalygpu) continue ;; esac
    grep -q "^\./packages/$n/" "$TMP/payload.txt" || missing="$missing packages/$n"
  done
  [ "$private" = 0 ] && [ -z "$missing" ] && ok || bad "payload: $private entries that must not ship; missing:$missing"
else
  bad "payload: make-dist failed: $(tail -2 "$TMP/dist.log" | tr '\n' ' ')"
fi

# programs
if "$ROOT/tools/make-bindist.sh" "$VER" "$TMP/base/downloads" > "$TMP/bindist.log" 2>&1; then
  # the licenses travel with the programs, also where they are taken alone
  arch=$(ls "$TMP"/base/downloads/scaly-"$VER"-*.tar.gz | head -1)
  tar -tzf "$arch" | grep -qx 'LICENSE' && tar -tzf "$arch" | grep -qx 'THIRD-PARTY-LICENSES.txt' \
    && tar -xzOf "$arch" LICENSE | cmp -s - "$ROOT/LICENSE" \
    && ok || bad "programs: the archive does not carry LICENSE and THIRD-PARTY-LICENSES.txt"
else
  bad "programs: make-bindist failed: $(tail -3 "$TMP/bindist.log" | tr '\n' ' ')"
fi

# checksums, as tools/publish-install.sh writes them beside the archives:
# the installer checks both against them
sha() { if command -v sha256sum > /dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
( cd "$TMP/base/downloads" && for f in scaly-"$VER"*.tar.gz scaly-"$VER"*.zip; do [ -f "$f" ] && sha "$f"; done | sed 's/ \*/  /' > "SHA256SUMS-$VER" )

# install
if install "$TMP/base" "$TMP/install.log"; then
  grep -q 'installed the programs for' "$TMP/install.log" && ! grep -q 'not checked' "$TMP/install.log" \
    && [ -x "$B/scaly" ] && [ -x "$B/scalyc" ] && [ -x "$B/scalyls" ] && [ -d "$PREFIX/toolchain/packages/scaly" ] \
    && [ -L "$B/scaly" ] && [ -L "$B/scalyc" ] && [ -L "$B/scalyls" ] \
    && [ ! -e "$PREFIX/toolchain.new" ] && ok || bad "install: rc 0 but not the ready-made programs, or the prefix is incomplete"
else
  bad "install: rc=$? $(tail -4 "$TMP/install.log" | tr '\n' ' ')"
  echo "install: $pass PASS, $fail FAIL"
  printf '  %s\n' "${failures[@]}"
  exit 1
fi

# everything below from a directory that is not the tree
mkdir -p "$TMP/work"
cd "$TMP/work" || exit 1
printf 'print("Hello, World!")\n' > hello.scaly

# scalyc
if "$B/scalyc" -o h_c hello.scaly > scalyc.log 2>&1; then
  [ "$(./h_c)" = "Hello, World!" ] && ok || bad "scalyc: wrong output"
else
  bad "scalyc: rc=$? $(tail -3 scalyc.log | tr '\n' ' ')"
fi

# build
if "$B/scaly" build "$ROOT/tests/tool/hello.scaly" -o h_b > build.log 2>&1; then
  out=$(./h_b one two)
  [ "$out" = "hello one two" ] && ok || bad "build: got '$out'"
else
  bad "build: rc=$? $(tail -3 build.log | tr '\n' ' ')"
fi

# run
out=$("$B/scaly" run "$ROOT/tests/tool/hello.scaly" one two 2> run.log)
[ "$out" = "hello one two" ] && ok || bad "run: got '$out' $(tail -2 run.log | tr '\n' ' ')"

# release
if "$B/scaly" build "$ROOT/tests/tool/hello.scaly" -o h_r --release > release.log 2>&1; then
  out=$(./h_r one two)
  plain=$(wc -c < h_b); rel=$(wc -c < h_r)
  [ "$out" = "hello one two" ] && [ "$rel" -lt "$plain" ] && ok || bad "release: got '$out', $rel bytes against $plain"
else
  bad "release: rc=$? $(tail -3 release.log | tr '\n' ' ')"
fi

# packages (compiled only: linking it needs OpenSSL, which the suite does not ask for)
if "$B/scalyc" -c -o transitive.o "$ROOT/tests/tool/transitive.scaly" > packages.log 2>&1; then
  ok
else
  bad "packages: rc=$? $(tail -3 packages.log | tr '\n' ' ')"
fi

# json
if "$B/scaly" build "$ROOT/tests/json/value.scaly" -o h_j > json.log 2>&1; then
  want=$(sed -n 's/^; Expected: //p' "$ROOT/tests/json/value.scaly" | head -1)
  out=$(./h_j 2>&1 | tail -1)
  [ -n "$want" ] && [ "$out" = "$want" ] && ok || bad "json: got '$out', expected '$want'"
else
  bad "json: rc=$? $(tail -3 json.log | tr '\n' ' ')"
fi

# test
"$B/scaly" test "$ROOT/tests/tool/sums.scaly" > test.log 2>&1; rc=$?
[ "$rc" = 1 ] && grep -q 'test_wrong ... FAIL' test.log && grep -q 'test_sum ... ok' test.log \
  && ok || bad "test: rc=$rc $(tail -2 test.log | tr '\n' ' ')"

# repl
out=$(printf '1 + 2\n:quit\n' | "$B/scaly" 2>&1)
case "$out" in
  *"it: int = 3"*) ok ;;
  *) bad "repl: got '$out'" ;;
esac

# scalyls
body='{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"capabilities":{}}}'
out=$(printf 'Content-Length: %d\r\n\r\n%s' "${#body}" "$body" | "$B/scalyls" 2> scalyls.log | head -c 400)
case "$out" in
  *'"capabilities"'*) ok ;;
  *) bad "scalyls: no answer to initialize: '$out'" ;;
esac

# moved
cp -R "$PREFIX/toolchain" "$TMP/elsewhere"
E="$TMP/elsewhere/libexec"
if "$E/scaly" build "$ROOT/tests/tool/hello.scaly" -o h_m > moved.log 2>&1 \
   && "$E/scalyc" -o h_mc hello.scaly >> moved.log 2>&1; then
  out=$(./h_m one two)
  [ "$out" = "hello one two" ] && [ "$(./h_mc)" = "Hello, World!" ] \
    && [ "$("$E/scaly" run hello.scaly 2>/dev/null)" = "Hello, World!" ] \
    && ok || bad "moved: got '$out'"
else
  bad "moved: rc=$? $(tail -3 moved.log | tr '\n' ' ')"
fi

# compiler
printf '#!/bin/sh\necho used >> "%s"\nexec clang "$@"\n' "$TMP/cc.used" > "$TMP/mycc"
chmod 755 "$TMP/mycc"
printf '%s\n' "$TMP/mycc" > "$TMP/elsewhere/CC"
if ( unset SCALY_CC CC; SCALY_CACHE="$TMP/cache-cc" "$E/scaly" build hello.scaly -o h_cc ) > compiler.log 2>&1; then
  [ -s "$TMP/cc.used" ] && [ "$(./h_cc)" = "Hello, World!" ] && ok || bad "compiler: the CC file's compiler was not the one used"
else
  bad "compiler: rc=$? $(tail -3 compiler.log | tr '\n' ' ')"
fi

# checksum: the archives as published, the package archive's line of
# SHA256SUMS damaged -- the installer stops before it unpacks anything, and
# the installation in place still runs
mkdir -p "$TMP/base3/downloads"
cp "$TMP/base/downloads/"* "$TMP/base3/downloads/"
awk -v n="scaly-$VER.tar.gz" '$2 == n { $1 = "0000000000000000000000000000000000000000000000000000000000000000" } { print $1 "  " $2 }' \
  "$TMP/base/downloads/SHA256SUMS-$VER" > "$TMP/base3/downloads/SHA256SUMS-$VER"
if install "$TMP/base3" "$TMP/sum.log"; then
  bad "checksum: a damaged SHA256SUMS installed"
else
  grep -q 'checksum mismatch' "$TMP/sum.log" && [ ! -e "$PREFIX/toolchain.new" ] \
    && [ "$("$B/scaly" run hello.scaly 2>/dev/null)" = "Hello, World!" ] \
    && ok || bad "checksum: $(tail -2 "$TMP/sum.log" | tr '\n' ' ')"
fi

# seed: the same packages, and "programs" that cannot start
mkdir -p "$TMP/base2/downloads" "$TMP/broken/libexec" "$TMP/broken/lib"
cp "$TMP/base/downloads/scaly-$VER.tar.gz" "$TMP/base/downloads/latest" "$TMP/base2/downloads/"
printf '#!/bin/sh\nexit 1\n' > "$TMP/broken/libexec/scalyc"
chmod 755 "$TMP/broken/libexec/scalyc"
system="$(uname -s | tr '[:upper:]' '[:lower:]')-$(uname -m)"
tar -czf "$TMP/base2/downloads/scaly-$VER-$system.tar.gz" -C "$TMP/broken" libexec lib
( cd "$TMP/base2/downloads" && sha scaly-"$VER"*.tar.gz | sed 's/ \*/  /' > "SHA256SUMS-$VER" )
members() { ar t "$1" | grep -v '^__\.SYMDEF' | LC_ALL=C sort | tr '\n' ' '; }
if install "$TMP/base2" "$TMP/seed.log"; then
  grep -q 'do not start on this system' "$TMP/seed.log" && grep -q 'from the seed' "$TMP/seed.log" \
    && [ ! -e "$PREFIX/toolchain.new" ] \
    && [ "$("$B/scaly" run hello.scaly 2>/dev/null)" = "Hello, World!" ] \
    && "$B/scalyc" -o h_s hello.scaly > seed_scalyc.log 2>&1 && [ "$(./h_s)" = "Hello, World!" ] \
    && { [ "$(members "$PREFIX/toolchain/lib/libscaly.a")" = "$(members "$TMP/elsewhere/lib/libscaly.a")" ] \
         || { echo "the runtime archive holds $(members "$PREFIX/toolchain/lib/libscaly.a")and not $(members "$TMP/elsewhere/lib/libscaly.a")" >> "$TMP/seed.log"; false; }; } \
    && ok || bad "seed: the installation from the seed does not run: $(tail -3 "$TMP/seed.log" | tr '\n' ' ')"
else
  bad "seed: rc=$? $(tail -4 "$TMP/seed.log" | tr '\n' ' ')"
fi

echo "install: $pass PASS, $fail FAIL"
if [ "$fail" -gt 0 ]; then
  printf '  %s\n' "${failures[@]}"
  exit 1
fi
