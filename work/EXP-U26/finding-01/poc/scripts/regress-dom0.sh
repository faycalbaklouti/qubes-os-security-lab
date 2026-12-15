set -u
D=/root/completion-20261212/EXP-U26
TAG=${1:-run}
echo "== [$TAG] lab dom0 hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
rpm -q xen-hypervisor
xl info | grep -E 'xen_version|xen_extra|xen_commandline|cc_compile_date'
xl dmesg | grep -i -E 'xenoprof' || echo "(no xenoprof line in xl dmesg)"
grep -E '^\s*multiboot2? .*xen' /boot/grub2/grub.cfg 2>/dev/null | head -2
sha256sum /boot/xen-4.19.6*.gz 2>/dev/null

run_one() {
  local name=$1 type=$2 kernel=$3 extra=${4:-}
  local vcpus=$(grep -ohE '^vcpus=[0-9]+' $kernel.cfg 2>/dev/null | cut -d= -f2)
  cat > $D/r-$name.cfg << CFG
name = "$name"
type = "$type"
vcpus = ${vcpus:-1}
memory = 64
kernel = "$kernel"
extra = "$extra"
on_reboot = "destroy"
on_poweroff = "destroy"
on_crash = "destroy"
CFG
  rm -f /var/log/xen/console/guest-$name.log
  if ! xl create $D/r-$name.cfg >/dev/null 2>&1; then echo "RESULT $name create-failed"; return; fi
  for i in $(seq 1 40); do xl domid $name >/dev/null 2>&1 || break; sleep 1; done
  xl destroy $name 2>/dev/null
  sleep 0.5
  local res=$(grep -o 'Test result: .*' /var/log/xen/console/guest-$name.log 2>/dev/null | tail -1)
  echo "RESULT $name ${res:-no-result}"
  grep -E 'PROBE|INFO|MSR|Reason|Warning|Failure' /var/log/xen/console/guest-$name.log 2>/dev/null | sed -e 's/^/    | /' | head -40
}

for t in $(cat $D/regress-list.txt); do
  env=${t%%:*}; test=${t#*:}
  case $env in
    pv64)  run_one u26-$test pv  $D/xtf/tests/$test/test-pv64-$test "mode=nodm" ;;
    hvm64) run_one u26-$test pvh $D/xtf/tests/$test/test-hvm64-$test ;;
  esac
done

echo "== stubdomain-backed HVM qubes"
xl list | grep -E 'Name|sys-usb|sys-net'
for q in sys-usb sys-net; do
  dm=$(xl domid $q-dm 2>/dev/null || echo none)
  echo "$q: virt_mode=$(qvm-prefs $q virt_mode 2>/dev/null) dm-domid=$dm libxl-type(dm)=$( [ "$dm" != none ] && xenstore-read /libxl/$dm/type )"
  timeout 120 qvm-run --pass-io --no-gui $q 'echo qrexec-ok uname=$(uname -r)' 2>&1 | tail -1
done
echo "== leftover u26 domains: $(xl list | grep -c u26-)"
echo "== done [$TAG] $(date -u +%FT%TZ)"
