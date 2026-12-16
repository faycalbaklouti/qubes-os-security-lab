# Evidence index for round 4

Each section names a claim on a page and the lines in the published raw files that show it, found with grep in the working tree `/srv/lanes/FINDINGS-EXP-U42/tracker/`. Line numbers are those of the file. Use it to spot-check; the files themselves are the evidence.

## GRUB stub: runs 15A-1/15A-2 and 15C-1a/15C-1b differ only in usb_first
`proofs/QubesOS__qubes-anaconda__efi-stub-root-dev-only/logs/wave5.log`

```text
195: BOOT_USB usb=/lab/scratch/build/dup-uuid-disk.img sata= usb_first=0 host=<lab-host> boot_id=4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725 date=2026-12-14T16:53:15Z
204: BOOT_USB usb=/lab/scratch/build/dup-uuid-disk.img sata= usb_first=1 host=<lab-host> boot_id=4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725 date=2026-12-14T16:53:55Z
213: BOOT_USB usb= sata=/lab/scratch/build/dup-uuid-disk.img usb_first=0 host=<lab-host> boot_id=4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725 date=2026-12-14T16:54:36Z
237: BOOT_USB usb=/lab/scratch/build/dup-uuid-disk.img sata= usb_first=0 host=<lab-host> boot_id=4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725 date=2026-12-14T16:57:06Z
245: BOOT_USB usb=/lab/scratch/build/dup-uuid-disk.img sata= usb_first=1 host=<lab-host> boot_id=4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725 date=2026-12-14T16:57:46Z
253: BOOT_USB usb= sata=/lab/scratch/build/dup-uuid-disk.img usb_first=0 host=<lab-host> boot_id=4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725 date=2026-12-14T16:58:26Z
262: BOOT_USB usb=/lab/scratch/build/usb-raw-nouuid.img sata= usb_first=1 host=<lab-host> boot_id=4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725 date=2026-12-14T16:59:06Z
272: BOOT_USB usb=/lab/scratch/build/usb-gpt-nouuid.img sata= usb_first=1 host=<lab-host> boot_id=4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725 date=2026-12-14T16:59:48Z
```

## GRUB stub: the extra disk is (hd0,gpt1) in the runs that reached the marker
`proofs/QubesOS__qubes-anaconda__efi-stub-root-dev-only/logs/wave5.log`

```text
202: root=hd1,gpt1 prefix=(hd0,gpt1)/grub2 cmdpath=
211: root=hd1,gpt1 prefix=(hd0,gpt1)/grub2 cmdpath=
220: root=hd1,gpt1 prefix=(hd0,gpt1)/grub2 cmdpath=
260: root=hd1,gpt1 prefix=(hd0,gpt1)/grub2 cmdpath=
```

## GRUB stub: 15C-1a and 15C-1b: GRUB refuses the stick
`proofs/QubesOS__qubes-anaconda__efi-stub-root-dev-only/logs/wave5.log`

```text
243: Duplicated media UUID found, rebooting ...
251: Duplicated media UUID found, rebooting ...
```

## GRUB stub: 15C-3a raw stick, 15C-3b empty GPT stick
`proofs/QubesOS__qubes-anaconda__efi-stub-root-dev-only/logs/wave5.log`

```text
262: BOOT_USB usb=/lab/scratch/build/usb-raw-nouuid.img sata= usb_first=1 host=<lab-host> boot_id=4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725 date=2026-12-14T16:59:06Z
272: BOOT_USB usb=/lab/scratch/build/usb-gpt-nouuid.img sata= usb_first=1 host=<lab-host> boot_id=4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725 date=2026-12-14T16:59:48Z
```

## GRUB stub: run 15C-3a ends as Xen starts the dom0 kernel (the run stops after 40 s)
`proofs/QubesOS__qubes-anaconda__efi-stub-root-dev-only/logs/serial/15c3a-0279-raw-usb-com1.log`

```text
184: about to get started...
```

## GRUB stub: run 15C-3b ends the same way
`proofs/QubesOS__qubes-anaconda__efi-stub-root-dev-only/logs/serial/15c3b-0279-gpt-usb-com1.log`

```text
184: about to get started...
```

## GRUB stub: bare metal: the packages the read recorded, and the Xen on its ESP
`proofs/QubesOS__qubes-anaconda__efi-stub-root-dev-only/logs/bare-metal-esp-stub.log`

```text
3: grub2-common-2.06-8.fc41.noarch
4: grub2-efi-x64-2.06-8.fc41.x86_64
5: anaconda-core-41.35-3.fc41.x86_64
19: -rwx------ 1 root root 28883672 2026-12-04 00:00 xen-4.19.6.efi
```

## GRUB stub: installer stub: 144 bytes, one minute after grub.cfg.rpmsave
`proofs/QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/offline-inventory.txt`

```text
8:        66      4 -rwxr-xr-x   1 root     root          144 Dec 14 13:20 ESP/EFI/qubes/grub.cfg
11:        69      8 -rwxr-xr-x   1 root     root         7701 Dec 14 13:19 ESP/EFI/qubes/grub.cfg.rpmsave
15: 4fc445bbdaa99121a6ed28e5d4d6c2e0c896762f9847a3589aaac059fe27f3a5  ESP/EFI/qubes/grub.cfg
```

## GRUB stub: bare metal: same stub, no --root-dev-only, four minutes after rpmsave
`proofs/QubesOS__qubes-anaconda__efi-stub-root-dev-only/logs/bare-metal-esp-stub.log`

```text
3: grub2-common-2.06-8.fc41.noarch
12: --- grep root-dev-only: 0
16: -rwx------ 1 root root      144 2026-12-10 09:40 grub.cfg
17: -rwx------ 1 root root     7701 2026-12-10 09:36 grub.cfg.rpmsave
```

## GRUB stub: KSM on at the KVM host, same host boot as the runs
`proofs/QubesOS__qubes-anaconda__efi-stub-root-dev-only/logs/ksm-at-host.log`

```text
4: boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725
6: /sys/kernel/mm/ksm/run: 1
10: w /sys/kernel/mm/ksm/run - - - - 1
14: $ ssh <lab-dom0> 'echo "boot_id $(cat /proc/sys/kernel/random/boot_id)"; echo "up since $(uptime -s)"; ls /sys/firmware/efi >/dev/null 2>&1 && echo "firmware: UEFI" || echo "firmware: BIOS"'
16: boot_id bc0c5942-3438-4f30-a797-90a308f0e0b7
18: firmware: BIOS
```

## GRUB stub: exposure check: zero matches in what a qube reads, 9 in the dom0 control
`proofs/QubesOS__qubes-anaconda__efi-stub-root-dev-only/logs/uuid-exposure.log`

```text
6: qube: qubesdb-multiread /                      bytes=591      matches_dashed=0 matches_plain=0
7: qube: xenstore (all readable trees)            bytes=277      matches_dashed=0 matches_plain=0
8: qube: cmdline, dmesg, journal                  bytes=152782   matches_dashed=0 matches_plain=0
9: qube: /sys/hypervisor, dmi, its own disks      bytes=3328     matches_dashed=0 matches_plain=0
10: qube: qubes.GetDate reply                      bytes=15       matches_dashed=0 matches_plain=0
12: dom0: QubesDB of the qube                      bytes=591      matches_dashed=0 matches_plain=0
13: dom0: xenstore /local/domain/<id>              bytes=6964     matches_dashed=0 matches_plain=0
14: dom0: xenstore <vm path>                       bytes=222      matches_dashed=0 matches_plain=0
15: dom0: xl list -l (domain config)               bytes=4324     matches_dashed=0 matches_plain=0
16: dom0: qvm-prefs                                bytes=1656     matches_dashed=0 matches_plain=0
17: dom0: qvm-features                             bytes=90       matches_dashed=0 matches_plain=0
19: dom0: grub.cfg + fstab (control)               bytes=11991    matches_dashed=9 matches_plain=0
```

## GRUB stub: qubes-grub2 main has patch 0279, release4.3 does not (A5)
`proofs/QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/source-check.log`

```text
117: release4.3 0279-cmd-search-Fix-a-possible-NULL-ptr-dereference.patch: 404
120: main       0279-cmd-search-Fix-a-possible-NULL-ptr-dereference.patch: 200
159: == A7 QubesOS/qubes-grub2 main: 0279 commit message
```

## GRUB stub: R4.3 repositories have nothing newer than 2.06-8 (A9)
`proofs/QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/source-check.log`

```text
168: == A9 yum.qubes-os.org r4.3 dom0 repositories: grub2-common packages
169: current: grub2-common-2.06-7.fc41.noarch.rpm grub2-common-2.06-8.fc41.noarch.rpm 
170: current-testing: grub2-common-2.06-5.fc41.noarch.rpm grub2-common-2.06-6.fc41.noarch.rpm grub2-common-2.06-7.fc41.noarch.rpm grub2-common-2.06-8.fc41.noarch.rpm 
171: security-testing:
172: 
173: == A10 QubesOS/qubes-grub2: does the package ship gen_grub_cfgstub?
174: release4.3: file gen_grub_cfgstub HTTP 404, lines of grub2.spec.in that mention it: 0
```

## Install: ISO signature and digest
`proofs/QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/00-verify-iso.txt`

```text
14: gpg: Good signature from "Qubes OS Release 4.3 Signing Key" [full]
17: SHA256_MATCH
```

## Install: update: new entry boots Xen 4.19.6 and kernel 6.18.66-2
`proofs/QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/wave4c.log`

```text
26: xen_version            : 4.19.5
132: === AFTER REBOOT (NEW ENTRY BOOTED) ===
133: 6.18.66-2.qubes.fc41.x86_64
```

## Install: own firmware entry: GRUB ignores EFI/BOOT/grub.cfg (no marker)
`proofs/QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/serial/14b-foreign-esp-nvram-boot-com1.log`

```text
2: BdsDxe: starting Boot0005 "Qubes OS" from HD(1,GPT,CD54E191-1666-4A85-B524-115E5D409750,0x800,0x12C000)/\EFI\qubes\grubx64.efi
16: Loading Xen 4.19.6 ...
```

## Install: fallback path: GRUB runs EFI/BOOT/grub.cfg (marker)
`proofs/QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/serial/14c-foreign-esp-fallback-boot-com1.log`

```text
2: BdsDxe: starting Boot0001 "UEFI QEMU NVMe Ctrl u42nvme 1" from PciRoot(0x0)/Pci(0x2,0x0)/NVMe(0x1,00-00-00-00-00-00-00-00)
6: U42_FOREIGN_EFI_BOOT_GRUB_CFG_EXECUTED fw_path=(hd0,gpt1)//EFI/BOOT prefix=(hd0,gpt1)/EFI/qubes
20: Loading Xen 4.19.6 ...
```

## GRUB entry: run 16A error lines
`proofs/QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/wave6.log`

```text
181: error: file `/grub2/x86_64-efi/chainload.mod' not found.
183: Couldn't obtain the File System Protocol Interface: ErrCode: 0x8000000000000003
```

## GRUB entry: run 16B serial console ends with the loader lines
`proofs/QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/serial/16b-uki-grub-esp-1dash-com1.log`

```text
25: Using builtin config file
26: kernel: 0x0000000054800000-0x0000000055508200
27: ramdisk: 0x0000000055600000-0x0000000057b62c1c
```

## GRUB entry: run 16C command lines
`proofs/QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/wave6.log`

```text
237: (XEN) Command line: console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off
238: ... [    1.836154] Kernel command line: kernel root=/dev/mapper/qubes_dom0-root ro console=hvc0 console=tty0 rd.luks.uuid=luks-1a5c0c66-c81f-48c6-aa77-0b28c6c226c0 rd.lvm.lv=qubes_dom0/root rd.lvm.l
258: (XEN) Command line: console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off
259: ... [    2.636981] Kernel command line: kernel root=/dev/mapper/qubes_dom0-root ro console=hvc0 console=tty0 rd.luks.uuid=luks-1a5c0c66-c81f-48c6-aa77-0b28c6c226c0 rd.lvm.lv=qubes_dom0/root rd.lvm.l
```

## GRUB entry: image size 81,750,249 bytes unsigned
`proofs/QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/wave6.log`

```text
31: -rwxr-xr-x 1 root root 81750249 Dec 14 17:10 uki-empty-unsigned.efi
```

## Secure Boot: SecureBoot variable 1 and BootCurrent 0002 in run 16E-4
`proofs/QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/wave6.log`

```text
307:  06 00 00 00 01
335:  06 00 00 00 01
336: BootCurrent: 0002
```

## Image builder: stock: cpio pattern, block count, empty file, tree missing
`proofs/QubesOS__qubes-vmm-xen-unified__generate-boot-img/logs/gbi-stock.log`

```text
44: + cpio -i --to-stdout './boot/xen-signed-*.efi'
45: 159674 blocks
47: + tree /tmp/tmp.coGBhBIJdz/mnt
48: /lab/scratch/bin/generate-boot-img.sh: line 61: tree: command not found
```

## Image builder: script runs with set -e and pipefail
`proofs/QubesOS__qubes-vmm-xen-unified__generate-boot-img/scripts/generate-boot-img.sh`

```text
8: set -eux -o pipefail
```

## Image builder: stock 134,217,728-byte image with 0-byte bootx64.efi; patched 144,703,488 and 81,752,520
`proofs/QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/wave6.log`

```text
104: -rw-r--r-- 1 root root 134217728 Dec 14 17:11 boot.img
105: -rwxr-xr-x 1 root root         0 Dec 14 17:11 bootx64.efi
118: -rw-r--r-- 1 root root 144703488 Dec 14 17:11 boot.img
119: -rwxr-xr-x 1 root root  81752520 Dec 14 17:11 bootx64.efi
```

## Image builder: patched image 138 MiB with a 110 MiB ESP
`proofs/QubesOS__qubes-vmm-xen-unified__generate-boot-img/logs/gbi-patched.log`

```text
22: + truncate -s 138MiB /lab/scratch/uki/out-signed/boot.img
34: /lab/scratch/uki/out-signed/boot.img1: Created a new partition 1 of type 'EFI System' and of size 110 MiB.
```

## Image builder: sizes behind the 282 MB estimate: Xen 28,883,672, kernel 13,664,768
`proofs/QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/wave6.log`

```text
29: -rw------- 1 root root 39201820 Dec 14 17:10 initramfs-6.18.66-2.qubes.fc41.x86_64.img
34: -rw-r--r-- 1 root root 13664768 Dec 14 17:10 vmlinuz-6.18.66-2.qubes.fc41.x86_64
35: -rwx------ 1 root root 28883672 Dec 14 17:10 xen-4.19.6.efi
```

## Image builder: no-hostonly initramfs 239,783,900 bytes (other proof folder)
`proofs/QubesOS__qubes-core-admin-linux__255-uki/logs/arms-summary.txt`

```text
1: U1-noho-stock testdisk=1 expected=TEST_ROOT_INIT got=TEST_ROOT_INIT initrd_bytes=239783900 OK
```

## Custom dir: stock awk output and Xen 4.19.5 after the stock update
`proofs/QubesOS__qubes-vmm-xen__xen-efi-custom-dir/logs/wave7.log`

```text
31: xen_version            : 4.19.5
33: EFI_DIR=[Boot0003* Qubes Direct Custom	HD(1,GPT,cd54e191-1666-4a85-b524-115e5d409750,0x800,0x12c000)//EFI/qubes-direct/xen.efi]
47: === ESP after the STOCK upgrade ===
64: === running Xen after the STOCK upgrade (installed: xen-hypervisor-4.19.6-7.fc41.x86_64) ===
66: xen_version            : 4.19.5
75:  EFI_DIR=$(efibootmgr -v 2>/dev/null | awk '
```

## Custom dir: hashes 8df0d64a (4.19.5) and f9a026b9 (4.19.6)
`proofs/QubesOS__qubes-vmm-xen__xen-efi-custom-dir/logs/wave7.log`

```text
17: 8df0d64ae8a8269b8b68877e79af4f68e0ee6fa1258874ae0d891cbcd9961488  /boot/efi/EFI/qubes-direct/xen.efi
50: 8df0d64ae8a8269b8b68877e79af4f68e0ee6fa1258874ae0d891cbcd9961488  /boot/efi/EFI/qubes-direct/xen.efi
94: f9a026b9e449a44cbc116f45fb374f78e2b2b681f1dd93fd73cb342f5092c531  /boot/efi/EFI/qubes-direct/xen.efi
113: 8df0d64ae8a8269b8b68877e79af4f68e0ee6fa1258874ae0d891cbcd9961488  /boot/efi/EFI/qubes-direct/xen.efi
```

## Signing service: five harness lines
`proofs/QubesOS__qubes-builderv2__pesign-size-guard/logs/pesign-harness.log`

```text
8: shipped, 105 MiB       input=110100480  rc=0 stdout_bytes=100000000  stderr=STUB_PESIGN_INPUT_BYTES=100000000
9: shipped, 50 MiB        input=52428800   rc=0 stdout_bytes=52428800   stderr=STUB_PESIGN_INPUT_BYTES=52428800
10: changed, 105 MiB       input=110100480  rc=1 stdout_bytes=41         stderr=
11: changed, 50 MiB        input=52428800   rc=0 stdout_bytes=52428800   stderr=STUB_PESIGN_INPUT_BYTES=52428800
12: shipped again, 105 MiB input=110100480  rc=0 stdout_bytes=100000000  stderr=STUB_PESIGN_INPUT_BYTES=100000000
```

## Signing service: service code: head --bytes=100MB, 100 MiB check, payload and payload.signed (E1)
`proofs/QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/source-check.log`

```text
510: 34: head --bytes=100MB > "$payload"
513: 37: if [ "$(stat --format=%s "$payload")" -ge $((100 * 1024 * 1024)) ]; then
518: 42: pesign -s "${PESIGN_ARGS[@]}" -c "${CERTIFICATE}" -i "$payload" -o "$payload".signed
```

## Signing service: head gives 100000000, the check tests 104857600 (E2)
`proofs/QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/source-check.log`

```text
523: head --bytes=100MB </dev/zero | wc -c -> 100000000
524: $((100 * 1024 * 1024)) -> 104857600
```

## pecheck: stock accepts all seven, prototype rejects M1 to M4
`proofs/QubesOS__qubes-pecheck__section-layout-checks/logs/pecheck-verify.log`

```text
1094:   M1_overlap_no_CNT_flags            stock=0 patched=1
1096:   M2_VA_zero_overlaps_headers        stock=0 patched=1
1098:   M3_SizeOfImage_zero                stock=0 patched=1
1100:   M4_VirtualSize_zero_raw_overlap    stock=0 patched=1
1102:   M5_OOB_AddressOfEntryPoint         stock=0 patched=0
1103:   M6_Subsystem_zero                  stock=0 patched=0
1104:   M7_4KB_gap_before_signature        stock=0 patched=0
```

## pecheck: shipped binaries: the same answer in both builds
`proofs/QubesOS__qubes-pecheck__section-layout-checks/logs/pecheck-verify.log`

```text
1077:   fwupdx64.efi         [default         ] stock=0 patched=0
1078:   fwupdx64.efi         [--strict        ] stock=0 patched=0
1079:   fwupdx64.efi         [--require-relocs] stock=1 patched=1
1080:   fwupdx64.efi.signed  [default         ] stock=0 patched=0
1081:   fwupdx64.efi.signed  [--strict        ] stock=0 patched=0
1082:   fwupdx64.efi.signed  [--require-relocs] stock=1 patched=1
1083:   grubx64.efi          [default         ] stock=0 patched=0
1084:   grubx64.efi          [--strict        ] stock=0 patched=0
1085:   grubx64.efi          [--require-relocs] stock=1 patched=1
1086:   iso-BOOTX64.EFI      [default         ] stock=0 patched=0
1087:   iso-BOOTX64.EFI      [--strict        ] stock=0 patched=0
1088:   iso-BOOTX64.EFI      [--require-relocs] stock=1 patched=1
1089:   xen-4.19.5.efi       [default         ] stock=0 patched=0
1090:   xen-4.19.5.efi       [--strict        ] stock=1 patched=1
1091:   xen-4.19.5.efi       [--require-relocs] stock=1 patched=1
```

## pecheck: third run with a control file
`proofs/QubesOS__qubes-pecheck__section-layout-checks/logs/pecheck-rerun.log`

```text
9: pecheck --strict base.efi                     rc=0 output-lines=0 sanitizer-reports=0
11: pecheck --strict control-no-pe-signature.efi  rc=1 output-lines=2 sanitizer-reports=0
13: pecheck --strict m-overlap.efi                rc=0 output-lines=0 sanitizer-reports=0
15: pecheck --strict m-sizeofimage0.efi           rc=0 output-lines=0 sanitizer-reports=0
```

## pecheck: 204 repositories searched, one match (qubes-pecheck itself)
`proofs/QubesOS__qubes-pecheck__section-layout-checks/logs/pecheck-callers.log`

```text
130: https://github.com/QubesOS/qubes-pecheck.git for-review fce643c: Makefile main.c
206: repositories searched: 204, with a match: 1
```

## S3: ACPI NVS ranges inside the dom0 kernel range, then the halt
`proofs/linux__xen-pv-dom0__e820-acpi-nvs-s3/logs/serial/18-s3-on-61866-com1.log`

```text
38: (XEN)  [0000000000800000, 0000000000807fff] (ACPI NVS)
40: (XEN)  [000000000080b000, 000000000080bfff] (ACPI NVS)
42: (XEN)  [0000000000810000, 00000000008fffff] (ACPI NVS)
48: (XEN)  [000000007fb7f000, 000000007fbfefff] (ACPI NVS)
51: (XEN)  [000000007ff60000, 000000007fffffff] (ACPI NVS)
170: (XEN)  Dom0 kernel: 64-bit, lsb, paddr 0x200000 -> 0x4000000
192: Xen hypervisor allocated kernel memory conflicts with E820 map
193: (XEN) Hardware Dom0 halted: halting machine
```

## S3: run 06 halted after 15 s
`proofs/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices/uefi-nvme-rerun/logs/wave4a.log`

```text
6: RESULT DOM0_HALTED_E820 after 15s
```

## S3: run 18 halted after 15 s
`proofs/QubesOS__qubes-vmm-xen__xen-efi-custom-dir/logs/wave7.log`

```text
121: RESULT DOM0_HALTED_E820 after 15s
```

## Signing service: already in this tracker: advisory 53, summary table row 2
`advisories/02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md`

```text
34: ... | 2 | `qubes-builderv2` (`12fc331b832e -> 8275a5be315b`) | **[MEDIUM — Build & signing infrastructure]** (1) `PESign`, `WinSign.Sign`, and `WinSign.Timestamp` used `h
```

## Signing service: the e4 patch replaces the line in PESign and the two WinSign services
`patches/verified/expansion/e4-qubes-extra/qubes-builderv2.patch`

```text
642: diff --git a/rpc/qubesbuilder.PESign b/rpc/qubesbuilder.PESign
678: +head --bytes=100M > "$payload"
733: diff --git a/rpc/qubesbuilder.WinSign.Sign b/rpc/qubesbuilder.WinSign.Sign
751: +head --bytes=100M > "$payload"
755: diff --git a/rpc/qubesbuilder.WinSign.Timestamp b/rpc/qubesbuilder.WinSign.Timestamp
764: +head --bytes=100M > "$payload"
```

## pecheck: the earlier pecheck patch (advisory 53, row 8) fixes other faults
`advisories/02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md`

```text
40: ... | 8 | `qubes-pecheck` (`fce643c01882 -> 696ed1b47757`) | **[LOW — WIP `for-review` PE/COFF validator, byte-identical to Round 1 & Round 2]** Robustness and spec-align
```

## Install: bootctl update: the error and the exit code
`proofs/QubesOS__qubes-anaconda__efi-stub-root-dev-only/logs/wave5.log`

```text
22: Failed to open "/boot/loader/entries.srel" for writing: No such file or directory
23: BOOTCTL_UPDATE_RC=1
```

## Install: the planted loader files after both updates, still with their planting time 16:50
`proofs/QubesOS__qubes-anaconda__efi-stub-root-dev-only/logs/wave5.log`

```text
125:        29      4 -rwx------   1 root     root           41 Dec 14 16:50 /boot/efi/EFI/systemd/systemd-bootx64.efi
128:        28      4 -rwx------   1 root     root           40 Dec 14 16:50 /boot/efi/loader/entries/other-os.conf
129:        27      4 -rwx------   1 root     root            6 Dec 14 16:50 /boot/efi/loader/entries.srel
155: -rwx------ 1 root root   40 Dec 14 16:50 other-os.conf
```

## GRUB entry and S3: the earlier 255-uki proof recorded the ext4 stop and the E820 halt as lab notes
`proofs/QubesOS__qubes-core-admin-linux__255-uki/README.md`

```text
97: ## Why not under UEFI
105:    Couldn't obtain the File System Protocol Interface: ErrCode: 0x8000000000000003
115:    Xen hypervisor allocated kernel memory conflicts with E820 map
```

## OEMDRV rerun: the OEMDRV run prints the marker
`proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/uefi-iso-rerun/logs/serial/10-oemdrv-com1.log`

```text
15: ...                     U42-UEFI-OEMDRV-KS: /ks.cfg from OEMDRV executed as uid=0 efi=yes cmdline=inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles quiet
```

## OEMDRV rerun: the NOTOEM run prints no marker (here "no match" is the claim)
`proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/uefi-iso-rerun/logs/serial/10-notoem-com1.log`

```text
(no match)
```

## S3: both boot scripts default to S3 off
`proofs/QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/scripts/u42-boot-disk.sh`

```text
5: S3=${S3:-off}
20:   s3args=(-global ICH9-LPC.disable_s3=1)
```

## S3: only runs 06 and 18 set S3=on
`proofs/QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices/uefi-nvme-rerun/scripts/wave4a.sh`

```text
18: echo "=== 06: S3=on Linux 6.18.51 E820 confirmation ==="
20: WORK=$W S3=on SECBOOT=0 TESTDISK=0 LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
```

## S3: run 18 sets S3=on
`proofs/QubesOS__qubes-vmm-xen__xen-efi-custom-dir/scripts/wave7-xenspec.sh`

```text
119: WORK=$W S3=on SECBOOT=0 TESTDISK=0 LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
```

## Image builder: run 16D reached dom0
`proofs/QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/wave6.log`

```text
252: RESULT DOM0_UP after 84s
```

## Image builder: xl info in that dom0
`proofs/QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/wave6.log`

```text
261: === 16D: STANDALONE BOOT.IMG, SECURE BOOT OFF ===
262: 6.18.66-2.qubes.fc41.x86_64
263: xen_extra              : .6
264: xen_version            : 4.19.6
```

