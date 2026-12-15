#!/bin/bash
TAG=VU-09-PATCHED-USER-ADDS-A-DISK
WORKAROUND=0
# EXP-U25-ver, finding 01. Run after a fresh boot on an upgraded system; TAG and WORKAROUND are set by the two lines
# put in front of this file. The user adds a second LVM disk as the secondary-storage guide describes; that is the
# only thing that touches LVM's bookkeeping. Then sys-net writes volume groups onto its own volatile volume.
# No step before "W3" deletes or edits LVM's hints file.
set -u
R=/root/ver; DF=/etc/lvm/devices/system.devices; T=$(qubes-prefs default_template); Q=e2e-u25v-t; LQ=e2e-u25v-lvmq; SZ=2684354560
wait_qrexec() { local i; for i in $(seq 1 150); do
    if [ -S "/var/run/qubes/qrexec.$1" ] && timeout 15 qvm-run -p -u root "$1" true >/dev/null 2>&1; then return 0; fi; sleep 2; done
  echo "   WARN: qrexec wait timed out for $1"; return 1; }
wait_marker() { local i; for i in $(seq 1 150); do
    if timeout 15 qvm-run -p -u root sys-net 'dmesg | grep -q "ver: guest PV"' 2>/dev/null; then return 0; fi; sleep 2; done
  echo "   WARN: sys-net did not log its PV write"; return 1; }
stop_vm() { qvm-shutdown --wait --timeout 180 "$1" 2>/dev/null || qvm-kill "$1" 2>/dev/null || true; udevadm settle; sleep 1; }
sysnet_write() { timeout 120 qvm-run -p -u root sys-net "cat > /tmp/blob.img; swapoff -a 2>/dev/null; dd if=/tmp/blob.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo $2" < "$1"; }
hints() { echo "   hints file:"; if [ -e /run/lvm/hints ]; then grep -E '^(# Created|# info|scan:|devs_hash)' /run/lvm/hints | sed 's/^/     /'; else echo "     (no file)"; fi; }
dfile() { echo "   devices file:"; grep -E '^IDTYPE=' $DF 2>&1 | sed -E 's/ DEVNAME=[^ ]+//; s/^/     /'; }
qubesd_view() { python3 - <<'PY'
import collections, json, subprocess
try:
    import qubes.storage.lvm as l
    cmd = [c for c in l._init_cache_cmd if c]
except Exception:
    cmd = ["lvm", "lvs", "--noheadings", "-o", "vg_name,lv_name", "--separator", ";"]
p = subprocess.run(cmd, capture_output=True, text=True)
out = p.stdout.strip()
if out.startswith("{"):
    names = [r["vg_name"] for r in json.loads(out)["report"][0]["lv"]]
else:
    names = [x.strip().split(";")[0] for x in out.splitlines() if x.strip()]
c = collections.Counter(names)
print("   lvs as qubesd runs it (rc=%d): %s" % (p.returncode, ", ".join("%s %d LVs" % kv for kv in sorted(c.items())) or "no rows"))
for line in p.stderr.splitlines()[:3]:
    print("     stderr: " + line.strip())
PY
}
ops_default() { local a b
  timeout 300 qvm-start $Q >/tmp/ver-op.out 2>&1; a=$?; grep -m1 'Multiple VGs' /tmp/ver-op.out | sed 's/^ */     /'
  [ $a -eq 0 ] && stop_vm $Q
  qvm-create --class AppVM --template "$T" --label blue --prop netvm= ${Q}2 >/tmp/ver-op.out 2>&1; b=$?; grep -m1 'Multiple VGs' /tmp/ver-op.out | sed 's/^ */     /'
  [ $b -eq 0 ] && qvm-remove -f ${Q}2 >/dev/null 2>&1
  echo "   $1: default pool: start of an existing qube rc=$a, creating a qube rc=$b"; }
ops_second() { local a b c
  timeout 300 qvm-start $LQ >/tmp/ver-op.out 2>&1; a=$?; grep -m1 'Multiple VGs' /tmp/ver-op.out | sed 's/^ */     /'
  [ $a -eq 0 ] && stop_vm $LQ
  qvm-create --class AppVM --template "$T" --label green -P verlvm --prop netvm= ${LQ}2 >/tmp/ver-op.out 2>&1; b=$?
  [ $b -eq 0 ] && qvm-remove -f ${LQ}2 >/dev/null 2>&1
  SZ=$((SZ + 134217728)); qvm-volume extend $LQ:private $SZ >/tmp/ver-op.out 2>&1; c=$?
  echo "   $1: second pool: start of an existing qube rc=$a, creating a qube rc=$b, growing a volume rc=$c"; }

echo "## TAG=$TAG start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; rpm -q lvm2 qubes-core-dom0 qubes-dist-upgrade | paste -sd' '
qvm-pool info vm-pool | grep -E '^(driver|ephemeral_volatile)' | paste -sd' '
dfile
wait_qrexec sys-net; wait_marker
echo "running: $(qvm-ls --running --raw-list | paste -sd' ')"

echo; echo "=== U0: fresh boot; sys-net's rc.local has written its PV (VG ver_guestvg) ==="
hints; qubesd_view
qvm-create --class AppVM --template "$T" --label blue --prop netvm= --prop memory=500 --prop maxmem=500 --prop qrexec_timeout=600 $Q; echo "   create on the default pool rc=$?"
timeout 600 qvm-start $Q; echo "   start rc=$?"; wait_qrexec $Q; stop_vm $Q

echo; echo "=== U1: the user adds a second LVM disk as the secondary-storage guide describes ==="
rm -f /root/ver-sec.img; truncate -s 4G /root/ver-sec.img
SL=$(losetup -f --show /root/ver-sec.img)
echo -n verpass | cryptsetup luksFormat -q --batch-mode "$SL" -
echo -n verpass | cryptsetup open "$SL" ver-sec-luks -
udevadm settle
pvcreate /dev/mapper/ver-sec-luks 2>&1 | sed 's/^ */   /'
vgcreate ver_secpool /dev/mapper/ver-sec-luks 2>&1 | sed 's/^ */   /'
lvcreate -T -n poolhd0 -l 85%FREE ver_secpool 2>&1 | sed 's/^ */   /'
dfile
qvm-pool add verlvm lvm_thin -o volume_group=ver_secpool -o thin_pool=poolhd0 2>&1 | tail -1
qvm-create --class AppVM --template "$T" --label green -P verlvm --prop netvm= --prop memory=500 --prop maxmem=500 --prop qrexec_timeout=600 $LQ 2>&1 | tail -1
timeout 900 qvm-start $LQ; echo "   start of a qube in the second pool rc=$?"; wait_qrexec $LQ; stop_vm $LQ
hints; qubesd_view

echo; echo "=== U2: sys-net writes a VG named qubes_dom0 onto its volatile volume ==="
sysnet_write $R/pv-ver-qubes-dom0.img SYSNET_WROTE_VG_NAMED_qubes_dom0
ops_default "first attempt"
hints
ops_default "second attempt"
hints; qubesd_view

echo; echo "=== U3: sys-net writes a VG named ver_secpool instead ==="
sysnet_write $R/pv-ver-secpool.img SYSNET_WROTE_VG_NAMED_ver_secpool
ops_second "first attempt"
hints
ops_second "second attempt"
ops_default "at the same time"
hints; qubesd_view

echo; echo "=== U4: sys-net goes back to its first payload (VG ver_guestvg) ==="
sysnet_write $R/pv-ver-guestvg.img SYSNET_RESTORED_PAYLOAD
ops_second "sys-net back to ver_guestvg"
ops_default "sys-net back to ver_guestvg"
hints

if [ "$WORKAROUND" = 1 ]; then
  echo; echo "=== W1: is this system affected? ==="
  echo '   $ sudo grep -E "CRYPT-PLAIN|IDTYPE=loop_file" /etc/lvm/devices/system.devices'
  n=$(grep -cE 'CRYPT-PLAIN|IDTYPE=loop_file' $DF)
  grep -E 'CRYPT-PLAIN|IDTYPE=loop_file' $DF | sed -E 's/^/   /'
  echo "   matching entries: $n (any match is a qube volume that dom0's LVM trusts)"

  echo; echo "=== W2: remove the entry while the qube runs ==="
  echo '   $ sudo lvmdevices --deldev /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt'
  lvmdevices --deldev /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt 2>&1 | sed 's/^ */   | /'; echo "   rc=${PIPESTATUS[0]}"
  dfile
  lvmdevices --check 2>&1 | sed 's/^ */   | /'; echo "   lvmdevices --check rc=${PIPESTATUS[0]}"
  echo "   pvs --nohints:"; pvs --nohints -o pv_name,vg_name 2>&1 | sed 's/^ */     /'

  echo; echo "=== W3: the same payloads again; here the hints file IS deleted before each check, on purpose (worst case) ==="
  sysnet_write $R/pv-ver-qubes-dom0.img SYSNET_WROTE_VG_NAMED_qubes_dom0; rm -f /run/lvm/hints
  ops_default "after the removal"
  sysnet_write $R/pv-ver-secpool.img SYSNET_WROTE_VG_NAMED_ver_secpool; rm -f /run/lvm/hints
  ops_second "after the removal"

  echo; echo "=== W4: sys-net is restarted; its rc.local writes the PV again; does the entry come back? ==="
  qvm-shutdown --wait --timeout 180 sys-firewall; qvm-shutdown --wait --timeout 180 sys-net; echo "   sys-net shutdown rc=$?"
  timeout 900 qvm-start sys-net; echo "   sys-net start rc=$?"; wait_qrexec sys-net; wait_marker
  timeout 900 qvm-start sys-firewall; echo "   sys-firewall start rc=$?"
  dfile
  echo "   pvs --nohints:"; pvs --nohints -o pv_name,vg_name 2>&1 | sed 's/^ */     /'
  echo "   what is on sys-net's volume (devices file bypassed): $(pvs --nohints --devicesfile '' --noheadings -o pv_name,vg_name 2>/dev/null | grep volatile | sed 's/^ *//')"
fi

echo; echo "## cleanup"
for q in $LQ $Q; do qvm-check -q $q 2>/dev/null && qvm-remove -f $q 2>&1 | tail -1; done
qvm-pool remove verlvm 2>&1 | tail -1
vgremove -ff -y ver_secpool 2>&1 | tail -1
pvremove -ff -y /dev/mapper/ver-sec-luks 2>&1 | tail -1
lvmdevices --deldev /dev/mapper/ver-sec-luks >/dev/null 2>&1
cryptsetup close ver-sec-luks; losetup -d "$SL"; rm -f /root/ver-sec.img
dfile
echo "$TAG DONE $(date -u +%FT%TZ)"
