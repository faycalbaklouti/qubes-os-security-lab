D=/root/e2e/w2c
PASS=$D/pass
DEST=e2e-w2c-dest; SRC=e2e-w2c-src; OK=e2e-w2c-ok; BIG=e2e-w2c-big
B=e2e-w2c-usb; F=e2e-w2c-fe
TPL=debian-13-xfce
ts() { date -u +%FT%T.%3NZ; }
hdr() {
  echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) xen=$(xl info xen_version) dom0_kernel=$(uname -r) dom0_KSM_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null)"
  rpm -q qubes-core-dom0 python3-qubesadmin qubes-core-admin-client
  sha256sum /usr/lib/python3.13/site-packages/qubes/backup.py /usr/share/qubes/templates/libvirt/xen.xml /usr/share/qubes/templates/libvirt/devices/block.xml
}
r() { echo "\$ $*"; "$@"; local rc=$?; echo "[exit $rc]"; return $rc; }
rt() { echo "\$ $*"; local s=$(date +%s.%N); "$@"; local rc=$?; echo "[exit $rc after $(echo "$(date +%s.%N) - $s" | bc | sed 's/^\./0./; s/\(\.[0-9]\).*/\1/') s]"; return $rc; }
inq() { echo "[$1]# $2"; timeout 120 qvm-run -p -u root "$1" "$2"; local rc=$?; echo "[exit $rc]"; return $rc; }
quiet() { "$@" >/dev/null 2>&1; }
state() { qvm-ls --raw-data --fields NAME,STATE "$@" | tr '\n' ' '; echo; }
running() { [ "$(qvm-ls --raw-data --fields STATE "$1" 2>/dev/null)" = Running ]; }
ensure() { for q in "$@"; do running $q || r qvm-start $q; done; }
others_transient() { qvm-ls --raw-data --fields NAME,STATE | grep -E "Transient|Halting" | grep -v "^e2e-w2c-"; }
