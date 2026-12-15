#!/bin/bash
# C1 second review: QubesOS/qubes-antievilmaid#49 harness (run on AWS, needs sudo for loop devices)
set -uo pipefail
L=/srv/qubes-lab/runs/completion-20261212/C1-review-fable
R=$L/src/qubes-antievilmaid
W=$L/work-aem
mkdir -p "$W"
cd "$R" || exit 1

echo "== 0. heads"
git rev-parse gh-main pr-49

echo "== 1. project CI shellcheck (from .gitlab-ci.yml) at base and head"
for ref in gh-main pr-49; do
    rm -rf "$W/tree-$ref"; mkdir -p "$W/tree-$ref"
    git archive "$ref" | tar -x -C "$W/tree-$ref"
    ( cd "$W/tree-$ref/sbin" && shellcheck -s bash * ../etc/anti-evil-maid.conf; echo "shellcheck sbin $ref rc=$?" )
    ( cd "$W/tree-$ref/90anti-evil-maid" && shellcheck -s bash anti-evil-maid-unseal ../sbin/anti-evil-maid-lib*; echo "shellcheck initrd $ref rc=$?" )
    for f in sbin/anti-evil-maid-lib sbin/anti-evil-maid-seal 90anti-evil-maid/anti-evil-maid-unseal sbin/anti-evil-maid-install; do
        bash -n "$W/tree-$ref/$f"; echo "bash -n $ref $f rc=$?"
    done
done

echo "== 2. validlabel matrix (PR head lib) vs. old prefix check vs. installer's own suffix rule"
cat > "$W/matrix.sh" <<'EOF'
shopt -s expand_aliases
. "$1/sbin/anti-evil-maid-lib" 2>/dev/null
LABEL_SUFFIX_CHARS=0-9a-zA-Z=.-
installer_ok() { case "$1" in *[!$LABEL_SUFFIX_CHARS]*|??????????????*) return 1;; esac; return 0; }
old_ok() { [[ "$1" == "$LABEL_PREFIX"* ]]; }
while IFS= read -r l; do
    o=reject; n=reject; i=n/a
    old_ok "$l" && o=accept
    validlabel "$l" && n=accept
    case "$l" in aem*) if installer_ok "${l#aem}"; then i=accept; else i=reject; fi;; esac
    printf '%-28q old=%-7s new=%-7s installer=%s\n' "$l" "$o" "$n" "$i"
done <<'LABELS'
aem
aem.sd
aem-usb1.rm=1
aem.rm=0
aemABCDEFGHIJKLM
aemABCDEFGHIJKLMN
aem/../../../lib
aem/..
aem..
aem/x
aem x
aem_usb
aem\x20x
xaem
AEM
aem$(id)
aem*
aemé

LABELS
printf '%-28q new=%s\n' $'aem\nfoo' "$(validlabel $'aem\nfoo' && echo accept || echo reject)"
EOF
bash "$W/matrix.sh" "$W/tree-pr-49"
echo "-- same matrix under LC_ALL=en_US.UTF-8 and C"
LC_ALL=C bash "$W/matrix.sh" "$W/tree-pr-49" | md5sum
LC_ALL=en_US.UTF-8 bash "$W/matrix.sh" "$W/tree-pr-49" | md5sum
LC_ALL=C.UTF-8 bash "$W/matrix.sh" "$W/tree-pr-49" | md5sum

echo "== 3. real ext4 label with '/' on a loop device: what lsblk reports, old vs new check, mount target"
IMG=$W/aem.img
rm -f "$IMG"; truncate -s 16M "$IMG"
mkfs.ext4 -q -F -L 'aem/../../../lib' "$IMG"; echo "mkfs rc=$?"
LOOP=$(sudo losetup -f --show "$IMG"); echo "loop=$LOOP"
sudo udevadm settle
LBL=$(lsblk -dnr -o LABEL "$LOOP"); printf 'lsblk LABEL=%q\n' "$LBL"
sudo blkid -o value -s LABEL "$LOOP"
( shopt -s expand_aliases; . "$W/tree-gh-main/sbin/anti-evil-maid-lib" 2>/dev/null
  if [[ "$LBL" != "$LABEL_PREFIX"* ]]; then echo "BASE unseal check: rejected"; else echo "BASE unseal check: ACCEPTED"; fi )
( shopt -s expand_aliases; . "$W/tree-pr-49/sbin/anti-evil-maid-lib" 2>/dev/null
  if ! validlabel "$LBL"; then echo "PR unseal check: rejected"; else echo "PR unseal check: ACCEPTED"; fi )
# base seal lines 105-109 with / replaced by a scratch root, in a private mount namespace
FAKE=$W/fakeroot; rm -rf "$FAKE"; mkdir -p "$FAKE/mnt" "$FAKE/lib"; echo real > "$FAKE/lib/REAL_LIB_CONTENT"
sudo unshare -m bash -c '
  LABEL=$1; DEV=$2; FAKE=$3
  MNT=$FAKE/mnt/anti-evil-maid/$LABEL
  mkdir -p "$MNT"
  mount "$DEV" "$MNT"; echo "base seal mount rc=$?"
  findmnt -n -o TARGET,SOURCE "$DEV" | sed "s|$FAKE|<root>|"
  ls "$FAKE/lib" | sed "s/^/<root>\/lib now contains: /"
  umount "$MNT"
' _ "$LBL" "$LOOP" "$FAKE"
sudo losetup -d "$LOOP"
sudo rm -rf "$FAKE/mnt"

echo "== 4. unseal symlink check: with find, and with find missing from PATH (as in an initrd without find)"
T=$W/unseal-symlink; rm -rf "$T"; mkdir -p "$T/mnt/aem/tpms/id1/aem" "$T/bin"
ln -s /etc "$T/mnt/aem/tpms/id1/evil"
for b in bash cp ls; do ln -s "$(command -v $b)" "$T/bin/$b"; done
SNIP='MNT=$1; if [ -n "$(find "$MNT/aem" -type l -print -quit)" ]; then echo "RESULT: refused (symlink found)"; exit 1; fi; echo "RESULT: check passed, would cp"'
echo "-- find available:";  bash -euo pipefail -c "$SNIP" _ "$T/mnt"; echo "rc=$?"
echo "-- find NOT available:"; PATH=$T/bin "$T/bin/bash" -euo pipefail -c "$SNIP" _ "$T/mnt"; echo "rc=$?"
echo "-- aem itself a symlink (find available):"; rm -rf "$T/mnt2"; mkdir -p "$T/mnt2"; ln -s /etc "$T/mnt2/aem"; bash -euo pipefail -c "$SNIP" _ "$T/mnt2"; echo "rc=$?"
echo "-- module-setup.sh installs find into the initrd?"; grep -nw find "$W/tree-pr-49/90anti-evil-maid/module-setup.sh" || echo "NO: find is not listed in 90anti-evil-maid/module-setup.sh"

echo "== 5. synctpms symlink check (base vs PR), real function"
for ref in gh-main pr-49; do
    T=$W/sync-$ref; rm -rf "$T"; mkdir -p "$T/stick" "$T/victim/tpms/keep" "$T/tpms/id1/aem"
    echo blob > "$T/tpms/id1/aem/secret.fre.sealed2"; echo precious > "$T/victim/tpms/keep/file"
    ln -s "$T/victim" "$T/stick/aem"
    ( shopt -s expand_aliases; . "$W/tree-$ref/sbin/anti-evil-maid-lib" 2>/dev/null; alias message=echo
      TPMS_DIR=$T/tpms; synctpms aem "$T/stick" >/dev/null 2>&1; echo "$ref synctpms rc=$?" )
    [ -e "$T/victim/tpms/keep/file" ] && echo "$ref: victim dir untouched" || echo "$ref: VICTIM DIR CONTENT DELETED/REPLACED via aem symlink: $(cd "$T/victim" && find . -type f | tr '\n' ' ')"
done

echo "== 6. freshness slot glob (base vs PR), real assignslottosuffix"
for ref in gh-main pr-49; do
    T=$W/slot-$ref; rm -rf "$T"; mkdir -p "$T"
    ( shopt -s expand_aliases; . "$W/tree-$ref/sbin/anti-evil-maid-lib" 2>/dev/null; alias message=echo
      AEM_DIR=$T
      for s in "" .a .b .c; do assignslottosuffix "$s"; done
      for s in "" .a .b .c; do printf '%s suffix=%-3q slot=%s\n' "$ref" "$s" "$(suffixtoslot "$s")"; done
      # upgrade case: two media that both got slot 0 from the old code, then a third is added
      rm -rf "$T"/*; mkdir -p "$T/aem" "$T/aem.a"; echo 0 > "$T/aem/tpm-freshness-slot"; echo 0 > "$T/aem.a/tpm-freshness-slot"
      assignslottosuffix .new; echo "$ref legacy-collision then new media -> slot $(suffixtoslot .new)"
      # all 8 used
      rm -rf "$T"/*; for i in 0 1 2 3 4 5 6 7; do mkdir -p "$T/aem.$i"; echo $i > "$T/aem.$i/tpm-freshness-slot"; done
      assignslottosuffix .ninth >/dev/null; echo "$ref ninth media rc=$? (1 = correctly refused)"
    )
done
echo "== done"
