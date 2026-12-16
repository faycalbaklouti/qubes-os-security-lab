#!/bin/bash
set -u

ANACONDA_4135=4dff289f11d954babafc8895e2c643f22d841984
ANACONDA_MAIN=2312ca9389643fa1dd82e4d7ba6124b46eac1869
QUBES_ANACONDA_R43=e2a5faf52c0457d4d44524614924bf214336a375
QUBES_ANACONDA_MAIN=388f85b243a922c3f3efd08f9a3c0d64f351eedd
GRUB2_R43=00e34f13235d39f81fa0130500db43aa803c8a60
GRUB2_MAIN=a5cc7a29b5740066e6f1c787112d57a6394ba6de
UNIFIED_MAIN=72758f9ad5e730206c364021e17a29202aa6107a
XEN_419=43da705865dda30f7edc7ed76710388f5d729e11
XEN_MASTER=8deb1ca947a01c1c2117a6a5736efb4e29046ac7
VMM_XEN_R43=9a0e6ec386ae5e0960a63c665147bf8c67abe0b7
VMM_XEN_MAIN=9b0525df4bcc56954bce94730ff4021fa9b9393a
CORE_ADMIN_LINUX_MAIN=f2120f69f8fa906698d994c68880c48a2ee87ddd
BUILDERV2_MAIN=12fc331b832e7384ceeba902a2af6978464857cc
PECHECK=fce643c018821a202e896376f559719cbde5c1d5
AEM_MAIN=c085d776c499618cffbb4de062a43c39dd85920d
LINUX_MASTER=741be8d29b7ed4f9410ff8e70589e93b816f150a
LINUX_618=a3c82e3f4eda6662daba4bc5b67b4078cc76aa60
QUBES_KERNEL_618=733174787f5f9df892d8bffb3000fb5ddbcb2d50
SBSIGNTOOLS=44dcde72db4bb3a04f3750adb630730c5ad71223

raw() { curl -fsS -m 90 "https://raw.githubusercontent.com/$1/$2/$3"; }
page() { curl -fsS -m 90 "$1"; }
status() { curl -s -m 90 -o /dev/null -w '%{http_code}' "https://raw.githubusercontent.com/$1/$2/$3"; }
sec() { printf '\n== %s\n' "$*"; }
range() { awk -v a="$1" -v b="$2" 'NR>=a && NR<=b {print NR": "$0}'; }

echo "source check $(date -u +%FT%TZ), curl $(curl --version | head -1 | cut -d' ' -f2)"

sec "A1 rhinstaller/anaconda tag anaconda-41.35 ($ANACONDA_4135): EFIGRUB.write_config()"
raw rhinstaller/anaconda $ANACONDA_4135 pyanaconda/modules/storage/bootloader/efi.py | range 180 203

sec "A2 rhinstaller/anaconda main ($ANACONDA_MAIN): EFIGRUB.write_config()"
raw rhinstaller/anaconda $ANACONDA_MAIN pyanaconda/modules/storage/bootloader/efi.py | awk '/^class EFIGRUB/{c=1} /^class EFISystemdBoot/{c=0} c && /def write_config/{p=1} c && p{print NR": "$0}'

for pair in "release4.3 $QUBES_ANACONDA_R43" "main $QUBES_ANACONDA_MAIN"; do
    set -- $pair
    sec "A3 QubesOS/qubes-anaconda $1 ($2): version, release, patches that touch bootloader/efi.py and their hunks"
    printf 'version %s release %s\n' "$(raw QubesOS/qubes-anaconda $2 version)" "$(raw QubesOS/qubes-anaconda $2 rel)"
    n=0
    for p in $(raw QubesOS/qubes-anaconda $2 anaconda.spec.in | awk '/^Patch[0-9]+:/{print $2}'); do
        n=$((n + 1))
        body=$(raw QubesOS/qubes-anaconda $2 "$p")
        if printf '%s\n' "$body" | grep -q '^+++ b/pyanaconda/modules/storage/bootloader/efi.py'; then
            echo "$p"
            printf '%s\n' "$body" | awk '/^\+\+\+ b\/pyanaconda\/modules\/storage\/bootloader\/efi.py/{f=1; next} /^diff --git/{f=0} f && /^@@/'
        fi
    done
    echo "patches read: $n"
done

sec "A3b QubesOS/qubes-anaconda main: header of patch 0020"
raw QubesOS/qubes-anaconda $QUBES_ANACONDA_MAIN 0020-Setup-grubx64.efi-directly-as-a-bootloader.patch | range 4 9

sec "A4 QubesOS/qubes-grub2 release4.3 ($GRUB2_R43): version, release, %posttrans common"
printf 'version %s release %s\n' "$(raw QubesOS/qubes-grub2 $GRUB2_R43 version)" "$(raw QubesOS/qubes-grub2 $GRUB2_R43 rel)"
raw QubesOS/qubes-grub2 $GRUB2_R43 grub2.spec.in | awk '/^%posttrans common/{p=1} p{print NR": "$0} /^mv \$\{EFI_HOME\}\/grub.cfg.stb/{p=0}'

sec "A5 QubesOS/qubes-grub2: search patches present (HTTP status of the patch file)"
for f in 0348-add-flag-to-only-search-root-dev.patch 0361-cmd-search-Rework-of-CVE-2023-4001-fix.patch 0279-cmd-search-Fix-a-possible-NULL-ptr-dereference.patch; do
    echo "release4.3 $f: $(status QubesOS/qubes-grub2 $GRUB2_R43 $f)"
done
for f in 0195-add-flag-to-only-search-root-dev.patch 0262-cmd-search-Rework-of-CVE-2023-4001-fix.patch 0279-cmd-search-Fix-a-possible-NULL-ptr-dereference.patch; do
    echo "main       $f: $(status QubesOS/qubes-grub2 $GRUB2_MAIN $f)"
done

sec "A6 QubesOS/qubes-grub2 release4.3: 0361 commit message and the USB duplicate check"
raw QubesOS/qubes-grub2 $GRUB2_R43 0361-cmd-search-Rework-of-CVE-2023-4001-fix.patch | awk 'NR>=2 && NR<=16 {print NR": "$0} /is_device_usb\(name\) && !is_device_usb\(root_dev\)/,/grub_reboot\(\)/ {print NR": "$0}'

sec "A7 QubesOS/qubes-grub2 main: 0279 commit message"
raw QubesOS/qubes-grub2 $GRUB2_MAIN 0279-cmd-search-Fix-a-possible-NULL-ptr-dereference.patch | range 2 8

sec "A9 yum.qubes-os.org r4.3 dom0 repositories: grub2-common packages"
for r in current current-testing security-testing; do
    printf '%s:' "$r"
    page "https://yum.qubes-os.org/r4.3/$r/dom0/fc41/rpm/" | grep -o -E 'grub2-common-[0-9][^"<> ]*[.]rpm' | sort -u | tr '\n' ' ' | sed 's/^/ /'
    echo
done

sec "A10 QubesOS/qubes-grub2: does the package ship gen_grub_cfgstub?"
for pair in "release4.3 $GRUB2_R43" "main $GRUB2_MAIN"; do
    set -- $pair
    echo "$1: file gen_grub_cfgstub HTTP $(status QubesOS/qubes-grub2 $2 gen_grub_cfgstub), lines of grub2.spec.in that mention it: $(raw QubesOS/qubes-grub2 $2 grub2.spec.in | grep -c gen_grub_cfgstub)"
done

sec "A11 QubesOS/qubes-grub2 commit fb08091, which added the search patches and the stub: header, files, lines with root-dev-only"
page https://github.com/QubesOS/qubes-grub2/commit/fb08091c41c405b4ccf960803c222f6d89841e3d.patch | awk 'NR<=14 || /root-dev-only/ {print NR": "$0}'

sec "A8 QubesOS/qubes-antievilmaid main ($AEM_MAIN): README line 22"
raw QubesOS/qubes-antievilmaid $AEM_MAIN README | range 22 22

sec "B1 QubesOS/qubes-vmm-xen-unified main ($UNIFIED_MAIN): 25_unified_xen_linux lines 119-129 and 152-164"
raw QubesOS/qubes-vmm-xen-unified $UNIFIED_MAIN 25_unified_xen_linux | awk '(NR>=119 && NR<=129) || (NR>=152 && NR<=164) {print NR": "$0}'

sec "B2 QubesOS/qubes-vmm-xen-unified main: vmm-xen-unified.spec.in lines 46-84"
raw QubesOS/qubes-vmm-xen-unified $UNIFIED_MAIN vmm-xen-unified.spec.in | range 46 84

sec "B3 xen-project/xen stable-4.19 ($XEN_419): efi_start() opens the file system before it reads the built-in config"
raw xen-project/xen $XEN_419 xen/common/efi/boot.c | awk '/^static EFI_FILE_HANDLE __init get_parent_handle/{p=1} p{print NR": "$0} /OpenVolume failure/{p=0}'
echo "..."
raw xen-project/xen $XEN_419 xen/common/efi/boot.c | awk '/dir_handle = get_parent_handle\(loaded_image, &file_name\);/{p=1} p{print NR": "$0} /Using builtin config file/{p=0}'

sec "B4 xen-project/xen: ensure_dir_handle() (commit 880e40b187aa) on stable-4.19 and master ($XEN_MASTER)"
echo "stable-4.19 lines with ensure_dir_handle: $(raw xen-project/xen $XEN_419 xen/common/efi/boot.c | grep -c ensure_dir_handle)"
echo "master      lines with ensure_dir_handle: $(raw xen-project/xen $XEN_MASTER xen/common/efi/boot.c | grep -c ensure_dir_handle)"
page https://github.com/xen-project/xen/commit/880e40b187aa.patch | range 1 4

sec "B5 xen-project/xen stable-4.19: get_argv() stops at the first --, other words become the section name"
raw xen-project/xen $XEN_419 xen/common/efi/boot.c | awk '/wstrcmp\(prev, L"--"\) == 0/{p=1} p{print NR": "$0} p && /break;/{p=0}'
raw xen-project/xen $XEN_419 xen/common/efi/boot.c | awk '/section.w = ptr;/{print NR": "$0}'

sec "B6 xen-project/xen stable-4.19: Xen gives dom0 what follows \" -- \" in its own command line"
raw xen-project/xen $XEN_419 xen/arch/x86/setup.c | grep -n -E 'kextra = strstr|kextra \+= 3' | head -4

sec "C1 QubesOS/qubes-vmm-xen-unified main: generate-boot-img.sh lines 37-62"
raw QubesOS/qubes-vmm-xen-unified $UNIFIED_MAIN generate-boot-img.sh | range 37 62

for pair in "release4.3 $VMM_XEN_R43" "main $VMM_XEN_MAIN"; do
    set -- $pair
    sec "D1 QubesOS/qubes-vmm-xen $1 ($2): %post hypervisor"
    raw QubesOS/qubes-vmm-xen $2 xen.spec.in | awk '/^%post hypervisor$/{p=1} /^%postun hypervisor$/{p=0} p{print NR": "$0}'
done

sec "D2 QubesOS/qubes-core-admin-linux main ($CORE_ADMIN_LINUX_MAIN): system-config/kernel-xen-efi.install lines 10-30"
raw QubesOS/qubes-core-admin-linux $CORE_ADMIN_LINUX_MAIN system-config/kernel-xen-efi.install | range 10 30

sec "D3 QubesOS/qubes-core-admin-linux main: system-config/kernel-grub2.install lines 21-29"
raw QubesOS/qubes-core-admin-linux $CORE_ADMIN_LINUX_MAIN system-config/kernel-grub2.install | range 21 29

sec "D4 QubesOS/qubes-linux-kernel stable-6.18 ($QUBES_KERNEL_618): %posttrans edits xen.cfg"
raw QubesOS/qubes-linux-kernel $QUBES_KERNEL_618 kernel.spec.in | awk '/^%posttrans$/{p=1} p{print NR": "$0} p && /kernel-install add/{p=0}'

sec "E1 QubesOS/qubes-builderv2 main ($BUILDERV2_MAIN): rpc/qubesbuilder.PESign lines 31-44"
raw QubesOS/qubes-builderv2 $BUILDERV2_MAIN rpc/qubesbuilder.PESign | range 31 44

sec "E2 head --bytes=100MB against the 100 MiB threshold ($(head --version | head -1))"
echo "head --bytes=100MB </dev/zero | wc -c -> $(head --bytes=100MB </dev/zero | wc -c)"
echo "\$((100 * 1024 * 1024)) -> $((100 * 1024 * 1024))"

sec "E3 QubesOS/qubes-builderv2 main: lines of rpc/qubesbuilder.PESign that mention pecheck"
raw QubesOS/qubes-builderv2 $BUILDERV2_MAIN rpc/qubesbuilder.PESign | grep -c pecheck

sec "E4 QubesOS/qubes-builderv2 main: the socket that the unified-image spec writes to leads to this service"
raw QubesOS/qubes-builderv2 $BUILDERV2_MAIN rpc/qubes-pesign.socket | grep -n ListenStream
raw QubesOS/qubes-builderv2 $BUILDERV2_MAIN rpc/qubes-pesign@.service | grep -n ExecStart
raw QubesOS/qubes-builderv2 $BUILDERV2_MAIN qubesbuilder/plugins/chroot_rpm/mock/fedora.cfg | grep -n qubes-pesign

sec "F1 QubesOS/qubes-pecheck ($PECHECK): winpe.c lines 848-875"
raw QubesOS/qubes-pecheck $PECHECK winpe.c | range 848 875

sec "G1 linux-6.18.y ($LINUX_618): version and xen_e820_resolve_conflicts()"
raw gregkh/linux $LINUX_618 Makefile | range 2 4
raw gregkh/linux $LINUX_618 arch/x86/xen/setup.c | awk '/^static void __init xen_e820_resolve_conflicts/{p=1} p{print NR": "$0} p && /^}/{p=0}'

sec "G2 torvalds/linux master ($LINUX_MASTER): xen_e820_resolve_conflicts()"
raw torvalds/linux $LINUX_MASTER arch/x86/xen/setup.c | awk '/^static void __init xen_e820_resolve_conflicts/{p=1} p{print NR": "$0} p && /^}/{p=0}'

sec "G3 torvalds/linux commit 5f8719945244"
page https://github.com/torvalds/linux/commit/5f8719945244.patch | range 1 13

sec "H1 QubesOS/qubes-sbsigntools main ($SBSIGNTOOLS): version, release, patches"
printf 'version %s release %s\n' "$(raw QubesOS/qubes-sbsigntools $SBSIGNTOOLS version)" "$(raw QubesOS/qubes-sbsigntools $SBSIGNTOOLS rel)"
raw QubesOS/qubes-sbsigntools $SBSIGNTOOLS sbsigntools.spec.in | grep -n -E '^Patch'

echo
echo "SOURCE_CHECK_DONE"
