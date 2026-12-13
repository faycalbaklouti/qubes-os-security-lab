#!/bin/bash
# EXP-U25-ver, finding 01. A system upgraded from R4.2.4 with the official qubes-dist-upgrade 4.2.5-1 (stock arm),
# right after a boot. Nothing in this script deletes or edits LVM's hints file (/run/lvm/hints). It only does what a
# user does (create and start qubes, restart sys-net) and what a compromised sys-net can do (write to its own
# volatile volume), and shows when the lvm commands that qubesd runs start to read sys-net's volume.
set -u
R=/root/ver; DF=/etc/lvm/devices/system.devices; T=$(qubes-prefs default_template); Q=e2e-u25v-t
wait_qrexec() { local i; for i in $(seq 1 150); do
    if [ -S "/var/run/qubes/qrexec.$1" ] && timeout 15 qvm-run -p -u root "$1" true >/dev/null 2>&1; then return 0; fi; sleep 2; done
  echo "   WARN: qrexec wait timed out for $1"; return 1; }
wait_marker() { local i; for i in $(seq 1 150); do
    if timeout 15 qvm-run -p -u root sys-net 'dmesg | grep -q "ver: guest PV"' 2>/dev/null; then return 0; fi; sleep 2; done
  echo "   WARN: sys-net did not log its PV write"; return 1; }
stop_vm() { qvm-shutdown --wait --timeout 180 "$1" 2>/dev/null || qvm-kill "$1" 2>/dev/null || true; udevadm settle; sleep 1; }
sysnet_write() { timeout 120 qvm-run -p -u root sys-net "cat > /tmp/blob.img; swapoff -a 2>/dev/null; dd if=/tmp/blob.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo $2" < "$1"; }
hints() { echo "   hints file:"; if [ -e /run/lvm/hints ]; then grep -E '^(# Created|# info|scan:|devs_hash)' /run/lvm/hints | sed 's/^/     /'; else echo "     (no file)"; fi; }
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
ops() { local a b
  timeout 300 qvm-start $Q >/tmp/ver-op.out 2>&1; a=$?; grep -m1 'Multiple VGs' /tmp/ver-op.out | sed 's/^ */     /'
  [ $a -eq 0 ] && stop_vm $Q
  qvm-create --class AppVM --template "$T" --label blue --prop netvm= ${Q}2 >/tmp/ver-op.out 2>&1; b=$?; grep -m1 'Multiple VGs' /tmp/ver-op.out | sed 's/^ */     /'
  [ $b -eq 0 ] && qvm-remove -f ${Q}2 >/dev/null 2>&1
  echo "   $1: start of an existing qube rc=$a, creating a qube rc=$b"; }

echo "## TAG=VU-08-STOCK-NORMAL-USE start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; rpm -q lvm2 qubes-core-dom0 qubes-dist-upgrade | paste -sd' '
python3 -c 'import qubes.storage.lvm as l; print("qubesd lists volumes with:", " ".join(l._init_cache_cmd))' 2>&1 | tail -1
echo "devices file:"; grep -E '^IDTYPE=' $DF | sed -E 's/ DEVNAME=[^ ]+//; s/^/   /'
wait_qrexec sys-net; wait_marker
echo "running: $(qvm-ls --running --raw-list | paste -sd' ')"

echo; echo "=== N0: fresh boot; sys-net's rc.local has written its PV (VG ver_guestvg) ==="
hints; qubesd_view
echo "   lvs --nohints lists outside qubes_dom0: $(lvm lvs --nohints --noheadings -o vg_name,lv_name 2>/dev/null | awk '$1!="qubes_dom0"{print $1"/"$2}' | paste -sd' ')"

echo; echo "=== N1: normal use: create and start a qube on the default pool ==="
qvm-create --class AppVM --template "$T" --label blue --prop netvm= --prop memory=500 --prop maxmem=500 --prop qrexec_timeout=600 $Q; echo "   create rc=$?"
timeout 600 qvm-start $Q; echo "   start rc=$?"; wait_qrexec $Q; stop_vm $Q
hints; qubesd_view

echo; echo "=== N2: sys-net writes a VG named qubes_dom0 onto its volatile volume ==="
sysnet_write $R/pv-ver-qubes-dom0.img SYSNET_WROTE_VG_NAMED_qubes_dom0
ops "hints untouched since boot"
hints; qubesd_view

echo; echo "=== N3: sys-firewall and sys-net are shut down and started again (a routine action) ==="
qvm-shutdown --wait --timeout 180 sys-firewall; echo "   sys-firewall shutdown rc=$?"
qvm-shutdown --wait --timeout 180 sys-net; echo "   sys-net shutdown rc=$?"
hints
timeout 900 qvm-start sys-net; echo "   sys-net start rc=$?"; wait_qrexec sys-net; wait_marker
echo "   sys-net is up and its rc.local wrote the PV again: $(timeout 30 qvm-run -p -u root sys-net 'dmesg | grep "ver: guest PV" | tail -1' 2>/dev/null)"
hints
timeout 900 qvm-start sys-firewall; echo "   sys-firewall start rc=$?"
hints; qubesd_view

echo; echo "=== N4: after that restart, sys-net writes the VG named qubes_dom0 again ==="
sysnet_write $R/pv-ver-qubes-dom0.img SYSNET_WROTE_VG_NAMED_qubes_dom0
ops "after the restart, first attempt"
hints
ops "after the restart, second attempt"
hints; qubesd_view

echo; echo "=== N5: sys-net goes back to its first payload (VG ver_guestvg) ==="
sysnet_write $R/pv-ver-guestvg.img SYSNET_RESTORED_PAYLOAD
ops "sys-net back to ver_guestvg"
hints

echo; echo "## cleanup"
qvm-remove -f $Q 2>&1 | tail -1
echo "running: $(qvm-ls --running --raw-list | paste -sd' ')"
echo "VU-08 DONE $(date -u +%FT%TZ)"
