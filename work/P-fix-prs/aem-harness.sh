#!/bin/bash
# antievilmaid#49: the "move secrets if label changed" block of
# sbin/anti-evil-maid-install, real lines from each tree, real bash/coreutils,
# real ext4 images. Only lsblk is replaced: it prints the label of the image
# with e2label (lsblk -dnr prints '/' unescaped, as C1 checked on a loop device).
set -uo pipefail
L=/srv/qubes-lab/runs/completion-20261212/P-fix-prs
W=$L/work-aem
rm -rf "$W"; mkdir -p "$W"
for ref in up/main pr-head p-fix; do
    mkdir -p "$W/$ref"; git -C "$L/aem" archive "$ref" | tar -x -C "$W/$ref"
done
echo "trees: up/main=$(git -C "$L/aem" rev-parse --short up/main) pr-head=$(git -C "$L/aem" rev-parse --short pr-head) p-fix=$(git -C "$L/aem" rev-parse --short p-fix)"

echo "== shellcheck (CI commands)"
for ref in pr-head p-fix; do
    ( cd "$W/$ref/sbin" && shellcheck -s bash * ../etc/anti-evil-maid.conf ) && \
    ( cd "$W/$ref/90anti-evil-maid" && shellcheck -s bash anti-evil-maid-unseal ../sbin/anti-evil-maid-lib* ) && \
    bash -n "$W/$ref/90anti-evil-maid/module-setup.sh"
    echo "$ref: shellcheck + bash -n rc=$?"
done

echo "== install: old label read from a real ext4 image, then the real 'move secrets' block"
for ref in pr-head p-fix; do
  for old in '../qubes' '../../../etc' 'aem/../../../log' 'aem.old' ''; do
    F=$W/root; rm -rf "$F"
    mkdir -p "$F/var/lib/anti-evil-maid/aem.old" "$F/var/lib/qubes" "$F/var/log" "$F/etc"
    echo secret > "$F/var/lib/anti-evil-maid/aem.old/secret.txt"
    echo x > "$F/var/lib/qubes/qubes.xml"; echo x > "$F/etc/passwd"; echo x > "$F/var/log/messages"
    IMG=$W/stick.img; rm -f "$IMG"; truncate -s 8M "$IMG"
    if [ -n "$old" ]; then mkfs.ext4 -q -F -L "$old" "$IMG"; else mkfs.ext4 -q -F "$IMG"; fi
    sed -n '/^# keep old label unless overridden explicitly/,/^# add the AEM media being created/p' \
        "$W/$ref/sbin/anti-evil-maid-install" > "$W/snippet.sh"
    out=$( ( set -euo pipefail; shopt -s expand_aliases
        . "$W/$ref/sbin/anti-evil-maid-lib"
        AEM_DIR=$F/var/lib/anti-evil-maid; LABEL_SUFFIX=; LABEL=$LABEL_PREFIX; PART_DEV=$IMG
        F=(-q -F); alias replace=true; log() { :; }
        lsblk() { e2label "${@: -1}"; }
        . "$W/snippet.sh"
        printf 'new label on stick: %s' "$(e2label "$IMG")" ) 2>&1 | sed "s|$F||g" | tr '\n' ' ')
    state="var/lib/qubes:$([ -e "$F/var/lib/qubes/qubes.xml" ] && echo kept || echo MOVED)"
    state+=" etc:$([ -e "$F/etc/passwd" ] && echo kept || echo MOVED)"
    state+=" var/log:$([ -e "$F/var/log/messages" ] && echo kept || echo MOVED)"
    state+=" aem.old->aem:$([ -e "$F/var/lib/anti-evil-maid/aem/secret.txt" ] && echo renamed || echo no)"
    printf '%-8s old label %-18q -> %s  [%s]\n' "$ref" "$old" "$state" "$out"
  done
done

echo "== initramfs tool list: is find installed explicitly?"
for ref in up/main pr-head p-fix; do
    printf '%-8s find in dracut_install list: %s; unseal uses find: %s\n' "$ref" \
        "$(sed -n '/dracut_install/,/^$/p' "$W/$ref/90anti-evil-maid/module-setup.sh" | grep -cx '        find \\')" \
        "$(grep -c 'find "\$MNT' "$W/$ref/90anti-evil-maid/anti-evil-maid-unseal")"
done

echo "== unseal symlink check when find is missing from PATH (pr-head code)"
D=$W/unseal; rm -rf "$D"; mkdir -p "$D/mnt/aem" "$D/bin"
ln -s /etc "$D/mnt/aem/tpms"
for t in bash sh cat; do ln -sf "$(command -v $t)" "$D/bin/$t"; done
MNT=$D/mnt PATH=$D/bin bash -c 'if [ -n "$(find "$MNT/aem" -type l -print -quit)" ]; then echo "refused: symlink found"; else echo "check passed although $MNT/aem/tpms is a symlink"; fi' 2>&1 | sed "s|$D||g"
MNT=$D/mnt bash -c 'if [ -n "$(find "$MNT/aem" -type l -print -quit)" ]; then echo "with find: refused: symlink found"; else echo "with find: passed"; fi'
echo "== done"
