#!/bin/sh
cd /srv/lanes/CLOSE-11414 || exit 1
P=proofs/QubesOS__qubes-core-admin__backup-restore-default-dispvm/README.md
T=scratch/applytest
echo "tracker commit $(cat tracker-head/HEAD.txt), patch sha256 $(sha256sum tracker-note.patch | cut -d' ' -f1), $(date -u +%FT%TZ)"
for mode in all page row; do
  rm -rf $T && mkdir -p $T && cp -r tracker-head/proofs $T/ && ( cd $T && git init -q . && git add -A && git -c user.name=t -c user.email=t@t commit -q -m base )
  case $mode in
    all)  ( cd $T && git apply ../../tracker-note.patch ); rc=$? ;;
    page) ( cd $T && git apply --include="$P" ../../tracker-note.patch ); rc=$? ;;
    row)  ( cd $T && git apply --include='proofs/README.md' ../../tracker-note.patch ); rc=$? ;;
  esac
  echo "== $mode: git apply rc=$rc | $(cd $T && git diff --shortstat)"
  ( cd $T && git diff --stat | sed 's/^/   /' )
  if cmp -s $T/$P page-after-edit.md; then echo "   page equals page-after-edit.md"; else echo "   page differs from page-after-edit.md"; fi
  if cmp -s $T/proofs/README.md tracker-work/b/proofs/README.md; then echo "   index equals the planned index"; else echo "   index differs from the planned index"; fi
  if cmp -s $T/proofs/README.md tracker-head/proofs/README.md; then echo "   index unchanged"; fi
  if cmp -s $T/$P tracker-head/$P; then echo "   page unchanged"; fi
done
echo "== index lines changed by the patch"; diff tracker-head/proofs/README.md tracker-work/b/proofs/README.md | cut -c1-160
rm -rf $T
