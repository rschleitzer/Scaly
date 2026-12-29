#!/bin/bash
# tests/install/publish.sh -- the order of tools/publish-install.sh and what
# it takes for published, in seconds: a scratch tree with small files in place
# of the archives, and stand-ins for `aws` and `curl` first on the PATH, for
# which scaly.io is a directory. NOTHING leaves the machine: the test ends
# before the first run when the two would not be the ones found.
# tests/install/run.sh runs this as its leg `publish`.
#   first      a dry run says that the version is not published and sends
#              nothing; the upload lays every archive before the version's
#              SHA256SUMS-<version>, that before `latest`, the installers last
#   again      the same files a second time: nothing of the version changes
#   broken     an upload that ends at an archive has published nothing (no
#              list, no `latest`), one that ends behind the list is not
#              finished: both are run again without --overwrite
#   changed    other files under a published version: refused, the site as it
#              was; a dry run says it and ends well; --overwrite goes on
#   older      a published version that is not the newest: refused
#   unanswered a site that does not answer: refused, not taken for "no"
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
set -u
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

pass=0; fail=0; failures=()
ok() { pass=$((pass+1)); }
bad() { fail=$((fail+1)); failures+=("$1"); }

# the tree: the script, what it calls, and as little as that asks for
V=9.9.9
X="$TMP/tree"
mkdir -p "$X/tools" "$X/seed" "$X/docs/website/license" "$X/packages/scalyc/0.2.1/scalyc/compiler" "$X/editors/vscode" "$X/dist"
cp "$ROOT/tools/publish-install.sh" "$ROOT/tools/make-dist.sh" "$ROOT/tools/repro.sh" "$X/tools/"
cp "$ROOT/LICENSE" "$ROOT/THIRD-PARTY-LICENSES.txt" "$X/"
cp "$ROOT/docs/website/install.sh" "$ROOT/docs/website/install.ps1" "$X/docs/website/"
cp "$ROOT/docs/website/license/index.html" "$X/docs/website/license/"
echo "$V" > "$X/VERSION"
for f in main scaly_main scalyc scaly scalyls_main scalyls json; do echo "; $f" > "$X/seed/$f.ll"; done
echo "no sums" > "$X/seed/SHA256SUMS"
echo '// one file' > "$X/packages/scalyc/0.2.1/scalyc/compiler/wasm_eh.cpp"
for p in $(sed -n 's/^PACKAGES="\(.*\)"$/\1/p' "$ROOT/tools/make-dist.sh"); do
  mkdir -p "$X/packages/$p/0.0.1"; echo "; $p" > "$X/packages/$p/0.0.1/$p.scaly"
done
for a in darwin-arm64.tar.gz darwin-x86_64.tar.gz linux-aarch64.tar.gz linux-x86_64.tar.gz windows-arm64.zip windows-x86_64.zip; do
  echo "$a" > "$X/dist/scaly-$V-$a"
  echo "profile none" > "$X/dist/scaly-$V-$a.buildinfo"
done
export SOURCE_DATE_EPOCH=0

# the site, and the two that reach it
export SITE="$TMP/site" SENT="$TMP/sent"
export AWS_ENDS_AT="" CURL_ENDS=""
mkdir -p "$TMP/bin"
cat > "$TMP/bin/aws" <<'AWS'
#!/bin/bash
# aws s3 cp <file> s3://scaly.io/<key> --content-type <type>
if [ "$1 $2" = "s3 cp" ]; then
  key="${4#s3://scaly.io/}"
  [ "$key" != "$AWS_ENDS_AT" ] || { echo "upload failed: $key" >&2; exit 1; }
  mkdir -p "$(dirname "$SITE/$key")" && cp "$3" "$SITE/$key" && echo "$key" >> "$SENT"
elif [ "$1 $2" = "cloudfront create-invalidation" ]; then
  echo "invalidation" >> "$SENT"
else
  echo "aws: the stand-in does not know: $*" >&2; exit 1
fi
AWS
cat > "$TMP/bin/curl" <<'CURL'
#!/bin/bash
# curl -sSL -o <file> -w '%{http_code}' https://scaly.io/<path>?<query>
[ -z "$CURL_ENDS" ] || exit 7
out=/dev/null; url=""
while [ $# -gt 0 ]; do
  case "$1" in -o) out="$2"; shift ;; -w) shift ;; -*) ;; *) url="$1" ;; esac
  shift
done
path="${url#https://scaly.io/}"; path="${path%%\?*}"
if [ -f "$SITE/$path" ]; then cp "$SITE/$path" "$out"; printf 200; else printf 404; fi
CURL
chmod 755 "$TMP/bin/aws" "$TMP/bin/curl"
export PATH="$TMP/bin:$PATH"
[ "$(command -v aws)" = "$TMP/bin/aws" ] && [ "$(command -v curl)" = "$TMP/bin/curl" ] \
  || { echo "install-publish: FAIL -- the stand-ins are not the ones found"; exit 1; }

LOG="$TMP/log"
publish() { : > "$SENT"; "$X/tools/publish-install.sh" "$@" > "$LOG" 2>&1; }
last() { tail -2 "$LOG" | tr '\n' ' '; }
at() { grep -nxF -- "$1" "$SENT" | head -1 | cut -d: -f1; }
state() { ( cd "$SITE" 2>/dev/null && find . -type f -exec shasum -a 256 {} + | LC_ALL=C sort ); }
MARK="downloads/SHA256SUMS-$V"

# first
if publish --dry-run; then
  grep -q "version $V is not published yet" "$LOG" && [ ! -s "$SENT" ] && [ ! -e "$SITE" ] && ok || bad "first, dry run: $(last)"
else bad "first, dry run: rc $(last)"; fi
if publish; then
  late=""
  mark="$(at "$MARK")"; latest="$(at downloads/latest)"
  for f in $(awk '{ print $2 }' "$X/dist/SHA256SUMS"); do
    n="$(at "downloads/$f")"; [ -n "$n" ] && [ "$n" -lt "${mark:-0}" ] || late="$late $f"
  done
  [ "$(wc -l < "$X/dist/SHA256SUMS" | tr -d ' ')" = 13 ] || late="$late the-list"
  [ "${mark:-0}" -lt "${latest:-0}" ] && [ "$(at downloads/SHA256SUMS)" -gt "${mark:-0}" ] || late="$late latest"
  [ "$(at install.sh)" -gt "${latest:-0}" ] && [ "$(at install.ps1)" -gt "${latest:-0}" ] || late="$late installers"
  [ -z "$late" ] && ok || bad "first: out of order or missing:$late"
else bad "first: $(last)"; fi

# again
s="$(state)"
publish && [ "$(state)" = "$s" ] && grep -q "nothing of it changes" "$LOG" && ok || bad "again: $(last)"

# broken
for end in "downloads/scaly-$V-windows-arm64.zip" "$MARK"; do
  SITE="$TMP/broken-${end##*/}"
  if AWS_ENDS_AT="$end" publish; then bad "broken at $end: rc 0"; continue; fi
  [ -e "$SITE/downloads/scaly-$V.tar.gz" ] && [ ! -e "$SITE/$MARK" ] && [ ! -e "$SITE/downloads/latest" ] && [ ! -e "$SITE/install.sh" ] \
    && ok || bad "broken at $end: a list, a pointer or an installer is there"
  # not published, so other files than the first time may go up, too
  echo again > "$X/dist/scaly-$V-linux-x86_64.tar.gz"
  publish && [ "$(state)" != "" ] && [ -e "$SITE/$MARK" ] && [ -e "$SITE/install.ps1" ] && ok || bad "broken at $end, again: $(last)"
  echo linux-x86_64.tar.gz > "$X/dist/scaly-$V-linux-x86_64.tar.gz"
done
SITE="$TMP/broken-latest"
mkdir -p "$SITE/downloads"; echo 9.9.8 > "$SITE/downloads/latest"
if AWS_ENDS_AT=downloads/latest publish; then bad "broken at latest: rc 0"; else
  [ -e "$SITE/$MARK" ] && [ "$(cat "$SITE/downloads/latest")" = 9.9.8 ] && [ ! -e "$SITE/install.sh" ] && ok || bad "broken at latest: $(last)"
  publish && [ "$(cat "$SITE/downloads/latest")" = "$V" ] && [ -e "$SITE/install.sh" ] && ok || bad "broken at latest, again: $(last)"
fi

# changed
SITE="$TMP/site"
echo changed > "$X/dist/scaly-$V-linux-x86_64.tar.gz"
if publish; then bad "changed: rc 0"; else
  grep -q "version $V is published, and with other files" "$LOG" && [ "$(state)" = "$s" ] && [ ! -s "$SENT" ] && ok || bad "changed: $(last)"
fi
publish --dry-run && grep -q "an upload would be refused: version $V is published" "$LOG" && [ ! -s "$SENT" ] && ok || bad "changed, dry run: $(last)"
publish --overwrite && [ "$(cat "$SITE/downloads/scaly-$V-linux-x86_64.tar.gz")" = changed ] && ok || bad "changed, --overwrite: $(last)"

# older
echo 9.10.0 > "$SITE/downloads/latest"; s="$(state)"
if publish; then bad "older: rc 0"; else
  grep -q "9.10.0 is the newest" "$LOG" && [ "$(state)" = "$s" ] && ok || bad "older: $(last)"
fi

# unanswered
SITE="$TMP/unanswered"
if CURL_ENDS=1 publish; then bad "unanswered: rc 0"; else
  grep -q "does not say whether version $V is published" "$LOG" && [ ! -s "$SENT" ] && ok || bad "unanswered: $(last)"
fi

echo "install-publish: $pass PASS, $fail FAIL"
if [ "$fail" -gt 0 ]; then
  printf '  %s\n' "${failures[@]}"
  exit 1
fi
