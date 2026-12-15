#!/bin/bash
set -u
W=/srv/qubes-lab/runs/completion-20261212/EXP-U26
cd $W/src
rm -rf qubes-vmm-xen-r43-patch && cp -a qubes-vmm-xen-r43 qubes-vmm-xen-r43-patch && cd qubes-vmm-xen-r43-patch
sed -i 's/^CONFIG_XENOPROF=y$/# CONFIG_XENOPROF is not set/' config
git diff --stat
git -c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com commit -q -a -F - << 'MSG'
config: disable xenoprof

Qubes never runs the old xenoprof profiler, but the hypervisor is built
with it.  That leaves its hypercall reachable from every PV domain,
including device-model stubdomains (XENOPROF_get_buffer allocates and
shares a Xen buffer and takes global PMU ownership), and on Intel hosts
where oprofile initialises it also handles HVM and PVH guests' reads of
IA32_PERFEVTSEL4-7 through its passive-domain hook.  Upstream removed
xenoprof entirely (69e8aaf9cc, "xen: Drop xenoprofile support").
MSG
git log -1 --format='%H %an <%ae>%n%s'
mkdir -p $W/finding-01/patch
git format-patch -1 --stdout > $W/finding-01/patch/0001-config-disable-xenoprof.patch
sed -n '1,40p' $W/finding-01/patch/0001-config-disable-xenoprof.patch
cd $W/src && rm -rf qubes-vmm-xen-r43-patch
sed -n '50,80p' $W/src/xen-qubes-4.19.6-7/xen/arch/x86/include/asm/xenoprof.h
