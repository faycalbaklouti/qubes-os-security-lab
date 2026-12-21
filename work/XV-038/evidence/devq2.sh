cd /srv/qubes-lab/repos/xen
T=/srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/trees/r44
ls -d $T >/dev/null || exit 3
for f in xen/arch/x86/lib/cpu-policy/cpuid.c xen/arch/x86/cpu/common.c xen/arch/x86/psr.c xen/arch/x86/vm_event.c xen/common/vm_event.c xen/arch/x86/include/asm/monitor.h xen/arch/x86/hvm/emulate.c xen/common/cpu.c xen/common/notifier.c xen/common/efi/runtime.c xen/common/hypfs.c xen/common/keyhandler.c xen/common/sched/cpupool.c xen/common/sched/core.c xen/common/sched/null.c xen/common/sched/credit2.c xen/common/sched/private.h xen/common/domain.c xen/common/domctl.c xen/arch/x86/smpboot.c xen/arch/x86/nmi.c; do
  if git show HEAD:$f > /tmp/xv038.cmp 2>/dev/null; then
    if cmp -s /tmp/xv038.cmp $T/$f; then echo "SAME $f"; else echo "DIFF $f $(diff /tmp/xv038.cmp $T/$f | grep -c '^[<>]') lines; last: $(git log -1 --format='%h %ad %s' --date=short -- $f)"; fi
  else echo "MISSING-IN-DEVQ $f"; fi
done
rm -f /tmp/xv038.cmp
echo; git cat-file -t f38e8cb85a 2>&1; git log -1 --format='%h %ad %s' --date=short f38e8cb85a 2>&1

