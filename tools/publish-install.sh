#!/bin/bash
# Publish the public Scaly installers and what they fetch to scaly.io.
#
# Uploads:
#   - install.sh, install.ps1   -> s3://scaly.io/        (curl | sh, irm | iex)
#   - LICENSE, THIRD-PARTY-LICENSES.txt, SHA256SUMS -> s3://scaly.io/downloads/
#     (ours, those of what is linked into the programs, and the checksums of
#     the seven files)
#   - scaly-<ver>.tar.gz        -> s3://scaly.io/downloads/   (seed + packages + LICENSE),
#                                  made here by tools/make-dist.sh
#   - the SIX binary archives, every one found in dist/:
#       scaly-<ver>-darwin-{arm64,x86_64}.tar.gz
#       scaly-<ver>-linux-{aarch64,x86_64}.tar.gz
#       scaly-<ver>-windows-{arm64,x86_64}.zip
#     They are built by the `release` workflow (gh workflow run release);
#     --run <id> fetches that run's archives (the assets of the GitHub
#     release v<ver>) into dist/ first. A POSIX system
#     without its archive is built from the seed by install.sh; Windows has
#     no such route, so a missing zip means no Windows installation.
# then invalidates the CloudFront cache for them. Everything lies under
# /downloads/ or beside the website's files, and docs/deploy.sh excludes
# /downloads/ from its --delete sync, so a routine docs deploy removes none.
#
# Run AFTER the seed is current (tools/seed.sh + tools/install-seed.sh) so the
# published compiler matches the repo. ★The tarball is made of THIS tree and
# the archives of the run's commit: the script says so when the two differ.
#
# ★The order is what makes a version published or not: everything the version
# is made of (the archives and what lies beside them), then its
# SHA256SUMS-<ver>, THE MARK -- an installer stops without it, this script and
# the release workflow ask for it --, then what points at the newest version
# (SHA256SUMS, latest), the installers last. So an upload that broke off
# before the mark has published nothing, and is simply run again. One that
# broke off behind it is run again too, as long as this run's checksums are
# the published ones, byte for byte: then nothing published changes. Anything
# else under a published version is refused.
#
# Usage: tools/publish-install.sh [version] [--run <id>] [--dry-run] [--partial]
#   version     default: the tree's VERSION file
#   --overwrite replace a version that is published already (a published
#               version does not change: for a botched upload only)
#   --run <id>  fetch the six archives of that release run into dist/ (gh)
#   --dry-run   say what would be uploaded, and whether the version is
#               published already; upload and invalidate nothing
#   --partial   go on although one of the six archives is missing
set -e
cd "$(dirname "$0")/.."
VERSION="$(cat VERSION)"
OVERWRITE=0
RUN=""
DRY=0
PARTIAL=0
while [ $# -gt 0 ]; do
  case "$1" in
    --run) RUN="$2"; shift ;;
    --dry-run) DRY=1 ;;
    --partial) PARTIAL=1 ;;
    --overwrite) OVERWRITE=1 ;;
    -*) echo "publish-install: unknown option $1"; exit 2 ;;
    *) VERSION="$1" ;;
  esac
  shift
done
TARBALL="dist/scaly-$VERSION.tar.gz"
DIST_ID=E3INKQI1B221G9   # same CloudFront distribution as docs/deploy.sh

[ "$DRY" = 1 ] || command -v aws >/dev/null 2>&1 || { echo "publish-install: FAIL — aws CLI not found"; exit 1; }

# The archives of a release run: the assets of the GitHub release v<version>
# (the workflow keeps no artifacts -- they count against Actions storage).
if [ -n "$RUN" ]; then
  command -v gh >/dev/null 2>&1 || { echo "publish-install: FAIL — gh not found (--run)"; exit 1; }
  FETCH="$(mktemp -d)"
  trap 'rm -rf "$FETCH"' EXIT
  echo "publish-install: fetching the archives of release run $RUN"
  [ "$(gh run view "$RUN" --json conclusion --jq .conclusion 2>/dev/null)" = success ] \
    || { echo "publish-install: FAIL — release run $RUN did not succeed"; exit 1; }
  gh release download "v$VERSION" -D "$FETCH" || { echo "publish-install: FAIL — gh release download v$VERSION"; exit 1; }
  mkdir -p dist
  find "$FETCH" -type f \( -name "scaly-$VERSION-*.tar.gz" -o -name "scaly-$VERSION-*.zip" \
    -o -name "scaly-$VERSION-*.buildinfo" -o -name "scaly-$VERSION-*.profdata" \) -exec cp {} dist/ \;
  RUN_SHA="$(gh run view "$RUN" --json headSha --jq .headSha 2>/dev/null || true)"
  if [ -n "$RUN_SHA" ] && [ "$RUN_SHA" != "$(git rev-parse HEAD)" ]; then
    echo "publish-install: NOTE — the run built commit ${RUN_SHA:0:9}, this tree is $(git rev-parse --short=9 HEAD):"
    echo "                 the tarball (packages, seed) is made of this tree, the programs of that commit"
    if ! git diff --quiet "$RUN_SHA" HEAD -- packages seed 2>/dev/null; then
      echo "publish-install: NOTE — packages/ or seed/ differ between the two"
    fi
  fi
fi

# The license page shows LICENSE's text: the two must be the same words.
python3 - <<'PY' || { echo "publish-install: FAIL — docs/website/license/index.html does not show the text of LICENSE"; exit 1; }
import html, re, sys
page = open('docs/website/license/index.html', encoding='utf-8').read()
m = re.search(r'<pre class="license" id="license-text">(.*?)</pre>', page, re.S)
sys.exit(0 if m and html.unescape(m.group(1)).strip() == open('LICENSE', encoding='utf-8').read().strip() else 1)
PY
# ... and so do both installers, which ask for it to be accepted
python3 - <<'PY' || { echo "publish-install: FAIL — an installer does not show the text of LICENSE"; exit 1; }
import re, sys
lic = open('LICENSE', encoding='utf-8').read().strip()
sh = re.search(r"<<'LICENSE_TEXT'\n(.*?)\nLICENSE_TEXT\n", open('docs/website/install.sh', encoding='utf-8').read(), re.S)
ps = re.search(r"\$licenseText = @'\r?\n(.*?)\r?\n'@", open('docs/website/install.ps1', encoding='utf-8').read(), re.S)
sys.exit(0 if sh and ps and sh.group(1).strip() == lic and ps.group(1).replace('\r\n', '\n').strip() == lic else 1)
PY

# Build the tarball fresh from the committed seed + stdlib.
tools/make-dist.sh "$VERSION"

# The programs, per system: what the release run (or tools/make-bindist.sh on
# that system) left in dist/.
BINARIES=()
MISSING=""
for sys in darwin-arm64 darwin-x86_64 linux-aarch64 linux-x86_64; do
  if [ -f "dist/scaly-$VERSION-$sys.tar.gz" ]; then BINARIES+=("dist/scaly-$VERSION-$sys.tar.gz"); else MISSING="$MISSING $sys"; fi
done
for sys in windows-arm64 windows-x86_64; do
  if [ -f "dist/scaly-$VERSION-$sys.zip" ]; then BINARIES+=("dist/scaly-$VERSION-$sys.zip"); else MISSING="$MISSING $sys"; fi
done
# beside each archive what rebuilds it (tools/verify-archive.sh): its
# buildinfo, and the PGO profile that names
EXTRAS=()
for b in "${BINARIES[@]}"; do
  if [ -f "$b.buildinfo" ]; then EXTRAS+=("$b.buildinfo"); else MISSING="$MISSING $(basename "$b").buildinfo"; continue; fi
  if ! grep -q '^profile none$' "$b.buildinfo"; then
    p="dist/$(basename "$b" | sed 's/\.tar\.gz$//; s/\.zip$//').profdata"
    if [ -f "$p" ]; then EXTRAS+=("$p"); else MISSING="$MISSING $(basename "$p")"; fi
  fi
done
if [ -n "$MISSING" ]; then
  echo "publish-install: missing in dist/:$MISSING"
  if [ "$PARTIAL" != 1 ]; then
    echo "publish-install: FAIL — all six archives are published together (--run <id> fetches them; --partial goes on without)"
    exit 1
  fi
fi

# What a careful reader checks: SHA256SUMS of the seven files, in the form
# `shasum -a 256 -c` reads; the same under the version's name: an older
# version stays what it was and stays there.
( cd dist && shasum -a 256 "scaly-$VERSION.tar.gz" $(for b in "${BINARIES[@]}" "${EXTRAS[@]}"; do basename "$b"; done) | sed 's/ \*/  /' > SHA256SUMS )
cp dist/SHA256SUMS "dist/SHA256SUMS-$VERSION"

# A published version does not change: its archives are out, installed and
# cached under their names. What is there already is not replaced -- the next
# upload is the next version (the VERSION file). The mark is the version's
# SHA256SUMS-<version>, which goes up when all the archives are there, and
# stays where they were taken down (those of 0.1.0 to 0.2.28, which carried
# no license files).
#
# site <name> <file>: downloads/<name> as the site has it now, into <file>.
# 0: it is there; 1: the site says that it is not; 2: the question got no
# answer -- which is not a no
ASK="$(mktemp -d)"
trap 'rm -rf "$ASK" ${FETCH:+"$FETCH"}' EXIT
site() {
  local code
  code="$(curl -sSL -o "$2" -w '%{http_code}' "https://scaly.io/downloads/$1?t=$(date +%s)" 2>/dev/null)" || return 2
  case "$code" in
    200) return 0 ;;
    403|404) return 1 ;;   # the storage says 403 for what it does not have
    *) return 2 ;;
  esac
}
# refuse <why>: ends an upload; a dry run says it and goes on
refuse() {
  if [ "$DRY" = 1 ]; then echo "publish-install: NOTE — an upload would be refused: $1"; return 0; fi
  echo "publish-install: FAIL — $1"
  exit 1
}
there=0; site "SHA256SUMS-$VERSION" "$ASK/sums" || there=$?
if [ "$there" = 2 ]; then
  if [ "$OVERWRITE" = 1 ]; then echo "publish-install: NOTE — scaly.io does not say whether version $VERSION is published"
  else refuse "scaly.io does not say whether version $VERSION is published (downloads/SHA256SUMS-$VERSION); try again"; fi
elif [ "$there" = 1 ]; then
  echo "publish-install: version $VERSION is not published yet"
elif [ "$OVERWRITE" = 1 ]; then
  echo "publish-install: NOTE — version $VERSION is published and will be OVERWRITTEN (--overwrite)"
elif ! cmp -s "$ASK/sums" dist/SHA256SUMS; then
  refuse "version $VERSION is published, and with other files than these: a published version does not change. Raise the VERSION file (or --overwrite for a botched upload)."
else
  # the very files that are out: an upload that broke off behind the mark may
  # be finished -- but `latest` never goes back to an older version by it
  newest=""
  if site latest "$ASK/latest"; then newest="$(tr -d ' \r\n' < "$ASK/latest")"; fi
  case "$newest" in *[!0-9.]*) newest="" ;; esac
  if [ -z "$newest" ]; then
    refuse "version $VERSION is published, and scaly.io does not say which version is the newest (downloads/latest); try again"
  elif python3 -c 'import re, sys
a, b = ([int(n) for n in re.findall(r"\d+", v)] for v in sys.argv[1:3])
sys.exit(0 if a > b else 1)' "$newest" "$VERSION"; then
    refuse "version $VERSION is published, and $newest is the newest: the upload would make $VERSION the newest again"
  else
    echo "publish-install: NOTE — version $VERSION is published with exactly these files; nothing of it changes, the upload is finished"
  fi
fi

# upload <file> <key> <content-type>
PATHS=()
upload() {
  PATHS+=("/$2")
  if [ "$DRY" = 1 ]; then
    printf 'publish-install: would upload %-44s -> s3://scaly.io/%s (%s bytes)\n' "$1" "$2" "$(wc -c < "$1" | tr -d ' ')"
  else
    echo "publish-install: uploading $1"
    aws s3 cp "$1" "s3://scaly.io/$2" --content-type "$3"
  fi
}
# under downloads/: docs/deploy.sh syncs the website with --delete and spares
# only that prefix (the page docs/website/license/ links to both)
upload LICENSE downloads/LICENSE 'text/plain; charset=utf-8'
upload THIRD-PARTY-LICENSES.txt downloads/THIRD-PARTY-LICENSES.txt 'text/plain; charset=utf-8'
upload "$TARBALL" "downloads/scaly-$VERSION.tar.gz" 'application/gzip'
for b in "${BINARIES[@]}"; do
  case "$b" in
    *.zip) upload "$b" "downloads/$(basename "$b")" 'application/zip' ;;
    *)     upload "$b" "downloads/$(basename "$b")" 'application/gzip' ;;
  esac
done
for e in "${EXTRAS[@]}"; do
  case "$e" in
    *.buildinfo) upload "$e" "downloads/$(basename "$e")" 'text/plain; charset=utf-8' ;;
    *)           upload "$e" "downloads/$(basename "$e")" 'application/octet-stream' ;;
  esac
done
# the mark, when all it lists is there: from here on the version is published
upload "dist/SHA256SUMS-$VERSION" "downloads/SHA256SUMS-$VERSION" 'text/plain; charset=utf-8'
# what speaks of the newest version, after what it names, and the installers
# LAST: they read downloads/latest and fetch what it names, so all of it is
# there before them
upload dist/SHA256SUMS downloads/SHA256SUMS 'text/plain; charset=utf-8'
printf '%s\n' "$VERSION" > dist/latest
upload dist/latest downloads/latest 'text/plain; charset=utf-8'
upload docs/website/install.sh  install.sh  'text/x-shellscript'
upload docs/website/install.ps1 install.ps1 'text/plain; charset=utf-8'

# Publish the VS Code extension under a STABLE name so the tutorial's install
# command never goes stale. Picks the newest .vsix that lies there
# (they are not in the repository); rebuild it with
# `cd editors/vscode && npm run package` before publishing a new version.
VSIX=$(ls -t editors/vscode/scaly-*.vsix 2>/dev/null | head -1)
if [ -n "$VSIX" ]; then
  upload "$VSIX" downloads/scaly-vscode.vsix 'application/octet-stream'
else
  echo "publish-install: NOTE — no packed extension in editors/vscode/: downloads/scaly-vscode.vsix stays what it is"
fi

if [ "$DRY" = 1 ]; then
  echo "publish-install: would invalidate ${#PATHS[@]} paths of distribution $DIST_ID"
  echo "publish-install: DRY RUN — nothing was uploaded"
  exit 0
fi
aws cloudfront create-invalidation --distribution-id "$DIST_ID" --paths "${PATHS[@]}"

# the GitHub release the run made is the release now
if [ -n "$RUN" ]; then
  gh release edit "v$VERSION" --prerelease=false --latest > /dev/null \
    || echo "publish-install: NOTE — could not mark the GitHub release v$VERSION as the latest"
fi

echo "publish-install: OK"
echo "  users install with:  curl -fsSL https://scaly.io/install.sh | sh"
echo "  on Windows:          irm https://scaly.io/install.ps1 | iex"
echo "  VS Code extension:   https://scaly.io/downloads/scaly-vscode.vsix"
