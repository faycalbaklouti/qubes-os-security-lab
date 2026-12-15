cd /srv/qubes-lab/repos 2>/dev/null || exit 1
echo "== repos with xen.h"; ls -d */ | grep -i -E '^(xen|qubes-vmm-xen|qubes-doc|qubes-anaconda|qubes-installer|anaconda|qubes-dist-upgrade)' | head -20
for d in xen qubes-vmm-xen; do test -d $d && (cd $d && git grep -n 'MAX_GUEST_CMDLINE' origin/HEAD -- 'xen/include/public/xen.h' 'xen/arch/x86/pv/dom0_build.c' 2>/dev/null | head -5); done
echo "== rd.luks.name / rd.luks.uuid in Qubes repos"
for d in qubes-doc qubes-anaconda qubes-installer-qubes-os qubes-anaconda-addon qubes-dist-upgrade qubes-mgmt-salt-dom0-virtual-machines qubes-antievilmaid; do test -d $d && (cd $d && echo "-- $d: name=$(git grep -l 'rd.luks.name' origin/HEAD 2>/dev/null | wc -l) uuid=$(git grep -l 'rd.luks.uuid' origin/HEAD 2>/dev/null | wc -l)"; git grep -n 'rd.luks.name' origin/HEAD 2>/dev/null | head -5); done
