#!/bin/sh
set -eu
SRC=/srv/lanes/RESUBMIT-CODE-core-qrexec/proof/QubesOS__qubes-core-qrexec__263
DST=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-qrexec/proof-for-publish/QubesOS__qubes-core-qrexec__263
ssh -o BatchMode=yes aws "cd $DST && find . -type f | LC_ALL=C sort | xargs sha256sum | sha256sum" | sed 's/^/remote before: /'
rsync -a --delete -e 'ssh -o BatchMode=yes' "$SRC/" "aws:$DST/"
(cd "$SRC" && find . -type f | LC_ALL=C sort | xargs sha256sum | sha256sum) | sed 's/^/local:         /'
ssh -o BatchMode=yes aws "cd $DST && find . -type f | LC_ALL=C sort | xargs sha256sum | sha256sum; find . -type f | wc -l; du -sh ." | sed 's/^/remote after:  /'
