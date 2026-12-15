#!/bin/bash
set -euo pipefail
S=/root/e2e-pr49/stage
L=/root/e2e-pr49/logs
mkdir -p "$L"
exec > >(tee -a "$L/mktemplates.log") 2>&1

echo "== mktemplates resume2 $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "e2e-v49-trev was cut off mid-install by the previous session; recreating it from e2e-v49-tbase"

mk_tpl() {
  local name=$1 src=$2 rpmfile=$3
  echo "--- creating template $name from $src with $rpmfile"
  if qvm-check -q "$name" 2>/dev/null; then
    qvm-kill "$name" 2>/dev/null || true
    qvm-remove -f "$name"
  fi
  qvm-clone -q "$src" "$name"
  qvm-prefs -s "$name" memory 700
  qvm-prefs -s "$name" maxmem 1200
  qvm-prefs -s "$name" vcpus 2
  qvm-prefs -s "$name" qrexec_timeout 300
  qvm-prefs -s "$name" netvm ""
  qvm-tags "$name" add e2e-v49
  qvm-start -q "$name"
  qvm-run -q -u root --pass-io "$name" 'mkdir -p /root/v49stage'
  qvm-run -q -u root --pass-io "$name" "cat > /root/v49stage/$rpmfile" < "$S/$rpmfile"
  qvm-run -q -u root --pass-io "$name" 'bash -s' <<EOF
set -e
echo "before: \$(rpm -q qubes-libvchan-xen)"
rpm -Uvh --oldpackage /root/v49stage/$rpmfile
echo "after: \$(rpm -q qubes-libvchan-xen)"
rpm -V qubes-libvchan-xen && echo "rpm -V clean"
sha256sum /usr/lib64/libvchan-xen.so.1 /usr/bin/vchan-wait-test
sync
EOF
  qvm-shutdown --wait --timeout 120 "$name"
  echo "--- template $name ready"
}

mk_tpl e2e-v49-trev e2e-v49-tbase qubes-libvchan-xen-4.2.8-1.fc44.v49rev.x86_64.rpm

echo "--- library in each arm template (checked from dom0 without starting them)"
for t in e2e-v49-tbase e2e-v49-tpr e2e-v49-trev; do
  echo "$t: $(qvm-features "$t" 2>/dev/null | grep -c . ) features; tags=$(qvm-tags "$t" | tr '\n' ' ')"
done

echo "--- creating peer qube e2e-v49-peer"
if qvm-check -q e2e-v49-peer 2>/dev/null; then
  qvm-kill e2e-v49-peer 2>/dev/null || true
  qvm-remove -f e2e-v49-peer
fi
qvm-create -q -C AppVM -t fedora-44-xfce -l red --prop netvm= --prop memory=500 --prop maxmem=900 --prop vcpus=2 --prop qrexec_timeout=300 e2e-v49-peer
qvm-tags e2e-v49-peer add e2e-v49
qvm-start -q e2e-v49-peer
qvm-run -q -u root --pass-io e2e-v49-peer 'bash -s' <<'EOF'
set -e
mkdir -p /usr/local/etc/qubes-rpc
printf "#!/bin/sh\nsleep 40\necho done\n" > /usr/local/etc/qubes-rpc/test.V49Hold
printf "#!/bin/sh\nwc -c\n" > /usr/local/etc/qubes-rpc/test.V49Count
chmod +x /usr/local/etc/qubes-rpc/test.V49Hold /usr/local/etc/qubes-rpc/test.V49Count
echo "peer libvchan: $(rpm -q qubes-libvchan-xen)"
sync
EOF
qvm-shutdown --wait --timeout 120 e2e-v49-peer
echo "MKTEMPLATES_DONE $(date -u +%FT%TZ)"
