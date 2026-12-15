cat > /root/u25/plant-u25data-vol.sh <<'PLANTEOF'
mkdir -p /root/u25/blobs
echo 'H4sIAHAJHmsC/+3Y3W4bxR4AcIrQkdgbEBfneuQKCRCb7q6Txo0EUlpCCcT9SprQospynU3q1rFdr50mIM6rnJtzd96Bd+CCN+ABeARm7YQC5UtIRzqI389aeWb26z//2Vlp56WX+DvbWr+6sXXzxsaFs/o36+m/Q92+2y5CluXjrHrYe/Lp7s2n96+On1y7U21ls0/uPZ0NP/x8895K+yQe+srizNd/+0bnu7977Rd3vxy3C4YDAADgf+arN779Z5h/7J18trL+5iS78c77F37pe+0fi7/+2dfef/7b+Vr2/vpmxcp+d9oNXyT9/fBeaDyejW/utdPrrWdV+tFpdpq2rxafpJt7nz5Lb7c+nqY3xtn9g6yRVOXT4SiekCcHo8lRd1qfOzg+KuKeaXc6q2L9s8adje3N+xvrV7c2Gu+GWFv/oP7fu7O5s9F4kBwMuofz4x4k5cm0HE47Vf/zMja08itFctQ96QyOYy2bF8dnxXLarePt9EbjflnN25Lxo9Oq3+sOOsejwewotn4R246zH/q0WMNI60WMtF7FSOtljLRex0jrhYx0sZLRSPbL436vDqBxKRYvDUajcbOR/LhD61tbN6+t78x79JMOxOPPo8+bebZaJOOyE0+c1IkpsuVWXe+NZsO6nq8kX8ZfEreL4Xo5LCfdabkfHp4uJuJxOan6o2EolrLmUn75reLt8FaRFUWaraR56+21sD0bhg/KXrxTyIq1leZaLMQDLidJbzSsE1kH1diJSQ0fLgZnd56YcH0ymo0byfkN6tGLkVe9SX88XTQ09ib9aRkOJqOjcHzYm5QxspCm8boH/cOwSFB1aVaVnbPyQX9QvpeF88foeeKWYubm58cLdx6NqvkT0h+n+WqRNvN0eTltZY1XL4at/nB2En62I6wuZUtZmmdFnnafVeFiUfyrWF7Klpfy9O7DmMVZ2G7fCrfubGy0b+2EvZi9OiGhCPnyWrNYy1vh7s61eVLCSety5/Ly81im/aP5MK1eWc2bWfNKMwbx6xk1/397/hfm/5+e/4PR4Qthj0aDR/vPQy/z7V51O312rfUondzt3kv7e63H6Ulxu5lm7e3NtHp67+Pd9s+S/uM0x8Lu5vbmCwH/+nT4/VkbB//wqB6vHzqUnDflMfJ5tzuLIZ0P0Nnonh9dJMn0dDzPczWNr55yv46/LvzkgvOWebRJI45m7EmWPJgn7sv/9zfn4PiPvznT7jCk9+M2DOeDn26FVvv8leo9CgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC/4HhT/GHAAACAA' | base64 -d | gunzip > /root/u25/blobs/pv-u25data.img
echo "## plant pv-u25data.img into e2e-u25-vol:volatile (/dev/xvdc) at $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
sha256sum /root/u25/blobs/pv-u25data.img
timeout 300 qvm-run -p -u root e2e-u25-vol 'cat > /tmp/pv-u25data.img' < /root/u25/blobs/pv-u25data.img
timeout 300 qvm-run -p -u root e2e-u25-vol 'swapoff -a; dd if=/tmp/pv-u25data.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo WROTE pv-u25data.img /dev/xvdc; head -c 2097152 /dev/xvdc | sha256sum'
echo "plant rc=$?"

PLANTEOF
set -u
echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
D=/dev/sdc
teardown() {
  for q in e2e-u25-lvmq e2e-u25-lvmq2; do qvm-check -q $q 2>/dev/null && { qvm-kill $q 2>/dev/null; qvm-remove -f $q 2>&1 | tail -1; }; done
  qvm-pool remove u25lvm 2>/dev/null
  vgremove -ff -y --select vg_uuid=$(vgs --noheadings -o vg_uuid,pv_name 2>/dev/null | awk '/u25data-luks/{print $1}') 2>&1 | tail -1
  cryptsetup close u25data-luks 2>/dev/null
  wipefs -a -q $D; rm -f /etc/lvm/devices/system.devices
}
setup_pool() {
  echo -n qubeslab | cryptsetup -q luksFormat --type luks2 $D - && echo -n qubeslab | cryptsetup open $D u25data-luks --key-file -
  pvcreate /dev/mapper/u25data-luks 2>&1 | grep -v -E 'WARNING: (Not using|PV .* prefers)'
  vgcreate u25data /dev/mapper/u25data-luks 2>&1 | grep -v -E 'WARNING: (Not using|PV .* prefers)'
  lvcreate -T -n poolhd0 -l 90%FREE u25data 2>&1 | grep -v -E 'WARNING' | tail -1
  echo "devices file after setup: $(ls /etc/lvm/devices/system.devices 2>&1)"; grep -v '^#' /etc/lvm/devices/system.devices 2>/dev/null
  qvm-pool add u25lvm lvm_thin -o volume_group=u25data -o thin_pool=poolhd0 2>&1
  qvm-create --class AppVM --template fedora-44-xfce --label green -P u25lvm --prop netvm="" --prop memory=500 --prop maxmem=800 e2e-u25-lvmq 2>&1
}
collide_and_try() {
  timeout 300 qvm-start --skip-if-running e2e-u25-vol 2>&1
  bash /root/u25/plant-u25data-vol.sh 2>&1 | grep -E 'WROTE|plant rc'
  echo "pvs: $(pvs --nohints -o pv_name,vg_name --noheadings 2>&1 | grep -v -E 'WARNING: (Not using|PV .* prefers)' | tr -s ' ' | paste -sd';')"
  timeout 400 qvm-start e2e-u25-lvmq 2>&1 | tail -2; echo "start in u25lvm with the colliding guest VG present: rc=${PIPESTATUS[0]}"
  qvm-shutdown --wait e2e-u25-lvmq 2>&1; qvm-kill e2e-u25-vol 2>/dev/null
}
echo "## cleanup of variant (a)"; qvm-kill e2e-u25-vol 2>/dev/null; teardown
echo "## variant (b): no VG from a qube is visible while the user sets up the disk"
qvm-shutdown --wait e2e-u25-pv e2e-u25-p2 2>/dev/null; qvm-kill e2e-u25-pv e2e-u25-p2 2>/dev/null
echo "visible VGs before setup: [$(vgs --noheadings -o vg_name 2>/dev/null | tr -d ' ' | paste -sd' ')]"
setup_pool
collide_and_try
echo "## cleanup of variant (b)"; teardown
echo "## variant (c): an empty devices file exists before setup (candidate fix), and a qube's VG is visible"
timeout 300 qvm-start e2e-u25-pv 2>&1 | tail -1; sleep 5
echo "visible VGs before setup: [$(vgs --noheadings -o vg_name 2>/dev/null | tr -d ' ' | paste -sd' ')]"
mkdir -p /etc/lvm/devices; : > /etc/lvm/devices/system.devices
echo "visible VGs with the empty devices file: [$(vgs --noheadings -o vg_name 2>/dev/null | tr -d ' ' | paste -sd' ')]"
setup_pool
collide_and_try
echo "## final state"; pvs --nohints -o pv_name,vg_name 2>&1 | grep -v -E 'WARNING: (Not using|PV .* prefers)'; ls -la /etc/lvm/devices/
