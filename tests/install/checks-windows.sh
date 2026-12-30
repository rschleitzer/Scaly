#!/bin/bash
# tests/install/checks-windows.sh -- tests/install/checks.sh for the Windows
# installer (Git Bash): what docs/website/install.ps1 does with an archive it
# cannot check, in a minute and without building Scaly: archives of a few
# bytes, whose three programs are one small C program, handed out by a server
# on 127.0.0.1 and installed into a scratch prefix.
#   good       list, sums and programs as published: installed, no word of
#              "not checked"; a SCALY_HOME that is set does not reach the
#              programs while they are proved
#   octets     the newest version and the list come as application/octet-stream
#              (what a storage says of a file it was told no type of): installed
#   page       a page of HTML in place of the newest version: stops
#   missing    no list (404), a server that fails (500), an empty answer, a
#              page of HTML in place of the list, no line for the packages, no
#              line for the programs: the installer STOPS with status 1, says
#              what is missing and names SCALY_UNCHECKED, and the installation
#              in place is the one from before; with SCALY_UNCHECKED=1 it goes
#              on and says "not checked"
#   wrong      a wrong sum, of the packages or of the programs: stops, and
#              with SCALY_UNCHECKED=1 just the same
#   held       a program still has a file of toolchain.new open after it was
#              proved: installed all the same, by a copy
#   in use     a program has a file of the installed toolchain open: stops, says so, and
#              the installation is the one from before
# tests/install/run-windows.sh asks some of the same of archives in a
# directory, which install.ps1 takes too. The user's PATH, %USERPROFILE%\.scaly
# and SCALY_HOME are not touched.
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
set -u
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*) ;;
  *) echo "install-checks-windows: SKIP (the Windows installer; tests/install/checks.sh is this system's)"; exit 0 ;;
esac
cd "$ROOT" || exit 1
. tools/win-env.sh || exit 1

W="$(mktemp -d)"
SERVER=""
trap '[ -z "$SERVER" ] || kill "$SERVER" 2>/dev/null; rm -rf "$W"' EXIT
unset SCALY_HOME SCALY_CACHE SCALY_VERSION SCALY_UNCHECKED

pass=0; fail=0; failures=()
ok() { pass=$((pass+1)); }
bad() { fail=$((fail+1)); failures+=("$1"); }

V=9.9.9
case "$SCALY_WIN_TRIPLE" in
  aarch64*) ARCH=arm64 ;;
  *)        ARCH=x86_64 ;;
esac
PACKAGES="scaly-$V.tar.gz"
PROGRAMS="scaly-$V-windows-$ARCH.zip"
SYS32="$(cygpath -u "${SYSTEMROOT:-C:\\Windows}")/System32"
PS="$SYS32/WindowsPowerShell/v1.0/powershell.exe"

# the programs: `run` prints what the installer waits for, `build` lays a
# copy of itself, which prints it too -- and neither where a SCALY_HOME came
# through
mkdir -p "$W/d/packages/scaly" "$W/p/libexec" "$W/site"
echo '; a library' > "$W/d/packages/scaly/scaly.scaly"
cat > "$W/program.c" <<'C'
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
int main(int argc, char **argv)
{
    const char *home = getenv("SCALY_HOME");
    char self[MAX_PATH];
    if (home && *home) { printf("SCALY_HOME is %s\n", home); return 1; }
    if (argc == 5 && strcmp(argv[1], "build") == 0)
        return GetModuleFileNameA(NULL, self, sizeof self) && CopyFileA(self, argv[4], FALSE) ? 0 : 1;
    if (argc == 3 && strcmp(argv[1], "hold") == 0) {   /* its own file open, until the named one is there */
        GetModuleFileNameA(NULL, self, sizeof self);
        CreateFileA(self, GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, 0, NULL);
        for (int i = 0; i < 1200 && GetFileAttributesA(argv[2]) == INVALID_FILE_ATTRIBUTES; i++) Sleep(100);
        return 0;
    }
    const char *hold = getenv("SCALY_TEST_HOLD");
    if (hold && *hold && argc > 1 && strcmp(argv[1], "run") == 0) {
        char line[2 * MAX_PATH + 32];
        STARTUPINFOA si = { sizeof si };
        PROCESS_INFORMATION pi;
        GetModuleFileNameA(NULL, self, sizeof self);
        snprintf(line, sizeof line, "\"%s\" hold \"%s\"", self, hold);
        if (!CreateProcessA(self, line, NULL, NULL, FALSE, DETACHED_PROCESS, NULL, NULL, &si, &pi)) return 1;
    }
    printf("Hello from Scaly!\n");
    return 0;
}
C
clang --target="$SCALY_WIN_TRIPLE" -D_CRT_SECURE_NO_WARNINGS -o "$W/p/libexec/scaly.exe" "$W/program.c" > "$W/clang.log" 2>&1 \
  || { cat "$W/clang.log"; echo "install-checks-windows: FAIL -- the program did not build"; exit 1; }
cp "$W/p/libexec/scaly.exe" "$W/p/libexec/scalyc.exe"
cp "$W/p/libexec/scaly.exe" "$W/p/libexec/scalyls.exe"
tar -czf "$W/$PACKAGES" -C "$W/d" packages
# Windows' own tar writes the zip its installer reads
"$SYS32/tar.exe" -a -c -f "$(cygpath -w "$W/$PROGRAMS")" -C "$(cygpath -w "$W/p")" libexec \
  || { echo "install-checks-windows: FAIL -- the zip was not made"; exit 1; }

# base <name>: a site of its own, as published
base() {
  D="$W/site/$1/downloads"
  mkdir -p "$D"
  cp "$W/$PACKAGES" "$W/$PROGRAMS" "$D/"
  echo "$V" > "$D/latest"
  L="$D/SHA256SUMS-$V"
  ( cd "$D" && sha256sum "$PACKAGES" "$PROGRAMS" | sed 's/ \*/  /' ) > "$L"
}
# damage <file name>: its line of the list names another sum
damage() {
  awk -v n="$1" '$2 == n { $1 = "0000000000000000000000000000000000000000000000000000000000000000" } { print $1 "  " $2 }' \
    "$L" > "$L.new" && mv "$L.new" "$L"
}
base good
base octets;      : > "$D/latest.octets"; : > "$L.octets"
base page;        printf '<!DOCTYPE html>\n<html><body>Please sign in.</body></html>\n' > "$D/latest"
base none;        rm "$L"
base broken;      mv "$L" "$L.500"
base empty;       : > "$L"
base html;        printf '<!DOCTYPE html>\n<html><body>Please sign in.</body></html>\n' > "$L"
base nopackages;  grep -v "  $PACKAGES\$" "$L" > "$L.new"; mv "$L.new" "$L"
base noprograms;  grep -v "  $PROGRAMS\$" "$L" > "$L.new"; mv "$L.new" "$L"
base badpackages; damage "$PACKAGES"
base badprograms; damage "$PROGRAMS"

python3 "$(cygpath -w "$HERE/serve.py")" "$(cygpath -w "$W/site")" "$(cygpath -w "$W/port")" & SERVER=$!
disown "$SERVER"
for _ in $(seq 100); do [ -f "$W/port" ] && break; sleep 0.2; done
[ -f "$W/port" ] || { echo "install-checks-windows: FAIL -- the server did not start"; exit 1; }
URL="http://127.0.0.1:$(tr -d '\r\n' < "$W/port")"

P="$W/prefix"
LOG="$W/log"
# install <site> [VARIABLE=value...]
install() {
  local site="$1"; shift
  # Git Bash turns what looks like a path into one of Windows'; an address is none
  env MSYS2_ENV_CONV_EXCL=SCALY_INSTALL_BASE SCALY_ACCEPT_LICENSE=1 SCALY_NO_MODIFY_PATH=1 SCALY_BUILD_TOOLS=skip SCALY_PREFIX="$(cygpath -w "$P")" \
    SCALY_INSTALL_BASE="$URL/$site" "$@" \
    "$PS" -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w "$ROOT/docs/website/install.ps1")" < /dev/null > "$LOG" 2>&1
}
last() { tail -3 "$LOG" | tr '\r\n' '  '; }
# the console breaks a long line only where there is a console; the message is
# looked for with every line end taken out all the same
says() { tr -d '\r\n' < "$LOG" | grep -qF -- "$1"; }
before() { mkdir -p "$P/toolchain"; : > "$P/toolchain/before"; }

# stops <name> <what the message says> <site> [VARIABLE=value...]
stops() {
  local name="$1" what="$2"; shift 2
  before
  if install "$@"; then bad "$name: installed (rc 0)"; return; fi
  says "scaly-install: error:" && says "$what" || { bad "$name: the message does not say '$what': $(last)"; return; }
  [ -e "$P/toolchain/before" ] && [ ! -e "$P/toolchain.new" ] && ok || bad "$name: the installation in place was touched"
}
# goes_on <name> <what the warning says> <site> [VARIABLE=value...]
goes_on() {
  local name="$1" what="$2"; shift 2
  before
  if ! install "$@"; then bad "$name: stopped: $(last)"; return; fi
  says "scaly-install: WARNING:" && says "not checked (SCALY_UNCHECKED=1)" && says "$what" \
    || { bad "$name: no word that it is not checked: $(last)"; return; }
  [ -f "$P/toolchain/libexec/scaly.exe" ] && [ ! -e "$P/toolchain/before" ] && [ ! -e "$P/toolchain.new" ] \
    && ok || bad "$name: rc 0, but no toolchain"
}

# good
before
if install good SCALY_HOME='C:\no-such-home'; then
  says "scaly run: ok" && ! says "not checked" && [ -f "$P/toolchain/libexec/scaly.exe" ] && [ ! -e "$P/toolchain/before" ] \
    && ok || bad "good: $(last)"
else
  bad "good: $(last)"
fi

# the newest version and the list, handed out as bytes and not as text
before
if install octets; then
  says "scaly run: ok" && ! says "not checked" && [ -f "$P/toolchain/libexec/scaly.exe" ] && ok || bad "octets: $(last)"
else
  bad "octets: $(last)"
fi
# a page in place of the newest version: no version is made of it
stops page "cannot read which version is the newest" page

# missing
for site in none broken; do
  stops "$site" "could not fetch $URL/$site/downloads/SHA256SUMS-$V" "$site"
  goes_on "$site, unchecked" "could not fetch $URL/$site/downloads/SHA256SUMS-$V" "$site" SCALY_UNCHECKED=1
done
stops "none: the way round" "SCALY_UNCHECKED=1" none
stops "none, SCALY_UNCHECKED=0" "could not fetch" none SCALY_UNCHECKED=0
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

# held: toolchain.new cannot be renamed while a program has a file in it open
before
if install good SCALY_TEST_HOLD="$(cygpath -w "$W/let-go")"; then
  says "copying it into place" && [ -f "$P/toolchain/libexec/scaly.exe" ] && [ ! -e "$P/toolchain/before" ] && [ ! -e "$P/toolchain.old" ] \
    && ok || bad "held: $(last)"
else
  bad "held: $(last)"
fi
: > "$W/let-go"
sleep 1
# what was left of it goes with the next installation
before
if install good; then
  [ ! -e "$P/toolchain/before" ] && [ ! -e "$P/toolchain.new" ] && ok || bad "after held: $(last)"
else
  bad "after held: $(last)"
fi

# in use: a program has a file of the installed toolchain open
"$P/toolchain/libexec/scaly.exe" hold "$(cygpath -w "$W/let-go-too")" & USER_OF_IT=$!
sleep 1
stops "in use" "the installed toolchain is in use" good
[ -f "$P/toolchain/libexec/scaly.exe" ] && ok || bad "in use: the programs are gone"
: > "$W/let-go-too"
wait "$USER_OF_IT"

echo "install-checks-windows: $pass PASS, $fail FAIL"
if [ "$fail" -gt 0 ]; then
  printf '  %s\n' "${failures[@]}"
  exit 1
fi
