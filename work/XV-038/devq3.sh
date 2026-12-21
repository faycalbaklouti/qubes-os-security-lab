cd /srv/qubes-lab/repos/xen
T=/srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/trees/r44
for f in xen/arch/x86/cpu/common.c xen/arch/x86/vm_event.c xen/arch/x86/hvm/emulate.c xen/common/keyhandler.c xen/common/sched/cpupool.c xen/common/sched/null.c xen/common/domain.c xen/common/domctl.c; do
  echo "######## $f  (--- r44, +++ dev-qubes)"
  git show HEAD:$f > /tmp/xv038.new
  diff -U2 $T/$f /tmp/xv038.new | grep -v '^[-+][-+][-+] '
done
rm -f /tmp/xv038.new

