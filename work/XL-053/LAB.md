# XL-053 lab results: X44-0146-02

## X44-0146-02 (`xen/arch/x86/irq.c:3070` in `r44`, `:3048` in `r43`)

LAB X44-0146-02: reproduced

`allocate_and_map_msi_pirq()` (`xen/arch/x86/irq.c:3020-3081` in `r44`, `:2998-3061` in `r43`) allocates a fresh dynamic IRQ and x86 APIC vector via `create_irq(NUMA_NO_NODE, true)` for `MAP_PIRQ_TYPE_MSI` (including `MAP_PIRQ_TYPE_MSI_SEG`, normalized to `MAP_PIRQ_TYPE_MSI` in `do_physdev_op()`) with `index = -1`, and unconditionally for `MAP_PIRQ_TYPE_MULTI_MSI`. When the caller supplies an explicit `pirq` that is already mapped to another IRQ on the target domain `d`, `allocate_pirq()` returns that `pirq` unchanged (because the brand-new `irq` has `current_pirq == 0`), and `map_domain_pirq()` (`irq.c:2206-2216` in `r44`, `:2186-2196` in `r43`) returns `0` before device lookup. `allocate_and_map_msi_pirq()` treats `0` as success, writes `*pirq_p = pirq`, and skips `destroy_irq(irq)` at `if ( ret )`. The allocated dynamic `irq_desc` stays `IRQ_USED` with its assigned x86 vector and `desc->handler == &no_irq_type`, mapped to no pirq on `d`, so unmapping the existing pirq or destroying both the target domain and its stub domain never frees it.

Key live observations:

1. **Defect reproduced 3/3 on `xen44 release` (`r44`, Xen `4.22.0`), 1/1 on `xen44 debug`, 3/3 on `xen43 release` (`r43`, Xen `4.19.6`), and 1/1 on `xen43 debug` (Case 2):**
   - Setup: unprivileged HVM64 XTF domain `d` with GSI 10 mapped to `pirq = 32` (`xc_physdev_map_pirq`), paired with an unprivileged PV64 XTF stub domain `s` linked via `xc_domain_set_target(s, d)` (`XSM_DM_PRIV`).
   - Four `PHYSDEVOP_map_pirq` calls from `s` targeting `d` with `index = -1`, `pirq = 32` (`MAP_PIRQ_TYPE_MSI` x2, `MAP_PIRQ_TYPE_MSI_SEG` x1, `MAP_PIRQ_TYPE_MULTI_MSI` with `entry_nr = 1` x1) all returned `rc = 0` and `pirq = 32`.
   - On `debug` builds, `xl dmesg` logged four verbatim warnings from `map_domain_pirq()` (`irq.c:2212` on `r44`, `irq.c:2192` on `r43`): `dom4: pirq 32 or irq 37..40 already mapped (0,10)`.
   - Before destroying `s` and `d`, `xl debug-keys q` showed `s`'s `Interrupts` rangeset gained the 4 newly allocated dynamic IRQs (`37-40` in run 1, `41-44` in run 2, `45-48` in run 3) while `d` remained `Interrupts { 10 }`. `xl debug-keys i` (`dump_irqs()`) did not list those 4 IRQs because `irq.c:2551` skips descriptors with `desc->handler == &no_irq_type`.
   - After destroying both `s` and `d` (`xl list` showed only `Domain-0`), dom0's next `xc_physdev_map_pirq_msi` probe on unbound `0000:00:1f.2` and subsequent `ahci` driver rebind skipped all 4 leaked IRQs every run (`37 -> 41` in run 1, `41 -> 45` in run 2, `45 -> 49` in run 3; total 12 permanently reserved dynamic IRQs `37..48` per release boot, confirmed across both `r44` and `r43`).
2. **Precondition verification (Case 1, no-passthrough HVM domain with `pirq = 2`):**
   - The finder (`XF44-0146/FINDINGS.md`) claimed that every x86 domain has ISA cascade `pirq = 2` pre-mapped to IRQ 2 by `init_domain_irq_mapping()`, making the leak reachable from an HVM stub domain without PCI passthrough.
   - Live testing on both `xen44` and `xen43` refuted that sub-claim: calling `PHYSDEVOP_map_pirq` with `pirq = 2` on an HVM domain with no mapped pirqs returned `-19` (`-ENODEV`) for all three MSI types and leaked 0 IRQs (`37 -> 37`, `41 -> 41`, `45 -> 45`).
   - Source explanation verified against `r44`/`r43`: `init_IO_APIC_traps()` (`xen/arch/x86/io_apic.c:1750`) calls `make_8259A_irq(irq)` only when `IO_APIC_IRQ(irq) && !irq_to_vector(irq)`. Because `irq_to_vector(2)` returns `IRQ_VECTOR_UNASSIGNED` (`-1`, truthy), `!irq_to_vector(2)` is false, bit 2 stays set in `io_apic_irqs` (`~0` from `io_apic.c:2013`), and `init_domain_irq_mapping()` (`irq.c:1372`) skips `i = 2`. Read-only checks on bare-metal Qubes OS 4.3.2 hosts `perf3bm` (Intel) and `amd1bm` (AMD) likewise show IO-APIC owning legacy IRQs 0, 1, 3..15.
   - This confirms the verifier's precondition (`XV-016B/VERIFY.md`): the target HVM domain must already have at least one pirq mapped to a real IRQ (as HVM qubes with passed-through PCI devices such as `sys-net` or `sys-usb` do).
3. **Normal-use and boundary controls (Case 0 + stock XTF):**
   - Stock `test-hvm64-example`, `test-pv64-example`, and standalone `test-hvm64-xl053-pirq-check` / `test-pv64-xl053-pirq-check` passed (`SUCCESS`) on both `xen44` and `xen43`.
   - Dom0 `xc_physdev_map_pirq_msi(dom0, index=-1, pirq=-1, 0000:00:1f.2)` followed by `xc_physdev_unmap_pirq(dom0, 818)` cleanly freed and reused the exact same dynamic IRQ across consecutive probes (`37 -> 37`, `41 -> 41`, `45 -> 45`).
   - An unprivileged PV64 domain without `xc_domain_set_target` received `-1` (`-EPERM`) with `Interrupts { }`.
   - The linked PV64 stub domain requesting a free `pirq = -1` for unassigned PCI BDF `00:1f.0` received `-19` (`-ENODEV`) and cleanly freed the temporary IRQ (`Interrupts { }`).
   - Rebinding `ahci` to `0000:00:1f.2` at the end of every run succeeded and acquired a working `PCI-MSI` IRQ.

No fix was written. Both throwaway `xenlab` VMs (`XL-053-r44` and `XL-053-r43`) were stopped and their overlays deleted.

### Where it ran

1. Nested KVM lab host (`hostname=xenlab`, `boot_id=843bd23c-1911-4b25-977e-80b053fa9928`, Linux `6.8.0-155-generic`) running two throwaway `xenlab` VMs sequentially:
   - `XL-053-r44` (`xen44 release`, dom0 `boot_id=28d9671f-66f5-48c5-aa9e-3f17c92bb3d4`, normal-use XTF + 3 runs; then rebooted into `xen44 debug`, dom0 `boot_id=2565aa9c-fb2e-4304-89fa-4c5cad3b28e2`, 1 run for verbatim `dprintk` lines).
   - `XL-053-r43` (`xen43 release`, dom0 `boot_id=60761b04-4d0b-40f2-bcd4-90b64bf489a0`, normal-use XTF + 3 runs; then rebooted into `xen43 debug`, dom0 `boot_id=8e868b6a-3c01-4d72-886b-1565cdf0d717`, 1 run for verbatim `dprintk` lines).
2. Read-only bare-metal Qubes OS 4.3.2 checks on `perf3bm` (`boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`, `logs/host/perf3bm_ref.log`) and `amd1bm` (`boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93`, `logs/host/amd1bm_ref.log`) to confirm IO-APIC legacy IRQ layout on real Qubes hardware. No tests ran and no locks were taken on bare metal.
3. Relevant differences between `xenlab` and a Qubes OS machine:
   - `xenlab` has no IOMMU (`virt_caps: pv hvm hap gnttab-v1`), so full `xl pci-attach` cannot run. Instead, the harness invokes the exact Xen hypercalls involved: dom0 links a PV64 XTF stub domain to an HVM64 XTF domain via `xc_domain_set_target`, maps an unused IO-APIC GSI (`10`) to `pirq = 32` on the HVM64 domain via `xc_physdev_map_pirq`, and the PV64 stub domain calls `__HYPERVISOR_physdev_op(PHYSDEVOP_map_pirq)` under `XSM_DM_PRIV`.
   - `xenlab` runs nested Xen with a Debian 13.8 PV dom0 (`gcc 14.2.0`) and hypervisors built from the Qubes `xen/.config` rather than Fedora 41 RPMs (`gcc 14.3.1`), and XTF `pv64`/`hvm64` guests instead of Qubes `linux-stubdom` + HVM AppVMs. The hypervisor `do_physdev_op()` / `allocate_and_map_msi_pirq()` / `map_domain_pirq()` code paths are identical.

### Versions

- `XL-053-r44` (`xen44 release`, `logs/r44-release/build_and_versions.log`, `logs/r44-release/xenlab_info.log`):
  - Image `xen44.qcow2` SHA-512: `78fc8a0fd36dd1abaf5d5319fa665cb21c7ac60141dcaaa7d0ea496e3f26d6d667fa7968b35e0361836481f7e69e9388bdd389bd11ac7c4a7921d5bab0e159f3`
  - `xl info`: `xen_version : 4.22.0`, `xen_extra : .0`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `nr_cpus : 4`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd` (tree `r44`: `RELEASE-4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`; Debian 13.8, no RPM)
  - Xen banner: `(XEN) [00000001f97bc328] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:18:31 UTC 2026`
  - IRQ limits: `(XEN) [000000020a82cac4] IRQ limits: 24 GSI, 808 MSI/MSI-X`
  - dom0 kernel: `Linux xen44 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64`
- `XL-053-r44` (`xen44 debug`, `logs/r44-debug/versions.log`, `logs/r44-debug/xenlab_info.log`):
  - `xl info`: `xen_version : 4.22.0`, `build_id : 55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`
  - Xen banner: `(XEN) [00000001e27e5e9d] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=y Mon Dec 21 18:18:48 UTC 2026`
  - IRQ limits: `(XEN) [00000001f524ca9d] IRQ limits: 24 GSI, 808 MSI/MSI-X`
- `XL-053-r43` (`xen43 release`, `logs/r43-release/build_and_versions.log`, `logs/r43-release/xenlab_info.log`):
  - Image `xen43.qcow2` SHA-512: `6cc2b0cfaabb7ea9cc74bddde5440e81f9f60d24d671984ce773722687f448a477429def91ddf524d2cd0f7807da4fc6f18e4d322248d2cd8e06e29305c907bd`
  - `xl info`: `xen_version : 4.19.6`, `xen_extra : .6`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `nr_cpus : 4`, `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2` (tree `r43`: `RELEASE-4.19.6` + `qubes-vmm-xen` `release4.3` rel 9 `60777e871b5a`; Debian 13.8, no RPM)
  - Xen banner: `(XEN) [00000001cca7f938] Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:17:30 UTC 2026`
  - IRQ limits: `(XEN) [00000001dec6bfdc] IRQ limits: 24 GSI, 808 MSI/MSI-X`
  - dom0 kernel: `Linux xen43 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64`
- `XL-053-r43` (`xen43 debug`, `logs/r43-debug/versions.log`, `logs/r43-debug/xenlab_info.log`):
  - `xl info`: `xen_version : 4.19.6`, `build_id : 5ad638fc94337b900b63772a1e8d43bb559474b1`
  - Xen banner: `(XEN) [00000001e9d8236b] Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=y Mon Dec 21 18:17:48 UTC 2026`
  - IRQ limits: `(XEN) [00000001fb6421fd] IRQ limits: 24 GSI, 808 MSI/MSI-X`
- Bare-metal Qubes OS 4.3.2 read-only references:
  - `perf3bm` (`logs/host/perf3bm_ref.log`): `Qubes release 4.3.2 (R4.3)`, `xen-hypervisor-4.19.6-7.fc41.x86_64`, `xen-runtime-4.19.6-7.fc41.x86_64`, `xen-libs-4.19.6-7.fc41.x86_64`, `build_id : 0a1946ddbfd092648ea4b98ef1a4d8e6ab115733`, `IRQ limits: 120 GSI, 2376 MSI/MSI-X`
  - `amd1bm` (`logs/host/amd1bm_ref.log`): `Qubes release 4.3.2 (R4.3)`, `xen-hypervisor-4.19.6-9.fc41.x86_64`, `xen-runtime-4.19.6-9.fc41.x86_64`, `xen-libs-4.19.6-9.fc41.x86_64`, `build_id : 893686539984cf2275dd415f89754cb2c87dede0`

### KSM state

- Lab host (`xenlab`, `boot_id=843bd23c-1911-4b25-977e-80b053fa9928`): `/sys/kernel/mm/ksm/run = 0` (`xenlab` also launches QEMU with `mem_merge=off`).
- `XL-053-r44` dom0 (`release` `boot_id=28d9671f-66f5-48c5-aa9e-3f17c92bb3d4`; `debug` `boot_id=2565aa9c-fb2e-4304-89fa-4c5cad3b28e2`): `/sys/kernel/mm/ksm/run = 0`.
- `XL-053-r43` dom0 (`release` `boot_id=60761b04-4d0b-40f2-bcd4-90b64bf489a0`; `debug` `boot_id=8e868b6a-3c01-4d72-886b-1565cdf0d717`): `/sys/kernel/mm/ksm/run = 0`.
- Bare-metal Qubes OS 4.3.2 references (`perf3bm`, `amd1bm`): `/sys/kernel/mm/ksm/run = 0`.

### Commands

Commands run on the lab host (`aws`, `S=/srv/qubes-lab/runs/completion-20261212/XL-053/scripts`), reusable by a fix lane against a patched hypervisor (substitute `xen43` for `xen44` to test `r43`):

```sh
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
xenlab start XL-053-r44 xen44 release
xenlab copy XL-053-r44 "$S/xl053-pirq-check" /opt/xtf/tests/
xenlab copy XL-053-r44 "$S/pirq_ctl.c" /root/pirq_ctl.c
xenlab copy XL-053-r44 "$S/run_x44_0146_02.py" /root/run_x44_0146_02.py
xenlab ssh XL-053-r44 '
  set -e
  make -C /opt/xtf -j4
  gcc -O2 -Wall -Wextra -Werror -o /root/pirq_ctl /root/pirq_ctl.c -lxenctrl
' < /dev/null

# Normal-use XTF checks (stock + standalone)
xenlab xtf XL-053-r44 test-pv64-example test-hvm64-example test-pv64-xl053-pirq-check test-hvm64-xl053-pirq-check

# Three reproduction runs (each includes Case 0 normal-use/XSM checks, Case 1 no-PT check, Case 2 mapped-pirq leak check)
for i in 1 2 3; do
  xenlab ssh XL-053-r44 "python3 /root/run_x44_0146_02.py --run-id $i" < /dev/null
done

# Optional debug-build pass for verbatim dprintk lines
xenlab reboot XL-053-r44 debug
xenlab ssh XL-053-r44 "python3 /root/run_x44_0146_02.py --run-id 1" < /dev/null

xenlab dmesg XL-053-r44
xenlab stop XL-053-r44
```

Expected behavior on a fixed hypervisor (for a later fix lane):
- Normal-use XTF checks still print `SUCCESS`, and `CASE 0 NORMAL-USE & BOUNDARY CHECKS: PASS` holds (dom0 MSI map/unmap reuses IRQ `37`, non-stub guest gets `-1`, stub unmapped-device call gets `-19` with `Interrupts { }`, and `ahci` rebinds cleanly on IRQ `37`).
- In Case 2, either `allocate_pirq()` / `map_domain_pirq()` rejects the conflicting pirq with a nonzero error (so `allocate_and_map_msi_pirq()` calls `destroy_irq(irq)`), or `allocate_and_map_msi_pirq()` destroys the newly created IRQ when `map_domain_pirq()` does not adopt it:
  - `stub` `Interrupts` rangeset stays `{ }` (no leaked IRQs granted to the stub domain).
  - After destroying `stub2` and `hvm2`, dom0's next `xc_physdev_map_pirq_msi` probe and `ahci` rebind still obtain the original dynamic IRQ (`37 -> 37`, `leaked_count=0`), and `run_x44_0146_02.py` prints `VERDICT RUN <n>: NOT_REPRODUCED`.

### Decisive lines, verbatim

From `logs/r44-release/run1.log` (`xen44 release`, Xen `4.22.0`, `boot_id=28d9671f-66f5-48c5-aa9e-3f17c92bb3d4`, `ksm_run=0`):

```text
--- CASE 0: Normal-use baseline & error-path cleanup ---
[case0-probe1] map_msi dom=0 index=-1 pirq_in=-1 segbus=0x0 devfn=0xfa entry=0 -> rc=0 errno=0 pirq_out=818
[case0-probe1] debug-key i: (XEN) [ 4021.324339]    IRQ:  37 vec:e3 PCI-MSI         status=002 aff:{0-3}/{0} mapped, unbound
[case0-probe1] dom0 caps during: (XEN) [ 4021.404032]     Interrupts { 1-37 }
[case0-probe1] unmap dom=0 pirq=818 -> rc=0 errno=0
[case0-probe1] dom0 caps after : (XEN) [ 4021.453540]     Interrupts { 1-36 }
[case0-probe2] map_msi dom=0 index=-1 pirq_in=-1 segbus=0x0 devfn=0xfa entry=0 -> rc=0 errno=0 pirq_out=818 -> probed_irq=37 (expected same IRQ 37 reused after clean unmap)
[case0-xsm] unpriv dom18 map(dom=16, MSI, idx=-1, pirq=2) -> rc=-1 pirq=2 | caps: (XEN) [ 4022.339390]     Interrupts { }
[case0-err-cleanup] stub dom17 map(dom=16, MSI, idx=-1, pirq=-1, bdf=00:1f.0) -> rc=-19 pirq=-1 | stub caps: (XEN) [ 4022.447745]     Interrupts { }
CASE 0 NORMAL-USE & BOUNDARY CHECKS: PASS

--- CASE 1: Pre-mapped pirq=2 on HVM domain without PCI passthrough ---
[case1-call] stub dom17 -> dom16 type=MAP_PIRQ_TYPE_MSI(0) idx=-1 pirq=2 entry_nr=0 => rc=-19 pirq=2
[case1-call] stub dom17 -> dom16 type=MAP_PIRQ_TYPE_MSI_SEG(3) idx=-1 pirq=2 entry_nr=0 => rc=-19 pirq=2
[case1-call] stub dom17 -> dom16 type=MAP_PIRQ_TYPE_MULTI_MSI(4) idx=-1 pirq=2 entry_nr=1 => rc=-19 pirq=2
[case1-result] no-passthrough pirq=2 next free dynamic IRQ 37 -> 37 (leaked_count=0; pirq=2 is unmapped because irq_to_vector(2)==-1)

--- CASE 2: Target HVM domain with already-mapped passthrough pirq=32 ---
[case2-setup] hvm2=19 stub2=20 | set_target stub=20 target=19 -> rc=0 errno=0 | map_gsi dom=19 gsi=10 pirq_in=32 -> rc=0 errno=0 pirq_out=32
[case2-before] hvm dom19 caps : (XEN) [ 4023.683006]     Interrupts { 10 }
[case2-before] stub dom20 caps: (XEN) [ 4023.706511]     Interrupts { }
[case2-call] stub dom20 -> dom19 type=MAP_PIRQ_TYPE_MSI#1(0) idx=-1 pirq=32 entry_nr=0 => rc=0 pirq=32
[case2-call] stub dom20 -> dom19 type=MAP_PIRQ_TYPE_MSI#2(0) idx=-1 pirq=32 entry_nr=0 => rc=0 pirq=32
[case2-call] stub dom20 -> dom19 type=MAP_PIRQ_TYPE_MSI_SEG(3) idx=-1 pirq=32 entry_nr=0 => rc=0 pirq=32
[case2-call] stub dom20 -> dom19 type=MAP_PIRQ_TYPE_MULTI_MSI(4) idx=-1 pirq=32 entry_nr=1 => rc=0 pirq=32
[case2-before-destroy] hvm dom19 caps : (XEN) [ 4023.803434]     Interrupts { 10 }
[case2-before-destroy] stub dom20 caps: (XEN) [ 4023.825122]     Interrupts { 37-40 }
[case2-before-destroy] debug-key i dynamic IRQs visible: [24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36]
[case2-after-destroy] xl list domains: ['Domain-0']
[case2-after-destroy] dom0 probe: map_msi dom=0 index=-1 pirq_in=-1 segbus=0x0 devfn=0xfa entry=0 -> rc=0 errno=0 pirq_out=818
[case2-after-destroy] debug-key i: (XEN) [ 4024.291201]    IRQ:  41 vec:7c PCI-MSI         status=002 aff:{0-3}/{0} mapped, unbound
[case2-after-destroy] dom0 caps during probe: (XEN) [ 4024.368147]     Interrupts { 1-36, 41 }
[case2-result] next free dynamic IRQ shifted 37 -> 41 (leaked_count=4 across 4 zero-return calls)

VERDICT RUN 1: REPRODUCED (c1_no_pt_pirq2_unmapped=True, c2_mapped_pirq_leaked=4 dynamic IRQs 37..40 remained reserved after domain destruction)
[cleanup] bind_ahci(0000:00:1f.2)=True
[cleanup] debug-key i ahci MSI: (XEN) [ 4024.530968]    IRQ:  41 vec:8c PCI-MSI         status=030 aff:{2}/{2} in-flight=0 d0:818(---)
```

Runs 2 and 3 on `xen44 release` (`logs/r44-release/run2.log`, `logs/r44-release/run3.log`):

```text
VERDICT RUN 2: REPRODUCED (c1_no_pt_pirq2_unmapped=True, c2_mapped_pirq_leaked=4 dynamic IRQs 41..44 remained reserved after domain destruction)
[cleanup] debug-key i ahci MSI: (XEN) [ 4028.907739]    IRQ:  45 vec:4d PCI-MSI         status=030 aff:{2}/{2} in-flight=0 d0:818(---)

VERDICT RUN 3: REPRODUCED (c1_no_pt_pirq2_unmapped=True, c2_mapped_pirq_leaked=4 dynamic IRQs 45..48 remained reserved after domain destruction)
[cleanup] debug-key i ahci MSI: (XEN) [ 4033.274597]    IRQ:  49 vec:c5 PCI-MSI         status=030 aff:{1}/{1} in-flight=0 d0:818(---)
```

From `logs/r44-debug/run1.log` (`xen44 debug`, Xen `4.22.0`, `boot_id=2565aa9c-fb2e-4304-89fa-4c5cad3b28e2`, `ksm_run=0`):

```text
[case2-xen-dmesg] (XEN) [   13.776743] /usr/src/xen-4.22.0/xen/arch/x86/irq.c:2212: dom4: pirq 32 or irq 37 already mapped (0,10)
[case2-xen-dmesg] (XEN) [   13.783254] /usr/src/xen-4.22.0/xen/arch/x86/irq.c:2212: dom4: pirq 32 or irq 38 already mapped (0,10)
[case2-xen-dmesg] (XEN) [   13.791144] /usr/src/xen-4.22.0/xen/arch/x86/irq.c:2212: dom4: pirq 32 or irq 39 already mapped (0,10)
[case2-xen-dmesg] (XEN) [   13.799762] /usr/src/xen-4.22.0/xen/arch/x86/irq.c:2212: dom4: pirq 32 or irq 40 already mapped (0,10)
[case2-before-destroy] stub dom5 caps: (XEN) [   13.882880]     Interrupts { 37-40 }
[case2-after-destroy] debug-key i: (XEN) [   14.343857]    IRQ:  41 vec:72 PCI-MSI         status=002 aff:{0-3}/{0} mapped, unbound
VERDICT RUN 1: REPRODUCED (c1_no_pt_pirq2_unmapped=True, c2_mapped_pirq_leaked=4 dynamic IRQs 37..40 remained reserved after domain destruction)
```

From `logs/r43-release/run1..3.log` and `logs/r43-debug/run1.log` (`xen43`, Xen `4.19.6`, `ksm_run=0`):

```text
# r43-release run1..3 (boot_id=60761b04-4d0b-40f2-bcd4-90b64bf489a0)
VERDICT RUN 1: REPRODUCED (c1_no_pt_pirq2_unmapped=True, c2_mapped_pirq_leaked=4 dynamic IRQs 37..40 remained reserved after domain destruction)
VERDICT RUN 2: REPRODUCED (c1_no_pt_pirq2_unmapped=True, c2_mapped_pirq_leaked=4 dynamic IRQs 41..44 remained reserved after domain destruction)
VERDICT RUN 3: REPRODUCED (c1_no_pt_pirq2_unmapped=True, c2_mapped_pirq_leaked=4 dynamic IRQs 45..48 remained reserved after domain destruction)

# r43-debug run1 (boot_id=8e868b6a-3c01-4d72-886b-1565cdf0d717)
[case2-xen-dmesg] (XEN) [   13.226309] /usr/src/xen-4.19.6/xen/arch/x86/irq.c:2192: dom4: pirq 32 or irq 37 already mapped (0,10)
[case2-xen-dmesg] (XEN) [   13.234445] /usr/src/xen-4.19.6/xen/arch/x86/irq.c:2192: dom4: pirq 32 or irq 38 already mapped (0,10)
[case2-xen-dmesg] (XEN) [   13.242400] /usr/src/xen-4.19.6/xen/arch/x86/irq.c:2192: dom4: pirq 32 or irq 39 already mapped (0,10)
[case2-xen-dmesg] (XEN) [   13.249632] /usr/src/xen-4.19.6/xen/arch/x86/irq.c:2192: dom4: pirq 32 or irq 40 already mapped (0,10)
VERDICT RUN 1: REPRODUCED (c1_no_pt_pirq2_unmapped=True, c2_mapped_pirq_leaked=4 dynamic IRQs 37..40 remained reserved after domain destruction)
```

### Normal-use check

Both trees passed stock XTF normal-use tests (`logs/r44-release/normal_xtf.log`, `logs/r43-release/normal_xtf.log`):

```text
Combined test results:
test-hvm64-example                       SUCCESS
test-pv64-example                        SUCCESS
test-hvm64-xl053-pirq-check              SUCCESS
test-pv64-xl053-pirq-check               SUCCESS
```

In addition, every run executed Case 0 before testing the defect:
- Two consecutive dom0 `xc_physdev_map_pirq_msi` + `xc_physdev_unmap_pirq` cycles on `0000:00:1f.2` recycled the exact same dynamic IRQ (`37 -> 37`, `41 -> 41`, `45 -> 45`).
- A non-stub PV64 guest attempting `PHYSDEVOP_map_pirq` on the HVM target received `-1` (`-EPERM`) with `Interrupts { }`.
- The linked PV64 stub domain calling `PHYSDEVOP_map_pirq` with free `pirq = -1` on unassigned PCI BDF `00:1f.0` received `-19` (`-ENODEV`) and freed the temporary dynamic IRQ (`Interrupts { }`).
- Rebinding `ahci` to `0000:00:1f.2` after every run restored a working `PCI-MSI` interrupt (`d0:818(---)`).

### Evidence tier

- **Live pre-fix observation (nested KVM `xenlab`, KSM off, unmodified Qubes-patched Xen `r44` `4.22.0` and `r43` `4.19.6`, release and debug builds):** 3/3 release + 1/1 debug reproductions on `r44`, and 3/3 release + 1/1 debug reproductions on `r43`, showing `PHYSDEVOP_map_pirq` returning `0` on an already-mapped pirq for `MAP_PIRQ_TYPE_MSI` (`index = -1`), `MAP_PIRQ_TYPE_MSI_SEG` (`index = -1`), and `MAP_PIRQ_TYPE_MULTI_MSI`, granting the newly created dynamic IRQs to the stub domain, omitting them from `dump_irqs()`, and leaving them permanently unfreed after destroying both the stub domain and target HVM domain (proven by monotonic upward shift of dom0's next allocated dynamic IRQ across 3 consecutive runs: `37 -> 41 -> 45 -> 49`).
- **Source-inferred follow-on:** Host-wide exhaustion (`create_irq()` returning `-ENOSPC` / `allocate_and_map_msi_pirq()` returning `-EINVAL` after depleting all `nr_irqs - nr_irqs_gsi` dynamic IRQs or x86 APIC vectors) was not driven to full exhaustion in this bounded QA test; it follows directly from `create_irq()`'s linear scan (`irq.c:270-278`) and the observed non-reclamation of every leaked IRQ across domain teardown.
- **Bare-metal Qubes OS 4.3.2 (`perf3bm`, `amd1bm`):** read-only hardware reference check only (confirming IO-APIC owns legacy IRQs 0, 1, 3..15 so Case 1's `pirq = 2` behavior matches real Qubes hardware).
