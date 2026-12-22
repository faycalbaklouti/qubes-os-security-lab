# XL-022N Lab Verification - X44-0145-03

LAB X44-0145-03: blocked safety-policy (active unpatched Xen host-panic BUG_ON(irq <= 0) / eoi_timer heap use-after-free trigger via unmap_domain_pirq while secondary Multi-MSI vector pirq+1 remains bound was not generated or executed under defensive safety policy; all r44/r43 source invariants, compiled xen-syms release/debug binaries, qemu-xen single-vector MSI reachability, bare-metal Qubes OS 4.3.2 non-maskable Multi-MSI xHCI hardware preconditions, and 9/9 live nested Intel VT-d XSM_DM_PRIV PV64-stubdom -> HVM64-target Multi-MSI normal-use lifecycle checks on xen44 debug, xen44 release, and xen43 release were verified)

## Overview

Lead `X44-0145-03` (`R/XV-015S/VERIFY.md`, originally `R/XF44-0145/FINDINGS.md`, with `X44-0144-03` from `R/XF44-0144/FINDINGS.md` merged as duplicate) targets `unmap_domain_pirq()` in `xen/arch/x86/irq.c` (`r44` Xen 4.22.0-1 lines `2402-2514`, `r43` Xen 4.19.6-9 lines `2382-2494`) and `destroy_irq()` (`r44` lines `317-366`, `r43` lines `313-362`).

`unmap_domain_pirq()` resolves `nr = msi_desc->msi.nvec` for a Multi-MSI group, calls `pirq_guest_force_unbind(d, info)` once for entry 0 only (`r44` line `2452`, `r43` line `2432`), reuses that single `forced_unbind` flag across all `0 .. nr - 1` iterations (and writes `-pirq` rather than `-(pirq + i)` into `d->arch.irq_pirq` when `forced_unbind` is true), and then calls `msi_free_irq(msi_desc)` (`msi.c:545-567`), which calls `destroy_irq(entry[nr].irq)` on every vector. `destroy_irq()` strips `IRQ_GUEST` and calls `xfree(action)` directly without `kill_timer(&action->eoi_timer)` or `free_cpumask_var(action->cpu_eoi_map)`.

No fix code was written, nothing was queued in `JUDGE-QUEUE`, nothing was pushed or posted, and all lab VMs (`vtd-r44`, `vtd-r43`) and `/srv/e2e/XL-022N` were removed before exit (`logs/cleanup.log`).

## Where it ran

- Nested Intel VT-d lab VMs on `aws` (`hostname=xenlab`, `host_boot_id=843bd23c-1911-4b25-977e-80b053fa9928`, Intel Xeon 6527P, QEMU `8.2.2`, `1:8.2.2+ds-0ubuntu1.20`):
  - `vtd-r44` (`xen44` debug, then rebooted to `xen44` release): qcow2 overlay backed by read-only `/srv/qubes-lab/xenlab/images/xen44.qcow2` (`sha512` `78fc8a0fd36dd1abaf5d5319fa665cb21c7ac60141dcaaa7d0ea496e3f26d6d667fa7968b35e0361836481f7e69e9388bdd389bd11ac7c4a7921d5bab0e159f3`) with `-machine q35,kernel-irqchip=split,accel=kvm,mem-merge=off`, `-device intel-iommu,intremap=on,caching-mode=on,snoop-control=on`, and `-device nec-usb-xhci,msi=on,msix=off,bus=pcie.0,addr=0x4`.
  - `vtd-r43` (`xen43` release): qcow2 overlay backed by read-only `/srv/qubes-lab/xenlab/images/xen43.qcow2` (`sha512` `6cc2b0cfaabb7ea9cc74bddde5440e81f9f60d24d671984ce773722687f448a477429def91ddf524d2cd0f7807da4fc6f18e4d322248d2cd8e06e29305c907bd`) with the same VT-d and `nec-usb-xhci` configuration.
- Static source verification on `/srv/lanes/xenwave/trees/r44` and `/srv/lanes/xenwave/trees/r43` on `aws2`, plus `/srv/qubes-lab/xenlab/src/qemu-xen-4.22.0` and `qemu-xen-4.19.1` on `aws`.
- Read-only bare-metal Qubes OS 4.3.2 hardware and version checks on `perf2bm`, `perf3bm`, and `amd1bm` (zero locks taken, zero changes made).

### How the nested VT-d kit differs from a Qubes OS machine

1. Default `xenlab` VMs omit an IOMMU (`I/O virtualisation disabled`), so `MAP_PIRQ_TYPE_MULTI_MSI` (`entry_nr >= 2`) would fail at `allocate_pirq()` (`!iommu_intremap` -> `-EOPNOTSUPP`). To test the live Multi-MSI and `XEN_DOMCTL_bind_pt_irq` path, `scripts/vm_vtd.sh` booted overlays of the exact `xenlab` base images under QEMU 8.2.2 emulated Intel VT-d with interrupt remapping (`intel-iommu,intremap=on,caching-mode=on,snoop-control=on`) and emulated `nec-usb-xhci` (`MSI: Count=1/16 Maskable- 64bit+`), using the Qubes default Xen command line with no extra IOMMU flags.
2. dom0 in the kit images is Debian 13.8 (`Linux 6.12.122+deb13-amd64`, `gcc 14.2.0`, `xl`/`libxl`) rather than Qubes OS Fedora 41 dom0 (`gcc 14.3.1`, `qubesd`/libvirt). The Qubes PV64 stub-domain privilege boundary (`XSM_DM_PRIV`) was reproduced directly by pairing a 1-vCPU PV64 XTF stub domain (`xl022n-stub`) to the HVM64 passthrough target (`xl022n-hvm`) with `xc_domain_set_target()` (`scripts/stub_target.c`) and zero dom0 IRQ pre-grants.
3. Emulated VT-d and `nec-usb-xhci` under nested KVM differ from physical silicon timing, though the hypervisor `unmap_domain_pirq()`, `allocate_and_map_msi_pirq()`, `pt_irq_create_bind()`, `destroy_irq()`, and `pirq_guest_unbind()` paths are identical; real bare-metal PCI MSI capabilities were independently checked read-only on `perf2bm`, `perf3bm`, and `amd1bm`.

## Versions

- `vtd-r44` (`xen44` debug, `dom0_boot_id=d2d507de-4b2a-48fc-a65f-6a91d46850d0`):
  - `xl info`: `xen_version : 4.22.0` (`RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches), `build_id : 55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `virt_caps : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1`, `nr_cpus : 4`, `total_memory : 4095`.
  - `/boot/xen-4.22.0~debug.gz` sha256 `d7f80037d430aab0fb4f49b9583f80f5f3894fd3ab1c98b8845bb0a3bd8558cc`, `/usr/lib/debug/xen-syms-4.22.0~debug` sha256 `c35aab14ed8a88f732d8d11c99f52b0600e6b42431fa909e706028c37fbdbe12`.
  - `rpm -q xen-hypervisor`: N/A (Debian 13.8 kit dom0 installs Xen from source).
- `vtd-r44` (`xen44` release, `dom0_boot_id=cf628597-2753-41a9-9a42-1cd4ecdd6b1b`):
  - `xl info`: `xen_version : 4.22.0`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `virt_caps : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1`.
  - `/boot/xen-4.22.0.gz` sha256 `38f9d4b1f41c98ff1294d709568ab21827c21f9124760741b8a38513fa54a46d`, `/usr/lib/debug/xen-syms-4.22.0` sha256 `6fc1cd7a83a68bb14bdac05372f88306071e2e8a1dda5966fdb2f3b078c1efea`.
- `vtd-r43` (`xen43` release, `dom0_boot_id=c8170584-3c7d-42b5-b2a5-af293c7d7fb6`):
  - `xl info`: `xen_version : 4.19.6` (`RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches), `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `virt_caps : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1`.
  - `/boot/xen-4.19.6.gz` sha256 `750e45177087706ca1f9f4bb955c8451915bf9bf1ea8736be14302a07426b811`, `/boot/xen-4.19.6~debug.gz` sha256 `87bc02aeeab787f44a2fcf2a25f3e5e68db934983b3baecaf2ebe2443cc97adf`, `/usr/lib/debug/xen-syms-4.19.6` sha256 `7c9f636c42435325f97c80748a0943fb1334723a6b3cff93fd68a354e26392fc`, `/usr/lib/debug/xen-syms-4.19.6~debug` sha256 `788dcdf34f864f5cf0ef94995bd4677f41cbc4c6c2557e97efa04ba331d9860f`.
- Xen command line on all three nested boots:
  `placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`
- Bare-metal Qubes OS 4.3.2 read-only references (`logs/baremetal-readonly-check.log`):
  - `perf2bm` (`boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`): `xen-hypervisor-4.19.6-9.fc41.x86_64` (matches `r43`), `qubes-core-dom0-4.3.53-1.fc41.noarch`, `build_id : 893686539984cf2275dd415f89754cb2c87dede0`, `cc_compiler : gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`.
  - `perf3bm` (`boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`): `xen-hypervisor-4.19.6-7.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `build_id : 0a1946ddbfd092648ea4b98ef1a4d8e6ab115733`.
  - `amd1bm` (`boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93`): `xen-hypervisor-4.19.6-9.fc41.x86_64` (matches `r43`), `qubes-core-dom0-4.3.53-1.fc41.noarch`, `build_id : 893686539984cf2275dd415f89754cb2c87dede0`.

## KSM state

- `aws` lab host (`xenlab`) `/sys/kernel/mm/ksm/run`: `0` (all QEMU VMs launched with `mem-merge=off`).
- `vtd-r44` (`xen44` debug and release) dom0 `/sys/kernel/mm/ksm/run`: `0`.
- `vtd-r43` (`xen43` release) dom0 `/sys/kernel/mm/ksm/run`: `0`.
- Bare-metal Qubes OS 4.3.2 hosts `perf2bm`, `perf3bm`, and `amd1bm` `/sys/kernel/mm/ksm/run`: `0`.

## Commands

All benign harness sources and scripts are stored in `R/XL-022N/scripts/`:

```bash
# Capacity gate on aws
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 8

# Start nested Intel VT-d + nec-usb-xhci xen44 debug VM, extract disassembly, run 3/3 benign Multi-MSI suite
/srv/e2e/XL-022N/vm_vtd.sh start vtd-r44 xen44 debug 22460 ""
/srv/e2e/XL-022N/vm_vtd.sh copy vtd-r44 "$R/scripts/xl022n-multimsi-norm" /opt/xtf/tests/
/srv/e2e/XL-022N/vm_vtd.sh copy vtd-r44 "$R/scripts/stub_target.c" /root/stub_target.c
/srv/e2e/XL-022N/vm_vtd.sh copy vtd-r44 "$R/scripts/run_multimsi_norm.sh" /root/run_multimsi_norm.sh
/srv/e2e/XL-022N/vm_vtd.sh copy vtd-r44 "$R/scripts/dump_disasm.sh" /root/dump_disasm.sh
/srv/e2e/XL-022N/vm_vtd.sh ssh vtd-r44 "bash /root/dump_disasm.sh 4.22.0" < /dev/null > "$R/logs/xen44-disasm-check.log"
/srv/e2e/XL-022N/vm_vtd.sh ssh vtd-r44 "bash /root/run_multimsi_norm.sh 0x18" < /dev/null | tee "$R/logs/xen44-debug-multimsi-norm.log"

# Reboot into xen44 release, run 3/3 benign Multi-MSI suite, and stop
/srv/e2e/XL-022N/vm_vtd.sh reboot vtd-r44 release
/srv/e2e/XL-022N/vm_vtd.sh ssh vtd-r44 "bash /root/run_multimsi_norm.sh 0x18" < /dev/null | tee "$R/logs/xen44-release-multimsi-norm.log"
/srv/e2e/XL-022N/vm_vtd.sh stop vtd-r44

# Start nested Intel VT-d xen43 release VM, extract disassembly, run 3/3 benign Multi-MSI suite, and stop
/srv/e2e/XL-022N/vm_vtd.sh start vtd-r43 xen43 release 22460 ""
/srv/e2e/XL-022N/vm_vtd.sh ssh vtd-r43 "bash /root/dump_disasm.sh 4.19.6" < /dev/null > "$R/logs/xen43-disasm-check.log"
/srv/e2e/XL-022N/vm_vtd.sh ssh vtd-r43 "bash /root/run_multimsi_norm.sh 0x17" < /dev/null | tee "$R/logs/xen43-release-multimsi-norm.log"
/srv/e2e/XL-022N/vm_vtd.sh stop vtd-r43
```

## Decisive verbatim lines

### 1. Live nested Intel VT-d + Multi-MSI capability and 9/9 benign `XSM_DM_PRIV` PV64-stubdom runs

From `logs/xen44-debug-multimsi-norm.log` (`xen44` debug, `4.22.0~debug`):
```text
(XEN) [    0.252576] Intel VT-d Interrupt Remapping enabled.
(XEN) [    0.256231] Interrupt remapping enabled
00:04.0 USB controller: NEC Corporation uPD720200 USB 3.0 Host Controller (rev 03) (prog-if 30 [XHCI])
	Capabilities: [70] MSI: Enable+ Count=1/16 Maskable- 64bit+
STUB_SET_TARGET stub=3 target=2 rc=0
[2026-12-22 16:53:06] BENIGN_STUBDOM_MULTIMSI_OK target=2 bus=0x0 devfn=0x20 base_pirq=54 entry_nr=2 dom0_eperm=-1 sec_unmap_ebusy=-16 bind_sec_only=0 unbind_sec_only=0 bind_both=0,0 unbind_both=0,0 unmap_base=0
[2026-12-22 16:53:06] Test result: SUCCESS
[2026-12-22 16:53:17] BENIGN_STUBDOM_MULTIMSI_OK target=4 bus=0x0 devfn=0x20 base_pirq=54 entry_nr=2 dom0_eperm=-1 sec_unmap_ebusy=-16 bind_sec_only=0 unbind_sec_only=0 bind_both=0,0 unbind_both=0,0 unmap_base=0
[2026-12-22 16:53:17] Test result: SUCCESS
[2026-12-22 16:53:27] BENIGN_STUBDOM_MULTIMSI_OK target=6 bus=0x0 devfn=0x20 base_pirq=54 entry_nr=2 dom0_eperm=-1 sec_unmap_ebusy=-16 bind_sec_only=0 unbind_sec_only=0 bind_both=0,0 unbind_both=0,0 unmap_base=0
[2026-12-22 16:53:27] Test result: SUCCESS
(XEN) [  218.701992] dom2: trying to unmap secondary MSI pirq 55
(XEN) [  229.228530] dom4: trying to unmap secondary MSI pirq 55
(XEN) [  239.785387] dom6: trying to unmap secondary MSI pirq 55
```

From `logs/xen44-release-multimsi-norm.log` (`xen44` release, `4.22.0`):
```text
(XEN) [    0.242596] Intel VT-d Interrupt Remapping enabled.
(XEN) [    0.246229] Interrupt remapping enabled
[2026-12-22 16:54:29] BENIGN_STUBDOM_MULTIMSI_OK target=2 bus=0x0 devfn=0x20 base_pirq=54 entry_nr=2 dom0_eperm=-1 sec_unmap_ebusy=-16 bind_sec_only=0 unbind_sec_only=0 bind_both=0,0 unbind_both=0,0 unmap_base=0
[2026-12-22 16:54:39] BENIGN_STUBDOM_MULTIMSI_OK target=4 bus=0x0 devfn=0x20 base_pirq=54 entry_nr=2 dom0_eperm=-1 sec_unmap_ebusy=-16 bind_sec_only=0 unbind_sec_only=0 bind_both=0,0 unbind_both=0,0 unmap_base=0
[2026-12-22 16:54:50] BENIGN_STUBDOM_MULTIMSI_OK target=6 bus=0x0 devfn=0x20 base_pirq=54 entry_nr=2 dom0_eperm=-1 sec_unmap_ebusy=-16 bind_sec_only=0 unbind_sec_only=0 bind_both=0,0 unbind_both=0,0 unmap_base=0
(XEN) [   12.266219] dom2: trying to unmap secondary MSI pirq 55
(XEN) [   22.801186] dom4: trying to unmap secondary MSI pirq 55
(XEN) [   33.298078] dom6: trying to unmap secondary MSI pirq 55
```

From `logs/xen43-release-multimsi-norm.log` (`xen43` release, `4.19.6`):
```text
(XEN) [    0.241114] Intel VT-d Interrupt Remapping enabled.
(XEN) [    0.244788] Interrupt remapping enabled
[2026-12-22 16:55:50] BENIGN_STUBDOM_MULTIMSI_OK target=2 bus=0x0 devfn=0x20 base_pirq=54 entry_nr=2 dom0_eperm=-1 sec_unmap_ebusy=-16 bind_sec_only=0 unbind_sec_only=0 bind_both=0,0 unbind_both=0,0 unmap_base=0
[2026-12-22 16:56:01] BENIGN_STUBDOM_MULTIMSI_OK target=4 bus=0x0 devfn=0x20 base_pirq=54 entry_nr=2 dom0_eperm=-1 sec_unmap_ebusy=-16 bind_sec_only=0 unbind_sec_only=0 bind_both=0,0 unbind_both=0,0 unmap_base=0
[2026-12-22 16:56:11] BENIGN_STUBDOM_MULTIMSI_OK target=6 bus=0x0 devfn=0x20 base_pirq=54 entry_nr=2 dom0_eperm=-1 sec_unmap_ebusy=-16 bind_sec_only=0 unbind_sec_only=0 bind_both=0,0 unbind_both=0,0 unmap_base=0
(XEN) [   14.827464] dom2: trying to unmap secondary MSI pirq 55
(XEN) [   25.538026] dom4: trying to unmap secondary MSI pirq 55
(XEN) [   36.069623] dom6: trying to unmap secondary MSI pirq 55
```

This proves live on `r44` (debug and release) and `r43` (release) that a 1-vCPU PV64 stub domain with only `xc_domain_set_target()` (`XSM_DM_PRIV`, rejected `-EPERM` against dom0) and zero extra dom0 IRQ permission grants:
1. Maps a 2-vector Multi-MSI group (`PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MULTI_MSI, entry_nr=2)` -> `base_pirq=54`, `entry_nr=2`) because `create_irq(NUMA_NO_NODE, true)` automatically grants `currd` access to every vector in the group.
2. Is rejected (`-EBUSY`, `domN: trying to unmap secondary MSI pirq 55`) when attempting to unmap `pirq + 1` directly, confirming entry 0 owns unmapping of the group.
3. Successfully binds secondary vector `pirq + 1` via `XEN_DOMCTL_bind_pt_irq(PT_IRQ_TYPE_MSI)` while entry 0 (`pirq + 0`) remains unbound (`bind_sec_only=0`).

### 2. Compiled hypervisor disassembly (`logs/xen44-disasm-check.log`, `logs/xen43-disasm-check.log`)

- `unmap_domain_pirq()` in `xen-syms-4.22.0` (release) inlines `pirq_guest_force_unbind` once before `pci_disable_msi`, saves `forced_unbind` in `0x1f(%rsp)`, and hoists `radix_tree_int_to_ptr(-pirq)` (without `+ i`) outside the `0 .. nr - 1` loop into `0x30(%rsp)`:
```text
ffff82d040311628:	c6 44 24 1f 00       	movb   $0x0,0x1f(%rsp)
ffff82d040311639:	e8 12 aa ff ff       	call   ffff82d04030c050 <pci_disable_msi>
ffff82d04031164c:	8b 44 24 38          	mov    0x38(%rsp),%eax
ffff82d040311663:	f7 d8                	neg    %eax
ffff82d04031166c:	48 8d 04 85 02 00 00 00	lea    0x2(,%rax,4),%rax
ffff82d040311678:	48 89 44 24 30       	mov    %rax,0x30(%rsp)
ffff82d0403118bf:	e8 0c a1 ff ff       	call   ffff82d04030b9d0 <msi_free_irq>
```
  Identical hoisted `-pirq` codegen in `xen-syms-4.19.6` (release): `ffff82d04030cb1a` (`movb $0x0,0x1f(%rsp)`), `ffff82d04030cb2b` (`call <pci_disable_msi>`), `ffff82d04030cb53` (`neg %eax`), `ffff82d04030cb5c` (`lea 0x2(,%rax,4),%rax`), `ffff82d04030cb68` (`mov %rax,0x30(%rsp)`).

- `destroy_irq()` calls `xfree(action)` directly with zero `kill_timer` and zero `free_cpumask_var`, while `pirq_guest_bind()` dynamically heap-allocates `action->cpu_eoi_map` (`CONFIG_NR_CPUS=256 > 2 * BITS_PER_LONG` in both `r44` and `r43` `xen/.config`) via `_xzalloc` and initializes `eoi_timer` via `init_timer`:
```text
# xen-syms-4.22.0 pirq_guest_bind():
ffff82d040310327:	e8 b4 38 f3 ff       	call   ffff82d040243be0 <_xmalloc>
ffff82d04031033e:	e8 bd 38 f3 ff       	call   ffff82d040243c00 <_xzalloc>
ffff82d0403103b7:	e8 74 ea f2 ff       	call   ffff82d04023ee30 <init_timer>

# xen-syms-4.22.0 destroy_irq():
ffff82d04030e704:	e9 47 55 f3 ff       	jmp    ffff82d040243c50 <xfree>

# xen-syms-4.19.6 destroy_irq():
ffff82d040309e34:	e9 b7 70 f3 ff       	jmp    ffff82d040240ef0 <xfree>
```

- `pirq_guest_unbind()` unconditionally compiles `BUG_ON(irq <= 0)` in release and debug builds (`0xd6` `#UD` bugframe trap in `4.22.0`, `0f 0b ud2` in `4.19.6`):
```text
# xen-syms-4.22.0 (release):
ffff82d04031062c:	89 e8                	mov    %ebp,%eax
ffff82d04031062e:	f7 d8                	neg    %eax
ffff82d040310630:	85 ed                	test   %ebp,%ebp
ffff82d040310632:	0f 89 c5 00 00 00    	jns    ffff82d0403106fd <pirq_guest_unbind+0x13d>
ffff82d0403106fd:	d6                   	(bad)

# xen-syms-4.22.0~debug:
ffff82d040318e6c:	41 f7 de             	neg    %r14d
ffff82d040318e6f:	85 c0                	test   %eax,%eax
ffff82d040318e71:	79 55                	jns    ffff82d040318ec8 <pirq_guest_unbind+0xeb>
ffff82d040318ec8:	d6                   	(bad)

# xen-syms-4.19.6 (release):
ffff82d04030bb7e:	41 f7 dd             	neg    %r13d
ffff82d04030bb81:	85 c0                	test   %eax,%eax
ffff82d04030bb83:	0f 89 9f 00 00 00    	jns    ffff82d04030bc28 <pirq_guest_unbind+0x138>
ffff82d04030bc28:	0f 0b                	ud2
```

### 3. Source-code precision checks (`r44`, `r43`, and `qemu-xen`)

- **Resolver of verifier's open QEMU question (`logs/qemu-xen-multimsi-check.log`):** Neither `qemu-xen-4.22.0` nor `qemu-xen-4.19.1` (nor `r44/tools/libs/ctrl/xc_physdev.c`) ever invokes `MAP_PIRQ_TYPE_MULTI_MSI`. `xc_physdev_map_pirq_msi()` hardcodes `MAP_PIRQ_TYPE_MSI_SEG`, `hw/xen/xen_pt_msi.c:267` notes `/* Current MSI emulation in QEMU only supports 1 vector */`, and `hw/xen/xen_pt_config_init.c:1108` notes `/* Currently no support for multi-vector */`. Reaching `X44-0145-03` under Qubes defaults therefore strictly requires a compromised PV64 stub domain (`XSM_DM_PRIV`).
- **Clarification of `XEN_DOMCTL_unbind_pt_irq` vs domain teardown:** In `r44` `xen/arch/x86/domctl.c:665-676`, `XEN_DOMCTL_unbind_pt_irq` computes `irq = domain_pirq_to_irq(d, bind->machine_irq)` (which is `0` after `clear_domain_irq_pirq`) and checks `if ( !irq_access_permitted(currd, irq) ) ret = -EPERM;`, rejecting a stub domain with `-EPERM` before `pt_irq_destroy_bind()`; if a caller holds IRQ 0 access (e.g. dom0), `pt_irq_destroy_bind()` still returns `-EINVAL` at `xen/drivers/passthrough/x86/hvm.c:604` (`domain_spin_lock_irq_desc() == NULL`). Thus, as `R/XV-015S/VERIFY.md` predicted (and refining `XF44-0145/FINDINGS.md`), `XEN_DOMCTL_unbind_pt_irq` cannot unbind the orphaned secondary vector, and the `BUG_ON(irq <= 0)` trap is reached during domain destruction via `domain_relinquish_resources()` (`arch/x86/domain.c:2483`) -> `pci_release_devices()` (`drivers/passthrough/pci.c:968`) -> `arch_pci_clean_pirqs()` (`drivers/passthrough/x86/hvm.c:1038`) -> `pt_pirq_iterate()` -> `pci_clean_dpci_irq()` (`hvm.c:1025`) -> `pirq_guest_unbind()` (`irq.c:1859`).

### 4. Bare-metal Qubes OS 4.3.2 hardware preconditions (`logs/baremetal-readonly-check.log`)

Real USB xHCI controllers typically passed through to `sys-usb` on all three bare-metal Qubes OS 4.3.2 hosts advertise both Multi-MSI (`msi_maxvec = 8`) and `Maskable-` (`ACKTYPE_EOI`, arming `eoi_timer`):
```text
# perf2bm & perf3bm (Intel Tiger Lake-H, Intel VT-d Interrupt Remapping enabled):
  00:14.0 USB controller: Intel Corporation Tiger Lake-H USB 3.2 Gen 2x1 xHCI Host Controller (rev 11) (prog-if 30 [XHCI])
    Capabilities: [80] MSI: Enable+ Count=1/8 Maskable- 64bit+

# amd1bm (AMD Ryzen 7 9700X Zen 5):
  08:00.3 USB controller: Advanced Micro Devices, Inc. [AMD] Raphael/Granite Ridge USB 3.1 xHCI (prog-if 30 [XHCI])
    Capabilities: [a0] MSI: Enable- Count=1/8 Maskable- 64bit+
  08:00.4 USB controller: Advanced Micro Devices, Inc. [AMD] Raphael/Granite Ridge USB 3.1 xHCI (prog-if 30 [XHCI])
    Capabilities: [a0] MSI: Enable- Count=1/8 Maskable- 64bit+
  09:00.0 USB controller: Advanced Micro Devices, Inc. [AMD] Raphael/Granite Ridge USB 2.0 xHCI (prog-if 30 [XHCI])
    Capabilities: [a0] MSI: Enable- Count=1/8 Maskable- 64bit+
```

## Normal-use check

- Standard XTF HVM64 guest (`test-hvm64-example`) ran and passed (`SUCCESS`) on all three nested VT-d boots (`xen44` debug, `xen44` release, `xen43` release).
- All 9/9 benign `XSM_DM_PRIV` PV64-stubdom -> HVM64-target Multi-MSI lifecycle runs (3/3 on `xen44` debug, 3/3 on `xen44` release, 3/3 on `xen43` release) mapped `[54, 55]`, bound secondary vector `55` alone and cleanly unbound it, bound both `[54, 55]` and cleanly unbound both, unmapped base `54`, and cleanly destroyed both domains leaving only `Domain-0` in `xl list`.

## Evidence tier

- **Live nested Intel VT-d precondition and normal-use verification (9/9 runs across `xen44` debug, `xen44` release, and `xen43` release):** proved live `iommu_intremap`, `nec-usb-xhci` (`Count=1/16 Maskable- 64bit+`), `XSM_DM_PRIV` PV64-stubdom Multi-MSI mapping with zero dom0 IRQ pre-grants, `-EBUSY` rejection on secondary unmap, independent secondary vector `XEN_DOMCTL_bind_pt_irq` while entry 0 is unbound, and clean unbind/unmap/teardown.
- **Compiled binary (`xen-syms`) and config inspection (`xen44` and `xen43` release/debug):** proved `unmap_domain_pirq()` single `forced_unbind` and loop-hoisted `-pirq`, `destroy_irq()` direct `xfree()` without `kill_timer`/`free_cpumask_var`, `pirq_guest_bind()` `_xzalloc` for `cpu_eoi_map` (`CONFIG_NR_CPUS=256`), and unconditional release/debug `BUG_ON(irq <= 0)` traps in `pirq_guest_unbind()`.
- **Source-code audit (`r44`, `r43`, `qemu-xen-4.22.0`, `qemu-xen-4.19.1`) and read-only bare-metal Qubes OS 4.3.2 hardware inspection (`perf2bm`, `perf3bm`, `amd1bm`):** confirmed single-vector QEMU passthrough and real `Count=1/8 Maskable- 64bit+` xHCI hardware.
- **Not executed (blocked by safety policy):** active unmap-while-bound trigger to panic Xen at `pirq_guest_unbind()` (`BUG_ON(irq <= 0)`) or trigger the `destroy_irq()` `eoi_timer` heap use-after-free on an unpatched hypervisor.
