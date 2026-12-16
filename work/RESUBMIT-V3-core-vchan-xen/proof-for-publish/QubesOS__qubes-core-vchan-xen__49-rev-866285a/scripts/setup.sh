#!/bin/bash
# Lab setup on a Qubes OS 4.3.2 dom0 for QubesOS/qubes-core-vchan-xen#49:
# three VM kernel dirs derived from 6.18.64-1.fc41, four template clones with the
# test library builds, a peer qube, and a qrexec policy limited to @tag:rv3v49.
set -euo pipefail
D=/root/e2e/RV3V49
S=$D/stage
L=$D/logs
mkdir -p "$L"
exec > >(tee "$L/setup.log") 2>&1
echo "== setup start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"
echo "$(date -u +%FT%TZ) RESUBMIT-V3-core-vchan-xen START: VM kernel dirs 6.18.64-1.fc41-rv3*, throwaway templates and qubes rv3v49-*, policy file /etc/qubes/policy.d/20-rv3v49.policy; dom0 qubes-libvchan-xen is swapped later under LOCK (boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log

K=/var/lib/qubes/vm-kernels
SRC=6.18.64-1.fc41
mk_kernel() {
  local name=$1 ioctl=$2 restricted=$3
  rm -rf "${K:?}/$name"
  cp -a "$K/$SRC" "$K/$name"
  if [ "$restricted" = yes ]; then
    sed -i 's/ xen_privcmd\.unrestricted//; s/$/ systemd.journald.forward_to_console=1/' "$K/$name/default-kernelopts-common.txt"
  fi
  if [ "$ioctl" = yes ]; then
    m=$(mktemp -d)
    mount -o loop "$K/$name/modules.img" "$m"
    f=$(find "$m" -name 'xen-evtchn.ko*' | head -1)
    echo "replacing $f (stock sha256 $(sha256sum "$f" | cut -c1-16), attributes $(lsattr "$f" | cut -d' ' -f1))"
    chattr -i "$f"
    cp "$S/xen-evtchn.ko" "${f%.ko*}.ko"
    [ "$f" = "${f%.ko*}.ko" ] || rm -f "$f"
    sha256sum "${f%.ko*}.ko"
    umount "$m"; rmdir "$m"
  fi
  echo "kernel $name: $(cat "$K/$name/default-kernelopts-common.txt")"
}
mk_kernel "$SRC-rv3ioctl" yes no
mk_kernel "$SRC-rv3ioctl-r" yes yes
mk_kernel "$SRC-rv3-r" no yes

cat > /etc/qubes/policy.d/20-rv3v49.policy <<'EOF'
test.V49Hold * @tag:rv3v49 @tag:rv3v49 allow
test.V49Count * @tag:rv3v49 @tag:rv3v49 allow
qubes.Filecopy * @tag:rv3v49 @tag:rv3v49 allow
EOF

mk_tpl() {
  local name=$1 rpmfile=$2
  echo "--- template $name with $rpmfile"
  qvm-check -q "$name" 2>/dev/null && { qvm-kill "$name" 2>/dev/null || true; qvm-remove -f "$name"; }
  qvm-clone -q fedora-44-xfce "$name"
  qvm-prefs -s "$name" netvm ""
  qvm-prefs -s "$name" qrexec_timeout 300
  qvm-tags "$name" add rv3v49
  qvm-start -q "$name"
  qvm-run -q -u root --pass-io "$name" "cat > /root/$rpmfile" < "$S/$rpmfile"
  qvm-run -q -u root --pass-io "$name" 'cat > /usr/bin/vchan-wait-test && chmod 755 /usr/bin/vchan-wait-test' < "$S/vchan-wait-test"
  qvm-run -q -u root --pass-io "$name" "set -e
    echo before: \$(rpm -q qubes-libvchan-xen)
    rpm -Uvh --oldpackage --nodeps /root/$rpmfile
    echo after: \$(rpm -q qubes-libvchan-xen)
    rpm -V qubes-libvchan-xen && echo 'rpm -V clean'
    sha256sum /usr/lib64/libvchan-xen.so.1 /usr/bin/vchan-wait-test
    sync"
  qvm-shutdown --wait --timeout 120 "$name"
}
mk_tpl rv3v49-tbase qubes-libvchan-xen-4.2.8-1.fc44.rv3base.x86_64.rpm
mk_tpl rv3v49-tpr qubes-libvchan-xen-4.2.8-1.fc44.rv3pr.x86_64.rpm
mk_tpl rv3v49-tprrfc qubes-libvchan-xen-4.2.8-1.fc44.rv3prrfc.x86_64.rpm
mk_tpl rv3v49-trev qubes-libvchan-xen-4.2.8-1.fc44.rv3rev.x86_64.rpm

echo "--- peer qube rv3v49-peer (stock fedora-44-xfce)"
qvm-check -q rv3v49-peer 2>/dev/null && { qvm-kill rv3v49-peer 2>/dev/null || true; qvm-remove -f rv3v49-peer; }
qvm-create -q -C AppVM -t fedora-44-xfce -l red --prop netvm= --prop memory=400 --prop maxmem=800 --prop vcpus=1 --prop qrexec_timeout=300 rv3v49-peer
qvm-tags rv3v49-peer add rv3v49
qvm-start -q rv3v49-peer
qvm-run -q -u root --pass-io rv3v49-peer 'mkdir -p /usr/local/etc/qubes-rpc
  printf "#!/bin/sh\nsleep 40\necho done\n" > /usr/local/etc/qubes-rpc/test.V49Hold
  printf "#!/bin/sh\nwc -c\n" > /usr/local/etc/qubes-rpc/test.V49Count
  chmod +x /usr/local/etc/qubes-rpc/test.V49Hold /usr/local/etc/qubes-rpc/test.V49Count; sync'
qvm-shutdown --wait --timeout 120 rv3v49-peer
echo "SETUP_DONE $(date -u +%FT%TZ)"
