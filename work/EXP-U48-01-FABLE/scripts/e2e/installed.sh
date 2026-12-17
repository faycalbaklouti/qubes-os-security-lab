#!/bin/bash
# Installed-files runs; started as: flock /root/e2e/LOCK bash installed.sh
# Copies each arm's contrib/qubes/src over the installed fwupd-qubes-dom0 files, runs the real /usr/bin/qubes-fwupdmgr
# with dom0's real PKI and daemon, and restores the stock files and the updatevm pref on any exit.
set -uo pipefail
B=/root/e2e/u48f
VM=e2e-u48f-upd
SRC=/usr/share/qubes-fwupd/src
CACHE=/var/cache/fwupd/qubes
BOOT_ID=$(cat /proc/sys/kernel/random/boot_id)
swaplog() { echo "$(date -u +%FT%TZ) EXP-U48-01-FABLE $*" >> /root/e2e/SWAP.log; echo "SWAP.log: $*"; }

pref_before=$(qubes-prefs | grep -E '^updatevm ')
test ! -e "$CACHE" || { echo "refusing: $CACHE exists"; exit 1; }
test ! -e /boot/updates || { echo "refusing: /boot/updates exists"; exit 1; }
rm -rf "$B/orig"
mkdir -p "$B/orig"
cp -a "$SRC/." "$B/orig/"
(cd "$SRC" && sha256sum ./*.py) > "$B/orig.sha256"
echo "stock files: $(rpm -q fwupd-qubes-dom0), $(sha256sum "$SRC/fwupd_receive_updates.py" | cut -c1-16) fwupd_receive_updates.py"

restore() {
  echo
  echo "=== restore"
  cp -a "$B/orig/." "$SRC/"
  qubes-prefs --default updatevm
  rm -rf "$CACHE" /boot/updates
  echo "updatevm pref before: [$pref_before]"
  echo "updatevm pref after:  [$(qubes-prefs | grep -E '^updatevm ')]"
  (cd "$SRC" && sha256sum -c "$B/orig.sha256")
  rpm -V fwupd-qubes-dom0
  echo "rpm -V fwupd-qubes-dom0 exit=$?"
  swaplog "SWAP END: stock $SRC restored (sha256 -c and rpm -V fwupd-qubes-dom0 clean in the lane log), updatevm pref back to default, $CACHE removed (boot_id $BOOT_ID)"
}
trap restore EXIT
swaplog "SWAP START: upstream fwupd contrib/qubes/src (2.1.10, main, patched branch, fix reverted) copied over $SRC of $(rpm -q fwupd-qubes-dom0) for qubes-fwupdmgr runs, updatevm pref set to throwaway $VM, originals in $B/orig; holding LOCK (boot_id $BOOT_ID, KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a))"
qubes-prefs updatevm "$VM"

run() {
  local arm=$1 case=$2
  shift 2
  echo
  echo "=== installed arm=$arm case=$case: qubes-fwupdmgr $*"
  cp "$B/bundle/arms/$arm/src/"*.py "$SRC/"
  echo "installed now: $(sha256sum "$SRC/fwupd_receive_updates.py" | cut -c1-16) fwupd_receive_updates.py, $(sha256sum "$SRC/qubes_fwupd_update.py" | cut -c1-16) qubes_fwupd_update.py"
  qvm-run -q -p -u root "$VM" "bash /srv/vm-case.sh $case $arm" < /dev/null
  rm -rf "$CACHE"
  PYTHONDONTWRITEBYTECODE=1 timeout 600 /usr/bin/qubes-fwupdmgr "$@" < /dev/null > "$B/run.out" 2>&1
  local rc=$?
  sed -e 's/\x1b\[[0-9;]*m//g' -e '/^\s*[0-9]\+ \+[0-9.]\+[kMG]\? /d' "$B/run.out" | grep -v -E '^\s*% Total|^\s*Dload' | tail -n 30
  echo "exit=$rc"
  local found=0
  for f in "$CACHE"/metadata/*; do
    [ -e "$f" ] || continue
    found=1
    echo "TRUSTED $(sha256sum "$f" | cut -c1-16) $f"
  done
  [ "$found" = 1 ] || echo "TRUSTED none (nothing in $CACHE/metadata)"
}

run v2110 F1 update-heads --device=x230
run main F1 update-heads --device=x230
run patched F1 update-heads --device=x230
run reverted F1 update-heads --device=x230
run main LVFS update-heads --device=x230
run patched LVFS update-heads --device=x230
run main LVFS update-heads --device=x230 --ignore-postquantum
run patched LVFS update-heads --device=x230 --ignore-postquantum
run main LVFS refresh
run patched LVFS refresh
run main LVFS refresh --ignore-postquantum
run patched LVFS refresh --ignore-postquantum
