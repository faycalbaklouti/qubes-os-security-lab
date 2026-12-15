#!/bin/bash
# EXP-U24 repo facts (aws2 clones)
W=/srv/exp-u24; L=$W/logs/repo-facts.log
{
echo "== host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) date $(date -u +%FT%TZ)"
cd $W/qubes-vmm-xen
echo "== qubes-vmm-xen release4.3 head"; git log -1 --format='%H %cd %s' --date=iso origin/release4.3; echo "version=$(git show origin/release4.3:version) rel=$(git show origin/release4.3:rel)"
echo "== tags"; git for-each-ref --sort=-creatordate --format='%(refname:short) %(creatordate:short) %(objectname:short)' refs/tags | grep '^v4.19.6' 
echo "== log v4.19.5-2..v4.19.6-7"; git log --format='%h %cs %s' v4.19.5-2..v4.19.6-7 | cat
echo "== source of the tarball (.qubesbuilder)"; git show v4.19.6-7:.qubesbuilder | sed -n '/^source/,$p'
echo "== spec: security patch section"; git show v4.19.6-7:xen.spec.in | grep -nE '^Patch05[0-9]+:'
echo "== spec: %prep"; git show v4.19.6-7:xen.spec.in | sed -n '/^%prep/,/^%build/p' | head -6
echo "== spec: build switches"; git show v4.19.6-7:xen.spec.in | grep -nE "define (build_ocaml|with_ocaml|build_qemutrad|build_stubdom|with_xsm|build_xsm) " | head; git show v4.19.6-7:xen.spec.in | grep -n -- "--disable-pygrub" | cut -c1-120
echo "== spec: %post cmdline handling"; git show v4.19.6-7:xen.spec.in | sed -n '774,796p'
echo "== config (selected)"; git show v4.19.6-7:config | grep -E "PV32|PV_LINEAR|SHADOW_PAGING|HVM_FEP|MEM_PAGING|MEM_SHARING|XSM|ARGO|KEXEC|LIVEPATCH|TRACEBUFFER|SCRUB_DEBUG|CMDLINE|BIGMEM"
echo "== commit 81eb611 (ept=exec-sp)"; git show --format='%H %an %cs%n%s%n%n%b' -s 81eb611
echo "== commit 8ba9898 (spec-ctrl=unpriv-mmio)"; git show --format='%H %an %cs%n%s%n%n%b' -s 8ba9898
echo "== patch 1015"; git show v4.19.6-7:1015-gnttab-disable-grant-tables-v2-by-default.patch | sed -n '1,30p'
cd $W/xen.git
echo "== xen.git RELEASE-4.19.6"; git log -1 --format='%H %cd %s' --date=iso RELEASE-4.19.6^{commit}; git for-each-ref --format='%(refname:short) tagged %(creatordate:iso)' refs/tags/RELEASE-4.19.6
echo "== stable-4.19 after RELEASE-4.19.6"; git log --format='%h %cs %s' RELEASE-4.19.6..stable-4.19 | cat
cd $W/qubes-linux-kernel
echo "== qubes-linux-kernel stable-6.18"; git log -8 --format='%h %cs %d %s' origin/stable-6.18 | cat
echo "== kernel spec patches v6.18.66-2"; git show v6.18.66-2:kernel.spec.in | grep -nE '^Patch[0-9]+:'
echo "== kernel-latest / 6.12 tags"; git tag -l 'v7.3.7*' 'v6.12.120*' | tr '\n' ' '; echo
for t in $(git tag -l 'v7.3.7-2*' 'v6.12.120-2*' 'v6.18.66-2'); do echo "$t: $(git show $t:kernel.spec.in | grep -c -E '^Patch[0-9]+: xsa54[46]') xsa544/546 patch lines"; done
echo "== kernel spec: default VM kernel options"; git show v6.18.66-2:kernel.spec.in | sed -n '532,544p'
echo "== commit 97e801b (xen_privcmd.unrestricted)"; git show --format='%H %an %cs%n%s%n%n%b' -s 97e801b
echo "== kernel config"; git grep -n "INIT_ON_FREE\|INIT_ON_ALLOC\|XEN_SCRUB_PAGES" v6.18.66-2 -- config-base config-qubes
cd $W/qubes-vmm-xen-stubdom-linux
echo "== stubdom repo"; for t in v4.3.4 v4.3.5 v4.4.0 origin/release4.3 origin/main; do echo "$t: $(git log -1 --format='%h %cs %s' $t) | $(git show $t:.qubesbuilder | grep -E 'qemu-[0-9]|linux-[0-9]' | grep url | tr -s ' ' | tr '\n' ' ')"; done
echo "branches containing v4.3.5: $(git branch -r --contains v4.3.5 | tr '\n' ' ')"
echo "== stubdom linux patches"; git show v4.3.4:linux/patches/series
echo "== stubdom kernel config fragments"; for f in 05-base 10-xen 20-qemu; do echo "--- $f"; git show v4.3.4:linux/config/$f | grep -E "XEN|PANIC_ON_OOPS|BRIDGE|TUN|CONFIG_NET=|CONFIG_INET|PACKET"; done
echo "== stubdom init: network + vif teardown"; git show v4.3.4:rootfs/init | sed -n '74,80p'; git show v4.3.4:rootfs/init | sed -n '119,127p'; echo "--- qemu-ifdown"; git show v4.3.4:rootfs/qemu-ifdown
cd $W/work/xentree && git checkout -q -f q-v4.19.6-7
echo "== libxl: stubdomain receives the guest NICs as PV NICs"; sed -n '2088,2103p' tools/libs/light/libxl_dm.c
echo "== libxl: default max grant version"; sed -n '530,540p' tools/libs/light/libxl_create.c
echo "== page_alloc.c: scrub decision"; sed -n '2174,2181p' xen/common/page_alloc.c; sed -n '2191,2208p' xen/common/page_alloc.c; sed -n '2547,2553p' xen/common/page_alloc.c
git checkout -q -f base
cd $W/qubes-secpack/QSBs
echo "== QSB patching sections"; for n in 121 123 125 126 129; do echo "--- QSB-$n: $(sed -n '5p;7p' qsb-$n-2026.txt | tr -s ' ' | tr '\n' ' ')"; sed -n '/^Patching/,/^These packages/p' qsb-$n-2026.txt | grep -E "For Qubes|version"; done
echo "== yum (newest builds per repo)"; cat $W/logs/yum2.log
echo "== end $(date -u +%FT%TZ)"
} > $L 2>&1
wc -l $L
