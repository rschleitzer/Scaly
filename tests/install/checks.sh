#!/bin/bash
# tests/install/checks.sh [installer] -- what the installer for macOS and
# Linux does with an archive it cannot check, in seconds and without building
# anything: a distribution of a few bytes, whose three programs are shell
# scripts, handed out by a server on 127.0.0.1 and installed into a scratch
# prefix. tests/install/run.sh runs this as its leg `checks`.
#   good       list, sums and programs as published: installed, no word of
#              "not checked"; a SCALY_HOME that is set does not reach the
#              programs while they are proved, and a SCALY_CACHE that is set
#              is not written
#   missing    no list (404), a server that fails (500), an empty answer, a
#              page of HTML in place of the list, no line for the packages, no
#              line for the programs: the installer STOPS, says what is missing
#              and names SCALY_UNCHECKED, and the installation in place is
#              the one from before; with SCALY_UNCHECKED=1 it goes on and
#              says "not checked"
#   wrong      a wrong sum, of the packages or of the programs: stops, and
#              with SCALY_UNCHECKED=1 just the same
#   nohash     a machine without sha256sum and shasum: stops, or goes on with
#              SCALY_UNCHECKED=1
#   intel      a Mac with an Intel processor: stops and names the last version
#              that has programs for it, goes on where a version is named; a
#              shell under Rosetta is told how to start the installer
#   seed       on the route from the seed: a seed that is not the one its own
#              list names, or that has no list, stops before anything is built
# Nothing is fetched from anywhere else; HOME is a scratch directory.
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
INSTALLER="${1:-$ROOT/docs/website/install.sh}"
set -u
TMP="$(mktemp -d)"
SERVER=""
trap '[ -z "$SERVER" ] || kill "$SERVER" 2>/dev/null; rm -rf "$TMP"' EXIT
export HOME="$TMP/home"; mkdir -p "$HOME"
unset SCALY_HOME SCALY_CACHE SCALY_VERSION SCALY_UNCHECKED SCALY_FROM_SEED CC

pass=0; fail=0; failures=()
ok() { pass=$((pass+1)); }
bad() { fail=$((fail+1)); failures+=("$1"); }

V=9.9.9
SYSTEM="$(uname -s | tr '[:upper:]' '[:lower:]')-$(uname -m)"
PACKAGES="scaly-$V.tar.gz"
PROGRAMS="scaly-$V-$SYSTEM.tar.gz"
sha() { if command -v sha256sum > /dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }

# the distribution: what the installer looks for in it, and programs that do
# what its checks ask -- and fail where a SCALY_HOME reached them
mkdir -p "$TMP/d/seed" "$TMP/d/packages/scaly/0.0.1" "$TMP/p/libexec" "$TMP/p/lib"
echo '; a seed' > "$TMP/d/seed/scalyc.ll"
( cd "$TMP/d/seed" && sha scalyc.ll > SHA256SUMS )
echo '; a library' > "$TMP/d/packages/scaly/0.0.1/scaly.scaly"
cat > "$TMP/p/libexec/scaly" <<'PROGRAM'
#!/bin/sh
[ -z "${SCALY_HOME:-}" ] || { echo "SCALY_HOME is $SCALY_HOME" >&2; exit 1; }
mkdir -p "${SCALY_CACHE:-$HOME/.scaly/cache}" && : > "${SCALY_CACHE:-$HOME/.scaly/cache}/used"
case "$1" in
  run) echo "Hello, World!" ;;
  build) printf '#!/bin/sh\necho "Hello, World!"\n' > "$4"; chmod 755 "$4" ;;
esac
PROGRAM
printf '#!/bin/sh\nexit 0\n' > "$TMP/p/libexec/scalyc"
cp "$TMP/p/libexec/scalyc" "$TMP/p/libexec/scalyls"
chmod 755 "$TMP"/p/libexec/*

# base <name>: a site of its own, as published
base() {
  D="$TMP/site/$1/downloads"
  mkdir -p "$D"
  tar -czf "$D/$PACKAGES" -C "$TMP/d" seed packages
  tar -czf "$D/$PROGRAMS" -C "$TMP/p" libexec lib
  echo "$V" > "$D/latest"
  L="$D/SHA256SUMS-$V"
  ( cd "$D" && sha "$PACKAGES" "$PROGRAMS" | sed 's/ \*/  /' ) > "$L"
}
# damage <file name>: its line of the list names another sum
damage() {
  awk -v n="$1" '$2 == n { $1 = "0000000000000000000000000000000000000000000000000000000000000000" } { print $1 "  " $2 }' \
    "$L" > "$L.new" && mv "$L.new" "$L"
}

base good
base page;       printf '<!DOCTYPE html>\n<html><body>Please sign in.</body></html>\n' > "$D/latest"
base none;       rm "$L"
base broken;     mv "$L" "$L.500"
base empty;      : > "$L"
base html;       printf '<!DOCTYPE html>\n<html><body>Please sign in.</body></html>\n' > "$L"
base nopackages; grep -v "  $PACKAGES\$" "$L" > "$L.new"; mv "$L.new" "$L"
base noprograms; grep -v "  $PROGRAMS\$" "$L" > "$L.new"; mv "$L.new" "$L"
base badpackages; damage "$PACKAGES"
base badprograms; damage "$PROGRAMS"
echo '; another seed' > "$TMP/d/seed/scalyc.ll"
base badseed
rm "$TMP/d/seed/SHA256SUMS"
base nolistseed

# the server: files of the sites; a file <name>.500 is a failure of it
python3 "$HERE/serve.py" "$TMP/site" "$TMP/port" & SERVER=$!
disown "$SERVER"
for _ in $(seq 100); do [ -f "$TMP/port" ] && break; sleep 0.1; done
[ -f "$TMP/port" ] || { echo "install-checks: FAIL -- the server did not start"; exit 1; }
URL="http://127.0.0.1:$(cat "$TMP/port")"

P="$TMP/prefix"
LOG="$TMP/log"
# install <site> [VARIABLE=value...]
install() {
  local site="$1"; shift
  env SCALY_ACCEPT_LICENSE=1 SCALY_NO_MODIFY_PATH=1 SCALY_BUILD_TOOLS=skip SCALY_PREFIX="$P" \
    SCALY_INSTALL_BASE="$URL/$site" "$@" /bin/sh "$INSTALLER" > "$LOG" 2>&1
}
last() { tail -2 "$LOG" | tr '\n' ' '; }
# installed: the prefix holds a toolchain, made by this run
installed() { [ -x "$P/toolchain/libexec/scaly" ] && [ ! -e "$P/toolchain/before" ] && [ ! -e "$P/toolchain.new" ]; }
# untouched: the toolchain from before is there, and nothing of a new one
untouched() { [ -e "$P/toolchain/before" ] && [ ! -e "$P/toolchain.new" ]; }
before() { mkdir -p "$P/toolchain"; : > "$P/toolchain/before"; }

# stops <name> <what the message says> <site> [VARIABLE=value...]
stops() {
  local name="$1" says="$2"; shift 2
  before
  if install "$@"; then bad "$name: installed (rc 0)"; return; fi
  grep 'scaly-install: error:' "$LOG" | grep -qF -- "$says" || { bad "$name: the message does not say '$says': $(last)"; return; }
  untouched && ok || bad "$name: the installation in place was touched"
}
# goes_on <name> <what the warning says> <site> [VARIABLE=value...]
goes_on() {
  local name="$1" says="$2"; shift 2
  before
  if ! install "$@"; then bad "$name: stopped: $(last)"; return; fi
  grep 'scaly-install: WARNING:.*not checked' "$LOG" | grep -qF -- "$says" || { bad "$name: no word that it is not checked"; return; }
  installed && ok || bad "$name: rc 0, but no toolchain"
}

# good
before
if install good SCALY_HOME="$TMP/no-such-home" SCALY_CACHE="$TMP/user-cache"; then
  installed && ! grep -q 'not checked' "$LOG" && ok || bad "good: $(last)"
  [ ! -e "$TMP/user-cache" ] && [ ! -e "$HOME/.scaly" ] && ok || bad "good: the check wrote into the user's cache"
else
  bad "good: $(last)"
fi

# missing
for site in none broken; do
  stops "$site" "could not fetch $URL/$site/downloads/SHA256SUMS-$V" "$site"
  goes_on "$site, unchecked" "could not fetch $URL/$site/downloads/SHA256SUMS-$V" "$site" SCALY_UNCHECKED=1
done
stops page "names no version" page
stops "none: the way round" "SCALY_UNCHECKED=1" none
stops "none, SCALY_UNCHECKED=0" "could not fetch" none SCALY_UNCHECKED=0
stops "a version that is not there" "is there such a version?" good SCALY_VERSION=9.9.8
for site in empty html; do
  stops "$site" "is not a list of checksums" "$site"
  goes_on "$site, unchecked" "is not a list of checksums" "$site" SCALY_UNCHECKED=1
done
stops nopackages "$PACKAGES is not listed in SHA256SUMS-$V" nopackages
goes_on "nopackages, unchecked" "$PACKAGES is not listed" nopackages SCALY_UNCHECKED=1
stops noprograms "$PROGRAMS is not listed in SHA256SUMS-$V" noprograms
goes_on "noprograms, unchecked" "$PROGRAMS is not listed" noprograms SCALY_UNCHECKED=1

# wrong
for u in 0 1; do
  stops "badpackages, SCALY_UNCHECKED=$u" "checksum mismatch for $PACKAGES" badpackages SCALY_UNCHECKED=$u
  stops "badprograms, SCALY_UNCHECKED=$u" "checksum mismatch for $PROGRAMS" badprograms SCALY_UNCHECKED=$u
done

# nohash: a PATH with every program of the system's directories but the two
mkdir -p "$TMP/bin"
for d in /usr/bin /bin /usr/sbin /sbin; do
  for f in "$d"/*; do
    case "${f##*/}" in sha256sum|shasum*) ;; *) [ -e "$TMP/bin/${f##*/}" ] || ln -s "$f" "$TMP/bin/${f##*/}" ;; esac
  done
done
stops nohash "neither sha256sum nor shasum" good PATH="$TMP/bin"
goes_on "nohash, unchecked" "neither sha256sum nor shasum" good PATH="$TMP/bin" SCALY_UNCHECKED=1

# intel: a uname and a sysctl that say what such a Mac says
for m in intel rosetta; do
  mkdir -p "$TMP/$m"
  printf '#!/bin/sh\ncase "$1" in -s) echo Darwin ;; -m) echo x86_64 ;; *) echo Darwin ;; esac\n' > "$TMP/$m/uname"
  chmod 755 "$TMP/$m/uname"
done
printf '#!/bin/sh\nexit 1\n' > "$TMP/intel/sysctl"
printf '#!/bin/sh\necho 1\n' > "$TMP/rosetta/sysctl"
chmod 755 "$TMP/intel/sysctl" "$TMP/rosetta/sysctl"
stops intel "0.2.38 is the last version that has them" good PATH="$TMP/intel:$PATH"
stops rosetta "runs as an Intel program under Rosetta" good PATH="$TMP/rosetta:$PATH"
stops "intel, a version named" "is there such a version?" good PATH="$TMP/intel:$PATH" SCALY_VERSION=9.9.8

# seed: an "LLVM" that is only there, since nothing of it is to be started
mkdir -p "$TMP/llvm/bin" "$TMP/llvm/lib"
for t in llc opt llvm-link ld.lld llvm-ar clang; do printf '#!/bin/sh\nexit 1\n' > "$TMP/llvm/bin/$t"; chmod 755 "$TMP/llvm/bin/$t"; done
: > "$TMP/llvm/lib/libLLVM-21.so"
stops badseed "seed checksum mismatch" badseed SCALY_FROM_SEED=1 LLVM21="$TMP/llvm" CC="$TMP/llvm/bin/clang"
stops nolistseed "holds no seed/SHA256SUMS" nolistseed SCALY_FROM_SEED=1 LLVM21="$TMP/llvm" CC="$TMP/llvm/bin/clang"

echo "install-checks: $pass PASS, $fail FAIL"
if [ "$fail" -gt 0 ]; then
  printf '  %s\n' "${failures[@]}"
  exit 1
fi
