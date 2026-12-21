set -e
cd /srv/qubes-lab/repos/xen
echo "HEAD $(git rev-parse --short=12 HEAD) $(git describe --tags 2>/dev/null) branch=$(git rev-parse --abbrev-ref HEAD)"
git log -1 --format='%cd %s' --date=iso
cat /proc/sys/kernel/random/boot_id
base=$(git rev-parse --verify -q RELEASE-4.22.0 || true)
echo "base=$base"
for f in xen/arch/x86/lib/cpu-policy/cpuid.c xen/arch/x86/cpu/common.c xen/arch/x86/psr.c xen/arch/x86/vm_event.c xen/common/vm_event.c xen/arch/x86/include/asm/monitor.h xen/arch/x86/hvm/emulate.c xen/common/cpu.c xen/common/notifier.c xen/common/efi/runtime.c xen/common/hypfs.c xen/common/keyhandler.c xen/common/sched/cpupool.c xen/common/sched/core.c xen/common/sched/null.c xen/common/sched/credit2.c xen/common/domain.c xen/common/domctl.c; do
  n=$(git log --oneline RELEASE-4.22.0..HEAD -- $f | wc -l)
  echo "== $f commits_since_4.22.0=$n"
  git log --format='   %h %ad %s' --date=short RELEASE-4.22.0..HEAD -- $f | head -12
done

