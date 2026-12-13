set -u
L=/root/completion-20261212/IF3/setup-10996.log
exec > >(tee -a $L) 2>&1
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
echo "## KSM at L0: on (nested lab, mem-merge=on); dom0 xl info:"; xl info | grep -E "^(xen_version|total_memory|free_memory)"
for q in e2e-if3-a e2e-if3-b; do
  qvm-check -q $q 2>/dev/null || qvm-create --class AppVM --label orange $q
  qvm-prefs $q netvm ''
  qvm-prefs $q maxmem 0
  qvm-prefs $q memory 40000
done
qvm-prefs e2e-if3-a | grep -E "^(memory|maxmem|netvm|template|label) "
echo "## CLI start (expected to fail):"
time qvm-start e2e-if3-a; echo "rc=$?"
qvm-ls --raw-data --fields NAME,STATE e2e-if3-a e2e-if3-b
ls -la /home/user/.Xauthority 2>&1
