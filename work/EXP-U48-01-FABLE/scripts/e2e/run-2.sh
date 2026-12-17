#!/bin/bash
# dom0 driver, second pass: harness runs with the archive-download flag added, and the exported .p7b of the genuine
# LVFS metadata (.xz for update-heads, .zst for the lvfs remote) checked with the exact openssl command of the fix.
set -uo pipefail
B=/root/e2e/u48f
VM=e2e-u48f-upd
LOG=$B/logs
swaplog() { echo "$(date -u +%FT%TZ) EXP-U48-01-FABLE $*" >> /root/e2e/SWAP.log; }
cleanup() {
  qvm-shutdown --wait --timeout 120 "$VM" > /dev/null 2>&1 || qvm-kill "$VM" > /dev/null 2>&1 || true
  qvm-remove -f "$VM" > /dev/null 2>&1 || true
  rm -rf "$B/scratch" "$B/p7b"
  echo "throwaway qubes left: $(qvm-ls --raw-list | grep -c '^e2e-u48f-' || true)"
  swaplog "END (second pass): throwaway qube $VM removed ($(qvm-ls --raw-list | grep -c '^e2e-u48f-' || true) left), no dom0 package or pref changed (boot_id $(cat /proc/sys/kernel/random/boot_id))"
}
trap cleanup EXIT
swaplog "START (second pass): throwaway qube $VM (fedora-44-xfce, no netvm) for harness runs and .p7b checks; no dom0 files or prefs changed (boot_id $(cat /proc/sys/kernel/random/boot_id))"

qvm-create --class AppVM --template fedora-44-xfce --label red "$VM" > /dev/null
qvm-prefs "$VM" netvm ''
qvm-prefs "$VM" maxmem 2000
qvm-start "$VM" > /dev/null
qvm-run -q -p -u root "$VM" 'mkdir -p /srv/standin /srv/arms' < /dev/null
qvm-run -q -p -u root "$VM" 'tar -x -C /srv/standin' < "$B/art/standin.tar"
tar -C "$B/bundle/arms" -cf - . | qvm-run -q -p -u root "$VM" 'tar -x -C /srv/arms'
qvm-run -q -p -u root "$VM" 'cat > /srv/vm-case.sh' < "$B/bundle/e2e/vm-case.sh"

: > "$LOG/05-harness.txt"
harness() {
  local arm=$1 case=$2 pki=${3:-}
  qvm-run -q -p -u root "$VM" "bash /srv/vm-case.sh $case $arm" < /dev/null 2>&1 | grep -v '^curl: (7)' >> "$LOG/05-harness.txt"
  PYTHONDONTWRITEBYTECODE=1 timeout 600 python3 "$B/bundle/e2e/harness.py" "$arm" "$case" "$B/bundle/arms/$arm/src" \
    "$B/scratch/$arm-$case" "$VM" $pki < /dev/null 2>&1 | sed -e 's/\x1b\[[0-9;]*m//g' > "$B/h.out"
  grep -v -E '^\s*% Total|^\s*Dload|^\s*[0-9]+ +[0-9.]+[kMG]? ' "$B/h.out" >> "$LOG/05-harness.txt"
  echo >> "$LOG/05-harness.txt"
}
harness v2110 F1 real-pki
harness main F1 real-pki
harness patched F1 real-pki
harness reverted F1 real-pki
harness main G
harness patched G
harness reverted G

{
  echo "== exported .p7b of the genuine LVFS metadata (UpdateVM side: upstream VM scripts of the patched arm)"
  qvm-run -q -p -u root "$VM" 'bash /srv/vm-case.sh LVFS patched' < /dev/null 2>&1 | grep -v '^curl: (7)'
  for url in https://fwupd.org/downloads/firmware.xml.xz https://cdn.fwupd.org/downloads/firmware.xml.zst; do
    name=$(basename "$url")
    echo
    echo "--- $url"
    qvm-run -q -p "$VM" "/usr/libexec/qubes-fwupd/fwupd_download_updates.py --metadata --url=$url" < /dev/null > /dev/null 2>&1
    echo "download exit=$?"
    qvm-run -q -p "$VM" "cd /home/user/.cache/fwupd/metadata && ls -l $name $name.jcat $name.p7b && openssl pkcs7 -in $name.p7b -print_certs -noout | grep -E '^(subject|issuer)'" < /dev/null 2>&1
    mkdir -p "$B/p7b"
    rm -f "$B/p7b/$name" "$B/p7b/$name.p7b"
    qvm-run -q -p "$VM" "cat -- /home/user/.cache/fwupd/metadata/$name" < /dev/null > "$B/p7b/$name"
    qvm-run -q -p "$VM" "cat -- /home/user/.cache/fwupd/metadata/$name.p7b" < /dev/null > "$B/p7b/$name.p7b"
    echo "dom0: \$ openssl cms -verify -inform PEM -in $name.p7b -content $name -out $name.verified -binary -CAfile /etc/pki/fwupd-metadata/LVFS-CA.pem -no-CApath -no-CAstore -purpose codesign"
    (cd "$B/p7b" && openssl cms -verify -inform PEM -in "$name.p7b" -content "$name" -out "$name.verified" -binary \
      -CAfile /etc/pki/fwupd-metadata/LVFS-CA.pem -no-CApath -no-CAstore -purpose codesign; echo "exit=$?"; cmp "$name" "$name.verified" && echo "output matches the metadata file")
  done
} > "$LOG/06-exported-p7b.txt" 2>&1
echo RUN2_DONE
