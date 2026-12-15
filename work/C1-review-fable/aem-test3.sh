#!/bin/bash
# C1: antievilmaid#49 missed call site in anti-evil-maid-install (PR head vs PR head + suggested 2-line follow-up)
set -uo pipefail
L=/srv/qubes-lab/runs/completion-20261212/C1-review-fable; W=$L/work-aem; R=$L/src/qubes-antievilmaid
cd "$R"; git checkout -q -B c1-49-followup pr-49
python3 - <<'PY'
import pathlib
p=pathlib.Path("sbin/anti-evil-maid-install"); t=p.read_text()
old='if [   -n "$OLD_LABEL" ] &&\n'; assert t.count(old)==1
p.write_text(t.replace(old,'if validlabel "$OLD_LABEL" &&\n'))
p=pathlib.Path("90anti-evil-maid/module-setup.sh"); t=p.read_text()
old='        /usr/share/misc/magic \\\n        grep \\\n'; assert t.count(old)==1
p.write_text(t.replace(old,'        /usr/share/misc/magic \\\n        find \\\n        grep \\\n'))
PY
mkdir -p "$L/suggested"; git diff pr-49 | tee "$L/suggested/antievilmaid-49-followup-on-top-of-pr-head.diff"
git commit -q -am "c1 review: validate the old label in install, ship find in the initramfs (suggestion)"
rm -rf "$W/tree-followup"; mkdir -p "$W/tree-followup"; git archive c1-49-followup | tar -x -C "$W/tree-followup"; git checkout -q pr-49
( cd "$W/tree-followup/sbin" && shellcheck -s bash * ../etc/anti-evil-maid.conf; echo "shellcheck sbin followup rc=$?" )
( cd "$W/tree-followup/90anti-evil-maid" && shellcheck -s bash anti-evil-maid-unseal ../sbin/anti-evil-maid-lib*; echo "shellcheck initrd followup rc=$?"; bash -n module-setup.sh; echo "bash -n module-setup.sh rc=$?" )

echo "== real ext4 labels as lsblk reports them"
for lbl in '../../../etc' 'aem/../../../log'; do
    IMG=$W/l.img; rm -f "$IMG"; truncate -s 16M "$IMG"; mkfs.ext4 -q -F -L "$lbl" "$IMG"
    LOOP=$(sudo losetup -f --show "$IMG"); sudo udevadm settle
    printf 'mkfs -L %-20q -> lsblk -dnr -o LABEL = %q\n' "$lbl" "$(lsblk -dnr -o LABEL "$LOOP")"
    sudo losetup -d "$LOOP"; rm -f "$IMG"
done

echo "== anti-evil-maid-install lines 'keep old label' .. 'move secrets if label changed', real code, fake root, lsblk stubbed to return the label above"
for tree in tree-pr-49 tree-followup; do
  for old in '../../../etc' 'aem/../../../log' 'aem.old'; do
    F=$W/fakeroot2; rm -rf "$F"; mkdir -p "$F/var/lib/anti-evil-maid/aem" "$F/var/lib/anti-evil-maid/aem.old" "$F/var/log" "$F/etc"
    echo secret > "$F/var/lib/anti-evil-maid/aem.old/secret.txt"; echo x > "$F/etc/passwd"; echo x > "$F/var/log/messages"
    sed -n '/^# keep old label unless overridden explicitly/,/^# add the AEM media being created/p' "$W/$tree/sbin/anti-evil-maid-install" > "$W/install-snippet.sh"
    out=$( ( set -euo pipefail; shopt -s expand_aliases
      . "$W/$tree/sbin/anti-evil-maid-lib" 2>/dev/null
      AEM_DIR=$F/var/lib/anti-evil-maid; LABEL_SUFFIX=.new; LABEL=aem.new; PART_DEV=/dev/fake
      lsblk() { printf '%s\n' "$C1_OLD"; }; alias replace=false; log() { :; }; e2label() { :; }
      C1_OLD=$old; . "$W/install-snippet.sh" ) 2>&1 | sed "s|$F||g" )
    state="etc:$([ -e "$F/etc/passwd" ] && echo kept || echo MOVED) var/log:$([ -e "$F/var/log/messages" ] && echo kept || echo MOVED) aem.old-secrets:$([ -e "$F/var/lib/anti-evil-maid/aem.new/secret.txt" ] && echo renamed-to-aem.new || echo not-renamed)"
    printf '%-13s old label %-20q -> %s   %s\n' "$tree" "$old" "$state" "${out:+[$out]}"
  done
done
