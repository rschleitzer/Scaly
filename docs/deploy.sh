#!/bin/bash
# Deploy website to S3 and invalidate CloudFront cache.
# --exclude 'downloads/*': the install tarball lives under s3://scaly.io/downloads/
# and is published out-of-band by tools/publish-install.sh; excluding it here
# stops this whole-bucket --delete sync from removing it on a routine docs deploy.
# The extension for DSSSL that website/dazzle/vscode/ hands out lies there too
# (dsssl-vscode*.vsix, dsssl-vscode.txt: tools/publish-dsssl-vscode.sh).
# --exclude 'play/*': the REPL and the tour, published by web/repl/deploy.sh.
# --exclude 'install.*': the installers go up with tools/publish-install.sh,
# with their content types (a sync would give install.sh application/x-sh).
#
# The tour's steps (play/tour-steps.htm) are set from the tutorial's "A Tour
# of Scaly" as web/repl/build.sh sets them, and go up here too when they
# differ from what is published -- a change to the tour in the tutorial
# reaches the interactive tour with the next docs deploy.
#
#   docs/deploy.sh                 sync, the tour's steps, invalidate
#   docs/deploy.sh --build <dir>   lay into <dir>, new or empty, what the
#                                  sync would send -- the website without
#                                  what it leaves out, and
#                                  play/tour-steps.htm as it would be set --
#                                  and upload nothing
cd "$(dirname "$0")" || exit 1
BUILD=""
case "${1:-}" in
  --build) BUILD="${2:?usage: docs/deploy.sh --build <dir>}" ;;
  '') ;;
  *) echo "usage: docs/deploy.sh [--build <dir>]" >&2; exit 2 ;;
esac
# The PDFs of the books of other repositories -- the handbooks of dazy
# and of pdf, The dazzle Book, every project of docs/books.sh's table --
# are set by docs/books.sh and are not in the
# repository (megabytes that would come again with every change to a
# book): without them this sync would take them off the site. Which they
# are, the pages say: every PDF a link of the site names must lie there
# (docs/handbooks.py pdfs).
python3 handbooks.py pdfs website || { echo "deploy.sh: a PDF the pages lead to is not there -- run docs/books.sh first" >&2; exit 1; }
if [ -n "$BUILD" ]; then
  mkdir -p "$BUILD" && BUILD="$(cd "$BUILD" && pwd)" || exit 1
  [ -z "$(ls -A "$BUILD")" ] || { echo "deploy.sh: $BUILD is not empty" >&2; exit 1; }
  rsync -a --exclude '/downloads/' --exclude '/play/' --exclude '/install.sh' --exclude '/install.ps1' website/ "$BUILD/" || exit 1
else
  aws s3 sync website s3://scaly.io/ --delete --exclude 'downloads/*' --exclude 'play/*' --exclude 'install.sh' --exclude 'install.ps1'
fi

DAZZLE="${DAZZLE:-../scalyc/build/dazzle}"
if [ -x "$DAZZLE" ]; then
  T="$(mktemp -d)"
  rm -f tour-steps.htm
  if SP_ENCODING=utf-8 "$DAZZLE" -t sgml -d dsssl/scaly-tour.dsl docbook/xml.dcl scaly-book.xml && [ -s tour-steps.htm ]; then
    mv tour-steps.htm "$T/new.htm"
    if [ -n "$BUILD" ]; then
      mkdir -p "$BUILD/play" && cp "$T/new.htm" "$BUILD/play/tour-steps.htm"
      echo "deploy.sh: the tour's steps as they would be published: $BUILD/play/tour-steps.htm"
    else
      aws s3 cp --only-show-errors s3://scaly.io/play/tour-steps.htm "$T/live.htm" 2>/dev/null
      if cmp -s "$T/new.htm" "$T/live.htm"; then
        echo "deploy.sh: the tour's steps are published as they stand"
      else
        aws s3 cp --only-show-errors "$T/new.htm" s3://scaly.io/play/tour-steps.htm \
          --cache-control no-cache --content-type 'text/html; charset=utf-8'
        echo "deploy.sh: the tour's steps published anew"
      fi
    fi
  else
    echo "deploy.sh: setting the tour's steps failed -- the interactive tour is left as it was" >&2
  fi
  rm -f tour-steps.htm
  rm -rf "$T"
else
  echo "deploy.sh: no engine at $DAZZLE -- the interactive tour is left as it was (./mkp builds it)" >&2
fi

if [ -n "$BUILD" ]; then
  echo "deploy.sh: BUILD ONLY -- $BUILD holds what would be sent ($(find "$BUILD" -type f | wc -l | tr -d ' ') files), nothing was uploaded"
  exit 0
fi
aws cloudfront create-invalidation --distribution-id E3INKQI1B221G9 --paths "/*"
