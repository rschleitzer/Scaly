#!/bin/bash
# Publish dazzle's extension for Visual Studio Code -- DSSSL stylesheets with
# their language server -- to scaly.io, under names that stay:
#
#   https://scaly.io/downloads/dsssl-vscode-<target>.vsix   the extension with
#       the language server and the engine of one system in it; <target> is
#       darwin-arm64, darwin-x64, linux-arm64, linux-x64, win32-arm64 or
#       win32-x64
#   https://scaly.io/downloads/dsssl-vscode.vsix            the extension
#       without a program, for any other system
#   https://scaly.io/downloads/dsssl-vscode.txt             which release of
#       dazzle the seven are, and their checksums
#
# The extension is not in the Marketplace; this is how it is handed out, as
# tools/publish-install.sh hands out Scaly's own (downloads/scaly-vscode.vsix).
# The page that says how to install it is docs/website/dazzle/vscode/.
#
# The seven packages are built by dazzle's release workflow and attached to
# its GitHub release as dsssl-<version>-<target>.vsix and dsssl-<version>.vsix.
# This script takes them from there -- the newest release, or the one named
# --, holds each against the release's SHA256SUMS, and uploads them with the
# content type the Scaly extension gets, then invalidates the CloudFront
# cache for them. Everything lies under /downloads/, which docs/deploy.sh
# leaves out of its --delete sync, so a routine docs deploy removes none.
#
# Usage: tools/publish-dsssl-vscode.sh [release] [--build <dir>] [--dry-run]
#   release        a tag of dazzle's releases (2026-12-25-3f2a0bb); default:
#                  the newest
#   --build <dir>  do all but the upload: <dir>, new or empty, gets release/
#                  (the files as fetched) and downloads/ (what would go up,
#                  under its names there)
#   --dry-run      fetch and check, say what would be uploaded, upload and
#                  invalidate nothing
# DAZZLE_GITHUB names another repository than rschleitzer/dazzle.
set -eu
REPO="${DAZZLE_GITHUB:-rschleitzer/dazzle}"
DIST_ID=E3INKQI1B221G9   # same CloudFront distribution as docs/deploy.sh
TARGETS="darwin-arm64 darwin-x64 linux-arm64 linux-x64 win32-arm64 win32-x64"
RELEASE=""
BUILD=""
DRY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --build) BUILD="${2:?publish-dsssl-vscode: --build <dir>}"; shift ;;
    --dry-run) DRY=1 ;;
    -*) echo "publish-dsssl-vscode: unknown option $1" >&2; exit 2 ;;
    *) RELEASE="$1" ;;
  esac
  shift
done
fail() { echo "publish-dsssl-vscode: FAIL — $*" >&2; exit 1; }
command -v curl >/dev/null 2>&1 || fail "curl not found"
if command -v shasum >/dev/null 2>&1; then sha() { shasum -a 256 "$@"; }
elif command -v sha256sum >/dev/null 2>&1; then sha() { sha256sum "$@"; }
else fail "neither shasum nor sha256sum found"; fi
if [ -z "$BUILD" ] && [ "$DRY" = 0 ]; then
  command -v aws >/dev/null 2>&1 || fail "aws CLI not found"
fi

# the newest release: where releases/latest leads
if [ -z "$RELEASE" ]; then
  at="$(curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/$REPO/releases/latest")" \
    || fail "https://github.com/$REPO/releases/latest does not answer"
  case "$at" in
    */releases/tag/*) RELEASE="${at##*/releases/tag/}" ;;
    *) fail "$REPO has no release ($at)" ;;
  esac
fi
case "$RELEASE" in
  ''|*[!A-Za-z0-9._-]*) fail "'$RELEASE' is no tag of a release" ;;
esac

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
W="$TMP"
if [ -n "$BUILD" ]; then
  mkdir -p "$BUILD"
  [ -z "$(ls -A "$BUILD")" ] || fail "$BUILD is not empty"
  W="$(cd "$BUILD" && pwd)"
fi
FROM="$W/release"
OUT="$W/downloads"
mkdir "$FROM" "$OUT"

# what the release says of itself, and the seven packages by its word
base="https://github.com/$REPO/releases/download/$RELEASE"
fetch() { curl -fsSL -o "$FROM/$1" "$base/$1" || fail "release $RELEASE of $REPO has no $1"; }
fetch SHA256SUMS
version="$(sed -n 's/^[0-9a-f]\{64\}  dsssl-\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)\.vsix$/\1/p' "$FROM/SHA256SUMS")"
case "$version" in
  '') fail "the SHA256SUMS of release $RELEASE names no dsssl-<version>.vsix" ;;
  *[!0-9.]*) fail "the SHA256SUMS of release $RELEASE names more than one dsssl-<version>.vsix" ;;
esac
# take <name in the release> <name at scaly.io>
: > "$W/sums"
take() {
  grep -q "^[0-9a-f]\{64\}  $1\$" "$FROM/SHA256SUMS" || fail "the SHA256SUMS of release $RELEASE does not name $1"
  fetch "$1"
  ( cd "$FROM" && grep "^[0-9a-f]\{64\}  $1\$" SHA256SUMS | sha -c - > /dev/null ) \
    || fail "$1 is not the file the SHA256SUMS of release $RELEASE names"
  [ "$(head -c 2 "$FROM/$1")" = PK ] || fail "$1 is no package (a .vsix is a zip archive)"
  cp "$FROM/$1" "$OUT/$2"
  printf '%s  %s\n' "$(sed -n "s/^\([0-9a-f]\{64\}\)  $1\$/\1/p" "$FROM/SHA256SUMS")" "$2" >> "$W/sums"
}
for target in $TARGETS; do take "dsssl-$version-$target.vsix" "dsssl-vscode-$target.vsix"; done
take "dsssl-$version.vsix" dsssl-vscode.vsix

# which release they are: for a reader, and for `shasum -a 256 -c` over its
# last seven lines
{
  echo "DSSSL for Visual Studio Code, dazzle's extension with its language server."
  echo "How to install it: https://scaly.io/dazzle/vscode/"
  echo
  echo "release  $RELEASE  https://github.com/$REPO/releases/tag/$RELEASE"
  echo "version  $version  (dsssl-$version-<target>.vsix and dsssl-$version.vsix there)"
  echo
  cat "$W/sums"
} > "$OUT/dsssl-vscode.txt"
rm "$W/sums"
( cd "$OUT" && tail -7 dsssl-vscode.txt | sha -c - > /dev/null ) || fail "what was laid out is not what was fetched"

echo "publish-dsssl-vscode: release $RELEASE of $REPO, version $version: seven packages, each as SHA256SUMS names it"
if [ -n "$BUILD" ]; then
  echo "publish-dsssl-vscode: BUILD ONLY — what would go up lies in $OUT, nothing was uploaded"
  exit 0
fi

# upload <file under downloads/> <content-type>: the packages first, what
# names their release last
PATHS=()
upload() {
  PATHS+=("/downloads/$1")
  if [ "$DRY" = 1 ]; then
    printf 'publish-dsssl-vscode: would upload %-34s -> s3://scaly.io/downloads/%s (%s bytes)\n' "$1" "$1" "$(wc -c < "$OUT/$1" | tr -d ' ')"
  else
    echo "publish-dsssl-vscode: uploading $1"
    aws s3 cp --only-show-errors "$OUT/$1" "s3://scaly.io/downloads/$1" --content-type "$2"
  fi
}
for target in $TARGETS; do upload "dsssl-vscode-$target.vsix" 'application/octet-stream'; done
upload dsssl-vscode.vsix 'application/octet-stream'
upload dsssl-vscode.txt 'text/plain; charset=utf-8'
if [ "$DRY" = 1 ]; then
  echo "publish-dsssl-vscode: would invalidate ${#PATHS[@]} paths of distribution $DIST_ID"
  echo "publish-dsssl-vscode: DRY RUN — nothing was uploaded"
  exit 0
fi
aws cloudfront create-invalidation --distribution-id "$DIST_ID" --paths "${PATHS[@]}" --query Invalidation.Id --output text

echo "publish-dsssl-vscode: OK — release $RELEASE"
echo "  the extension:  https://scaly.io/downloads/dsssl-vscode-<target>.vsix"
echo "  which release:  https://scaly.io/downloads/dsssl-vscode.txt"
echo "  how to install: https://scaly.io/dazzle/vscode/"
