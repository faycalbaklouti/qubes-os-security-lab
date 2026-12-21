
set -u
run() { echo "\$ $*"; "$@" 2>&1; echo "[exit $?]"; echo; }
K=/srv/qubes-lab/xenlab
echo "=== host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm_run $(cat /sys/kernel/mm/ksm/run) $(date -u +%FT%TZ)"
echo '$ XEN_ARGS=dom0_max_vcpus=2 xenlab start f44 xen44'
XEN_ARGS=dom0_max_vcpus=2 xenlab start f44 xen44; echo "[exit $?]"; echo
run xenlab start f44 xen44
run xenlab ssh f44 'xl info xen_commandline; xl vcpu-list 0'
sed 's/^MAX_VMS=8$/MAX_VMS=1/' $K/bin/xenlab > /tmp/xenlab-limit.$$
sed 's/^MIN_AVAIL_GB=12$/MIN_AVAIL_GB=1000/' $K/bin/xenlab > /tmp/xenlab-mem.$$
run grep -E '^(MAX_VMS|MIN_AVAIL_GB)=' /tmp/xenlab-limit.$$ /tmp/xenlab-mem.$$
run bash /tmp/xenlab-limit.$$ start lim1 xen44
run bash /tmp/xenlab-mem.$$ start mem1 xen44
rm -f /tmp/xenlab-limit.$$ /tmp/xenlab-mem.$$
run sudo xenlab list
run xenlab stop f44
rm -rf $K/run/lim1 $K/run/mem1
run xenlab list

