#!/bin/bash
set -eu
W=/srv/lanes/REV-255-FABLE
DEST=/srv/qubes-lab/runs/completion-20261212/REV-255-FABLE
COUNCIL=/srv/qubes-lab/runs/completion-20261212/COUNCIL/REV-255-FABLE
SSH="ssh -o BatchMode=yes -o ConnectTimeout=20 -o ControlMaster=no -o ControlPath=none"
cd "$W"
rm -rf tmp/sync-stage && mkdir -p tmp/sync-stage
for f in PLAN.md PLAN-round1.md CONTEXT.md NOTES.md test-results.md commit-message.txt reply.md pr-title.txt \
         pr-body.md pr-body-visible.md pr-body-next-edit.md push.md rev255-fable.bundle 0001-dracut-use-an-LVM-devices-file-in-the-initramfs.patch \
         SUMMARY.md judge-item-REV-255-UKI-revision.json; do
    [ -e "$f" ] && cp -p "$f" tmp/sync-stage/
done
tar cf - --exclude=lab/private --exclude='*.pyc' -C "$W" \
    logs tests bin lab build/logs build/rpms council-logs superseded in proof-for-publish \
    | tar xf - -C tmp/sync-stage
tar cf - -C tmp/sync-stage . | $SSH aws "mkdir -p $DEST && cd $DEST && rm -f PLAN-after-round1.md && tar xf - && ls | tr '\n' ' '"
echo
for r in /srv/lanes/council/REV-255-FABLE/round-*; do
    n=$(basename "$r")
    [ -f "$r/RESPONSES.md" ] && $SSH aws "mkdir -p $COUNCIL/$n && cat > $COUNCIL/$n/RESPONSES.md" < "$r/RESPONSES.md" && echo "RESPONSES copied: $n"
    if [ -f "$r/SUMMARY.md" ]; then
        tar cf - -C /srv/lanes/council/REV-255-FABLE "$n" | $SSH aws "mkdir -p $COUNCIL && tar xf - -C $COUNCIL"
    fi
done
$SSH aws "ls $COUNCIL; for d in $COUNCIL/round-*; do echo \"\$(basename \$d): \$(grep -h '^RESULT' \$d/SUMMARY.md 2>/dev/null) responses=\$([ -f \$d/RESPONSES.md ] && echo yes || echo no)\"; done"
rm -rf tmp/sync-stage
echo SYNC-DONE
