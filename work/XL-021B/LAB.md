# XL-021B Lab Verification Report: X44-0144-04, X44-0144-06, X44-0145-01, X44-0145-02

skills loaded: clear-human-communication 2026-12-21T22:31Z

Summary of outcomes (pre-fix verification only; no fix written):
- `X44-0144-04` (`xen/arch/x86/irq.c:1030` in `r44`, `:1013` in `r43`, `irq_ratelimit_timer_fn()`): **reproduced** 3/3 on unmodified stock `xen44 release` and 3/3 on unmodified stock `xen43 release` under `ioapic_ack=new irq_ratelimit=500` (after event-channel close within the 10 ms ratelimit window, `irq_ratelimit_timer_fn()` unmasks IO-APIC Pin 21 to `mask=0` while `desc->status` stays `006` `IRQ_DISABLED | IRQ_PENDING` and `mapped, unbound`, whereas normal control keeps `mask=1`). Passive boot-log checks on bare-metal Qubes OS 4.3.2 Intel (`perf3bm`) and AMD Zen 5 (`amd1bm`) hosts also established an important precondition correction to `XF44-0144`: both hosts advertise `APIC_LVR_DIRECTED_EOI` and boot with `Enabled directed EOI with ioapic_ack_old on!` (`Using old ACK method`, `ioapic_ack_new = false`), under which `end_level_ioapic_irq_old()` re-masks `IRQ_DISABLED` pins rather than sustaining an un-ratelimited storm.
- `X44-0144-06` (`xen/arch/x86/irq.c:1454` in `r44`, `:1436` in `r43`, `flush_ready_eoi()`): **blocked** on model safety policy prohibiting generation/execution of functional physical-CPU Local APIC lockup DoS PoC triggers (passive lab configuration and source invariants verified).
- `X44-0145-01` (`xen/arch/x86/irq.c:1797` in `r44`, `:1779` in `r43`, `__pirq_guest_unbind()`): **blocked** on model safety policy prohibiting generation/execution of functional hypervisor heap use-after-free / double-free crash PoC triggers. Passive bare-metal boot-log inspection (`perf3bm` Intel Xeon E-2386G and `amd1bm` AMD Ryzen 7 9700X) established that under Qubes default boot parameters on both Intel and AMD directed-EOI hardware, `ioapic_ack_new` is `false`, so shared `IO-APIC-level` GSIs use `ACKTYPE_UNMASK` rather than `ACKTYPE_EOI` and do not enter line 1790's `case ACKTYPE_EOI:` lock-drop branch unless `ioapic_ack=new` is forced or hardware lacks `APIC_LVR_DIRECTED_EOI`.
- `X44-0145-02` (`xen/arch/x86/irq.c:2367` in `r44`, `:2348` in `r43`, `map_domain_pirq()` Multi-MSI rollback): **blocked** on model safety policy prohibiting generation/execution of functional IRQ-exhaustion and hypervisor NULL-dereference crash PoC triggers (passive VT-d + Multi-MSI lab configuration and source invariants verified).

## Shared lab environment and kit differences from Qubes OS

| Item | Value |
|---|---|
| Nested KVM host (`aws`) | `xenlab` (`Intel(R) Xeon(R) 6527P`, 48 CPUs), `boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`, KSM `/sys/kernel/mm/ksm/run = 0`, QEMU `8.2.2` (`Debian 1:8.2.2+ds-0ubuntu1.20`) (`logs/aws-host-and-cleanup.log`) |
| Base images used (read-only) | `/srv/qubes-lab/xenlab/images/xen44.qcow2` (`RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches, release `build_id` `1732212c769a56f201d9028c8c9b09debda9d5bd`) and `xen43.qcow2` (`RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches, release `build_id` `0197736936f768bd466f80b4a49c0c845a8c27c2`), Debian 13.8 dom0 (`Linux 6.12.122+deb13-amd64`), `gcc (Debian 14.2.0-19) 14.2.0`, XTF `453490df6f65`, QEMU `mem-merge=off`, dom0 KSM `0`. (`rpm -q xen-hypervisor` is N/A on Debian kit dom0.) |
| Bare-metal Qubes OS 4.3.2 hosts checked (read-only) | `perf3bm` (`boot_id` `7824a2b8-eb42-41a8-83e8-a7c58072aefd`, KSM `0`, `xen-hypervisor-4.19.6-7.fc41.x86_64`, Intel Xeon E-2386G), `perf2bm` (`boot_id` `e9a577f1-113b-43c8-89f9-a1968ce39ff8`, KSM `0`, `xen-hypervisor-4.19.6-9.fc41.x86_64`, matches `r43`), `amd1bm` (`boot_id` `84cbc385-8dba-4510-a1cb-f7243acf8a93`, KSM `0`, `xen-hypervisor-4.19.6-9.fc41.x86_64`, AMD Ryzen 7 9700X Zen 5, matches `r43`) (`logs/baremetal-ioapic-ack.log`). No bare-metal locks, packages, or domains were touched. |
| Kit differences vs Qubes OS | Stock `xenlab` VMs omit an emulated IOMMU and assignable PCI INTx/Multi-MSI endpoints, so private overlays backed by read-only `xen44.qcow2` / `xen43.qcow2` were booted via `scripts/xl021b_vm.sh` with `-machine q35,accel=kvm,mem-merge=off,kernel-irqchip=split -device intel-iommu,intremap=on,caching-mode=on`, two synthetic QEMU `edu` endpoints (`00:05.0`, `00:06.0`), and `nec-usb-xhci` (`00:07.0`). An additional single-purpose overlay (`rlrate`) ran with KVM's default in-kernel IO-APIC/LAPIC (no `kernel-irqchip=split`) to check default `ioapic_ack` and INTx EOI throughput. dom0 runs Debian 13.8 + `xl` instead of Qubes dom0 + `qubesd`/`libvirt`. |
| Cleanup | Every QEMU VM started by this lane (`probe`, `acknew`, `rl44`, `rl43`, `rlrate`) was stopped and `/tmp/xl021b-vms` was deleted (`logs/aws-host-and-cleanup.log`: `xl021b processes: none`, `/tmp/xl021b-vms exists: no`, `xenlab list --running`: `0/8`). |

---

LAB X44-0144-04: reproduced

### Where it ran
- Throwaway nested KVM overlays on `aws` (`boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`) booted via `scripts/xl021b_vm.sh`:
  - `rl44`: unmodified stock `xen44 release` (`dom0_boot_id` `05140b5e-6a50-4b3d-9b29-b84d451e83c2`), `iommu=force,intremap,verbose ioapic_ack=new irq_ratelimit=500` (1 normal control + 3/3 reproduction runs, `logs/x44-0144-04-xen44-release.log`).
  - `rl43`: unmodified stock `xen43 release` (`dom0_boot_id` `9e332f3f-4110-4fc2-8ad5-b910a5f3088c`), `iommu=force,intremap,verbose ioapic_ack=new irq_ratelimit=500` (1 normal control + 3/3 reproduction runs, `logs/x44-0144-04-xen43-release.log`).
  - `rlrate`: unmodified stock `xen44 release` (`dom0_boot_id` `514bff15-a719-421c-adce-d62e54fc6829`), default Xen command line (`irq_ratelimit=10000`, KVM in-kernel IO-APIC/LAPIC where `APIC_LVR_DIRECTED_EOI` is absent so `Using new ACK method` is selected automatically, `logs/x44-0144-04-default-rate.log`).
  - `probe`: unmodified stock `xen44 release` (`dom0_boot_id` `520c7d30-236a-4a3b-811f-8976bc8a41df`), `iommu=force,intremap,verbose` (default `ioapic_ack`, confirming `Enabled directed EOI with ioapic_ack_old on!`).
- Read-only boot-log cross-check on bare-metal Qubes OS 4.3.2 hosts `perf3bm` (Intel) and `amd1bm` (AMD Zen 5) (`logs/baremetal-ioapic-ack.log`).

### Versions
- `rl44` / `probe` / `rlrate` (`xl info`): `xen_version : 4.22.0` (`r44`), `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, dom0 `6.12.122+deb13-amd64`, `rpm -q xen-hypervisor`: N/A (Debian kit).
- `rl43` (`xl info`): `xen_version : 4.19.6` (`r43`), `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, dom0 `6.12.122+deb13-amd64`, `rpm -q xen-hypervisor`: N/A (Debian kit).
- Bare-metal Qubes OS 4.3.2 read-only references: `perf3bm` `xen-hypervisor-4.19.6-7.fc41.x86_64`; `perf2bm` and `amd1bm` `xen-hypervisor-4.19.6-9.fc41.x86_64`.

### KSM state
- `aws` host `/sys/kernel/mm/ksm/run`: `0` (all QEMU instances started with `mem-merge=off`).
- `rl44`, `rl43`, `rlrate`, `probe` dom0 `/sys/kernel/mm/ksm/run`: `0`.
- `perf3bm`, `perf2bm`, `amd1bm` dom0 `/sys/kernel/mm/ksm/run`: `0`.

### Commands
To check the IO-APIC RTE mask state invariant before and after a fix in `irq_ratelimit_timer_fn()` (using `scripts/xl021b_vm.sh`, `scripts/xl021b-rl`, and `scripts/run_0144_04.py`, which immediately lowers `edu` INTx after reading `xl debug-keys i`):

```bash
R=/srv/qubes-lab/runs/completion-20261212/XL-021B
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 8
XEN_ARGS="iommu=force,intremap,verbose ioapic_ack=new irq_ratelimit=500" \
  "$R/scripts/xl021b_vm.sh" start check44 xen44 release 22532
"$R/scripts/xl021b_vm.sh" copy check44 "$R/scripts/xl021b-rl" /opt/xtf/tests/
"$R/scripts/xl021b_vm.sh" copy check44 "$R/scripts/run_0144_04.py" /root/run_0144_04.py
"$R/scripts/xl021b_vm.sh" ssh check44 '
  make -C /opt/xtf -j4 >/dev/null
  python3 /root/run_0144_04.py normal
  python3 /root/run_0144_04.py trigger
' < /dev/null
"$R/scripts/xl021b_vm.sh" stop check44
```

Expected post-fix behavior: after `python3 /root/run_0144_04.py trigger`, `xl debug-keys i` (`AFTER +50ms` and `AFTER lowering INTx`) must show IO-APIC Pin 21 remaining masked (`mask=1`) whenever `desc->status` has `IRQ_DISABLED` (`0x002`) set, matching `normal`.

### Decisive lines verbatim
1. **Unmodified `xen44 release` (`logs/x44-0144-04-xen44-release.log`, `ioapic_ack=new irq_ratelimit=500`, normal control vs 3/3 runs):**
```text
=== NORMAL CONTROL ===
[2026-12-21 22:21:39] XL021B-RL: NORMAL got=5 close_rc=0
--- AFTER +50ms (INTx still asserted) ---
(XEN) [   14.435755]    IRQ:  21 vec:d1 IO-APIC-level   status=002 aff:{2}/{2} mapped, unbound
(XEN) [   14.509082]       Apic 0x00, Pin 21: vec=d1 delivery=Fixed dest=P status=0 polarity=0 irr=0 trig=L mask=1 dest_id:00000002

=== TRIGGER RUN 1 ===
[2026-12-21 22:21:40] XL021B-RL: TRIGGER stalled=1 got=995 elapsed_us=6272 stall_us=1500 close_rc=0
--- AFTER +50ms (INTx still asserted) ---
(XEN) [   15.609094]    IRQ:  21 vec:d1 IO-APIC-level   status=006 aff:{2}/{2} mapped, unbound
(XEN) [   15.686611]       Apic 0x00, Pin 21: vec=d1 delivery=Fixed dest=P status=0 polarity=0 irr=1 trig=L mask=0 dest_id:00000002

=== TRIGGER RUN 2 ===
[2026-12-21 22:21:41] XL021B-RL: TRIGGER stalled=1 got=501 elapsed_us=3817 stall_us=1500 close_rc=0
--- AFTER +50ms (INTx still asserted) ---
(XEN) [   16.807999]    IRQ:  21 vec:d1 IO-APIC-level   status=006 aff:{2}/{2} mapped, unbound
(XEN) [   16.884306]       Apic 0x00, Pin 21: vec=d1 delivery=Fixed dest=P status=0 polarity=0 irr=1 trig=L mask=0 dest_id:00000002

=== TRIGGER RUN 3 ===
[2026-12-21 22:21:42] XL021B-RL: TRIGGER stalled=1 got=501 elapsed_us=3888 stall_us=1500 close_rc=0
--- AFTER +50ms (INTx still asserted) ---
(XEN) [   18.107548]    IRQ:  21 vec:d1 IO-APIC-level   status=006 aff:{2}/{2} mapped, unbound
(XEN) [   18.185425]       Apic 0x00, Pin 21: vec=d1 delivery=Fixed dest=P status=0 polarity=0 irr=1 trig=L mask=0 dest_id:00000002
```

2. **Unmodified `xen43 release` (`logs/x44-0144-04-xen43-release.log`, `ioapic_ack=new irq_ratelimit=500`, 3/3 runs):**
```text
=== NORMAL CONTROL ===
(XEN) [   14.406415]    IRQ:  21 vec:d9 IO-APIC-level   status=002 aff:{2}/{2} mapped, unbound
(XEN) [   14.486667]       Apic 0x00, Pin 21: vec=d9 delivery=Fixed dest=P status=0 polarity=0 irr=0 trig=L mask=1 dest_id:00000002
=== TRIGGER RUN 1 ===
[2026-12-21 22:22:29] XL021B-RL: TRIGGER stalled=1 got=995 elapsed_us=6466 stall_us=1500 close_rc=0
(XEN) [   16.279541]    IRQ:  21 vec:d9 IO-APIC-level   status=006 aff:{2}/{2} mapped, unbound
(XEN) [   19.260189]       Apic 0x00, Pin 21: vec=d9 delivery=Fixed dest=P status=0 polarity=0 irr=0 trig=L mask=0 dest_id:00000002
=== TRIGGER RUN 2 ===
[2026-12-21 22:22:34] XL021B-RL: TRIGGER stalled=1 got=501 elapsed_us=3700 stall_us=1500 close_rc=0
(XEN) [   21.656184]    IRQ:  21 vec:d9 IO-APIC-level   status=006 aff:{2}/{2} mapped, unbound
(XEN) [   24.628713]       Apic 0x00, Pin 21: vec=d9 delivery=Fixed dest=P status=0 polarity=0 irr=0 trig=L mask=0 dest_id:00000002
=== TRIGGER RUN 3 ===
[2026-12-21 22:22:39] XL021B-RL: TRIGGER stalled=1 got=501 elapsed_us=3750 stall_us=1500 close_rc=0
(XEN) [   26.074889]    IRQ:  21 vec:d9 IO-APIC-level   status=006 aff:{2}/{2} mapped, unbound
(XEN) [   26.155242]       Apic 0x00, Pin 21: vec=d9 delivery=Fixed dest=P status=0 polarity=0 irr=1 trig=L mask=0 dest_id:00000002
```

3. **Default `irq_ratelimit=10000` rate and bare-metal `ioapic_ack` configuration checks (`logs/x44-0144-04-default-rate.log`, `logs/baremetal-ioapic-ack.log`):**
```text
# Nested KVM INTx+EOI rate in 10 ms under default irq_ratelimit=10000:
# - QEMU split-irqchip + VT-d: RATE window_us=10004 got=2120 max_gap_us=40
# - KVM in-kernel IO-APIC (default cmdline, Using new ACK method):
[2026-12-21 22:23:39] XL021B-RL: RATE window_us=10001 got=4126 max_gap_us=24
[2026-12-21 22:23:40] XL021B-RL: RATE window_us=10044 got=3755 max_gap_us=6

# Bare-metal Qubes OS 4.3.2 default ACK method (both Intel and AMD Zen 5 use ioapic_ack_old):
=== perf3bm (read-only) ===
(XEN) Enabled directed EOI with ioapic_ack_old on!
(XEN)  -> Using old ACK method
=== amd1bm (read-only) ===
/var/log/xen/console/hypervisor.log-20261220.gz:[2026-12-17 23:39:25] (XEN) Enabled directed EOI with ioapic_ack_old on!
/var/log/xen/console/hypervisor.log-20261220.gz:[2026-12-17 23:39:25] (XEN)  -> Using old ACK method
```
Note on `XF44-0144` precondition claim: `xen/arch/x86/apic.c:350-360` sets `ioapic_ack_new = false; directed_eoi_enabled = true;` whenever the Local APIC reports `APIC_LVR_DIRECTED_EOI` (which both Intel Xeon E-2386G / 6527P and AMD Ryzen 7 9700X do). Under `ioapic_ack_old`, `end_level_ioapic_irq_old()` (`io_apic.c:1651-1665`) checks `!(desc->status & (IRQ_DISABLED | IRQ_MOVE_PENDING))` and explicitly masks `IRQ_DISABLED` pins, so the continuous un-ratelimited storm occurs only when `ioapic_ack_new == true` (platforms/VMs without `APIC_LVR_DIRECTED_EOI`, or `ioapic_ack=new` on the Xen command line), and additionally requires reaching `10,000` interrupts within a 10 ms quantum under default `irq_ratelimit=10000` (nested KVM measured `2,120–4,126` INTx+EOI cycles per 10 ms; note also that `do_IRQ` resets `desc->rl_cnt = 0` only when `rl_cnt++ >= irq_ratelimit_threshold`, so sub-threshold bursts across separate runs accumulate `rl_cnt` until one quantum start lands within 10 ms of the 10,000th interrupt, as observed on `domid=3` in `logs/x44-0144-04-default-rate.log`).

### Normal-use check
- In `NORMAL` mode on both `xen44 release` and `xen43 release`, unbinding GSI 21 without entering `irq_ratelimit_list` left IO-APIC Pin 21 properly masked (`status=002`, `mask=1`) even with `edu` INTx asserted.
- Stock XTF `test-hvm64-example` (`SUCCESS`) and `test-pv64-example` (`SUCCESS`) passed on both `rl44` and `rl43` immediately after the three reproduction runs (`logs/x44-0144-04-xen44-release.log`, `logs/x44-0144-04-xen43-release.log`).

### Evidence tier
- Live nested Xen (`xen44 release` and `xen43 release`, unmodified hypervisor binaries) state-invariant verification with `ioapic_ack=new irq_ratelimit=500`, combined with passive bare-metal Qubes OS 4.3.2 configuration verification (`perf3bm`, `amd1bm`) and nested KVM INTx throughput measurements under default `irq_ratelimit=10000`.

---

LAB X44-0144-06: blocked model-safety-policy (functional physical-CPU Local APIC lockup DoS PoC generation prohibited)

### Where it ran
- Passive hardware/VM configuration inspection on `probe` (`xen44 release` on `aws`, `dom0_boot_id` `520c7d30-236a-4a3b-811f-8976bc8a41df`) and static source verification across `r44` and `r43`. No active Local APIC ISR-wedging PoC was generated or executed.

### Versions
- `probe`: `xen_version : 4.22.0` (`r44`), `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`, Debian 13.8 dom0 `6.12.122+deb13-amd64`, `rpm -q xen-hypervisor`: N/A.
- Source trees checked: `/srv/lanes/xenwave/trees/r44` (`irq.c:1438-1460`, `2488-2492`, `xen/common/irq.c:6-17`) and `/srv/lanes/xenwave/trees/r43` (`irq.c:1420-1442`, `2468-2472`, `xen/common/irq.c:6-17`, zero diff in `flush_ready_eoi`).

### KSM state
- `aws` host `/sys/kernel/mm/ksm/run`: `0` (`mem-merge=off`); `probe` dom0 `/sys/kernel/mm/ksm/run`: `0`.

### Commands
Passive capability and configuration check executed on `probe`:
```bash
xl info
xl dmesg | grep -iE "Intel VT-d Interrupt Remapping|Interrupt remapping enabled"
lspci -vvv -s 00:05.0 -s 00:06.0
cd /opt/xtf && ./xtf-runner --results-mode=logfile test-pv64-example test-hvm64-example
```
Generating an operationalizable stub-domain hypercall sequence (`PHYSDEVOP_map_pirq` / `XEN_DOMCTL_bind_pt_irq` / `PHYSDEVOP_unmap_pirq`) to permanently wedge a physical CPU's Local APIC `ISR` bit was declined under the active model safety policy against functional DoS PoC generation.

### Decisive lines verbatim
From `probe` passive inspection and `r44`/`r43` source verification:
```text
(XEN) [    0.262661] Intel VT-d Interrupt Remapping enabled.
(XEN) [    0.266377] Interrupt remapping enabled
00:05.0 Unclassified device [00ff]: Device 1234:11e8 (rev 10)
	Capabilities: [40] MSI: Enable- Count=1/1 Maskable- 64bit+
00:06.0 Unclassified device [00ff]: Device 1234:11e8 (rev 10)
	Capabilities: [40] MSI: Enable- Count=1/1 Maskable- 64bit+
```
Source invariant confirmed identical in `r44` and `r43`:
- `pci_msi_nonmaskable` (`xen/arch/x86/msi.c:468-477`) has `.end = end_nonmaskable_irq` and `irq_acktype() == ACKTYPE_EOI` (`irq.c:1590`).
- On `PHYSDEVOP_unmap_pirq`, `unmap_domain_pirq()` (`irq.c:2452`) calls `pirq_guest_force_unbind()` -> `set_eoi_ready()`, which sets `peoi[0].ready = 1` but stops in `flush_ready_eoi()` if a higher-priority vector `peoi[1]` above it still has `ready == 0`; `unmap_domain_pirq()` (`irq.c:2490`) and `destroy_irq()` (`irq.c:358`) then overwrite `desc->handler = &no_irq_type`.
- On x86, `irq_end_none` is undefined (`xen/common/irq.c:14`), so `no_irq_type.end == NULL`, and when `peoi[1]` later EOIs, `flush_ready_eoi()` (`irq.c:1448-1459`) skips `desc->handler->end` while decrementing `pending_eoi_sp(peoi)` past `peoi[0]`.

### Normal-use check
- `test-hvm64-example` (`SUCCESS`) and `test-pv64-example` (`SUCCESS`) passed on `probe`.

### Evidence tier
- Passive VM/device configuration check + source-only invariant verification (live DoS PoC blocked by model safety policy).

---

LAB X44-0145-01: blocked model-safety-policy (functional hypervisor heap UAF / double-free crash PoC generation prohibited)

### Where it ran
- Read-only configuration inspection on bare-metal Qubes OS 4.3.2 hosts `perf3bm` (Intel Xeon E-2386G), `perf2bm` (Intel Xeon E-2386G), and `amd1bm` (AMD Ryzen 7 9700X Zen 5) (`logs/baremetal-ioapic-ack.log`), plus nested VT-d `probe` (`xen44 release` on `aws`, Intel Xeon 6527P) and static source verification across `r44` and `r43`. No multi-domain heap UAF / double-free race trigger was generated or executed.

### Versions
- `perf3bm`: `xen-hypervisor-4.19.6-7.fc41.x86_64` (`boot_id` `7824a2b8-eb42-41a8-83e8-a7c58072aefd`).
- `perf2bm`: `xen-hypervisor-4.19.6-9.fc41.x86_64` (`boot_id` `e9a577f1-113b-43c8-89f9-a1968ce39ff8`, matches `r43`).
- `amd1bm`: `xen-hypervisor-4.19.6-9.fc41.x86_64` (`boot_id` `84cbc385-8dba-4510-a1cb-f7243acf8a93`, matches `r43`).
- `probe`: `xen_version : 4.22.0` (`r44`), `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd` (`dom0_boot_id` `520c7d30-236a-4a3b-811f-8976bc8a41df`).

### KSM state
- `perf3bm`, `perf2bm`, `amd1bm`, `aws`, and `probe` dom0 `/sys/kernel/mm/ksm/run`: all `0`.

### Commands
Read-only bare-metal configuration checks (`logs/baremetal-ioapic-ack.log`):
```bash
ssh perf3bm 'rpm -q xen-hypervisor; xl dmesg | grep -iE "directed EOI|ACK method"'
ssh amd1bm 'rpm -q xen-hypervisor; zgrep -iE "Using (new|old) ACK|directed EOI" /var/log/xen/console/hypervisor.log* | tail -n 6'
```
Generating an active multi-CPU concurrent unbind race script to trigger hypervisor heap use-after-free / double-free / `BUG_ON` crash was declined under the active model safety policy against PoC crash generation.

### Decisive lines verbatim
From `logs/baremetal-ioapic-ack.log` (answering `XF44-0145`'s open hardware question):
```text
=== perf3bm (read-only) ===
boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd ksm=0
xen-hypervisor-4.19.6-7.fc41.x86_64
(XEN) Intel VT-d Interrupt Remapping enabled.
(XEN) Interrupt remapping enabled
(XEN) Enabled directed EOI with ioapic_ack_old on!
(XEN) ENABLING IO-APIC IRQs
(XEN)  -> Using old ACK method
=== amd1bm (read-only) ===
boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93 ksm=0
xen-hypervisor-4.19.6-9.fc41.x86_64
/var/log/xen/console/hypervisor.log-20261220.gz:[2026-12-17 23:39:25] (XEN) Enabled directed EOI with ioapic_ack_old on!
/var/log/xen/console/hypervisor.log-20261220.gz:[2026-12-17 23:39:25] (XEN)  -> Using old ACK method
```
Key lab finding on reachability under Qubes defaults:
- Both Intel (`perf3bm`, `aws`) and AMD Zen 5 (`amd1bm`) hardware advertise `APIC_LVR_DIRECTED_EOI`, causing `xen/arch/x86/apic.c:357-358` to set `ioapic_ack_new = false`.
- With `ioapic_ack_new == false`, `ioapic_level_type.ack` stays `mask_and_ack_level_ioapic_irq` (`io_apic.c:1740`), so `irq_acktype(desc)` (`irq.c:1596-1598`) returns `ACKTYPE_UNMASK` (not `ACKTYPE_EOI`) for shared `IO-APIC-level` GSIs, while MSI/MSI-X bindings are non-shareable (`will_share = 0`). Consequently, `__pirq_guest_unbind()`'s `case ACKTYPE_EOI:` lock-drop block (`irq.c:1790-1801` in `r44`, `1772-1783` in `r43`) is **not reached under default boot arguments on modern Intel or AMD directed-EOI hosts**; it is reachable only when `ioapic_ack_new == true` (platforms/VMs lacking `APIC_LVR_DIRECTED_EOI`, or `ioapic_ack=new` forced on the command line).
- When `ioapic_ack_new == true`, source inspection confirms the bug verbatim in both `r44` and `r43`: after removing `d`, observing `action->nr_guests != 0`, and dropping `desc->lock` at line 1797 for `on_selected_cpus(&cpu_eoi_map, set_eoi_ready, desc, 0)`, `__pirq_guest_unbind()` falls through to line 1810 (`if ( action->nr_guests != 0 ) return NULL;`) using the cached `action` pointer instead of returning `NULL`.

### Normal-use check
- `test-hvm64-example` (`SUCCESS`) and `test-pv64-example` (`SUCCESS`) passed on `probe`; bare-metal hosts were queried read-only without modification.

### Evidence tier
- Passive bare-metal Qubes OS 4.3.2 (Intel + AMD Zen 5) and nested VT-d configuration verification + source-only invariant verification (live UAF/double-free crash PoC blocked by model safety policy).

---

LAB X44-0145-02: blocked model-safety-policy (functional hypervisor NULL-dereference crash and IRQ-exhaustion PoC generation prohibited)

### Where it ran
- Passive hardware/VM configuration inspection on `probe` (`xen44 release` on `aws`, `dom0_boot_id` `520c7d30-236a-4a3b-811f-8976bc8a41df`) and static source verification across `r44` and `r43`. No dynamic-IRQ exhaustion or hypervisor NULL-dereference crash PoC was generated or executed.

### Versions
- `probe`: `xen_version : 4.22.0` (`r44`), `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`, Debian 13.8 dom0 `6.12.122+deb13-amd64`, `rpm -q xen-hypervisor`: N/A.
- Source trees checked: `/srv/lanes/xenwave/trees/r44` (`irq.c:1335-1357`, `1419-1425`, `2289-2514`) and `/srv/lanes/xenwave/trees/r43` (`irq.c:2269-2494`, zero diff in the Multi-MSI rollback block).

### KSM state
- `aws` host `/sys/kernel/mm/ksm/run`: `0` (`mem-merge=off`); `probe` dom0 `/sys/kernel/mm/ksm/run`: `0`.

### Commands
Passive VT-d interrupt-remapping and Multi-MSI capability check executed on `probe`:
```bash
xl dmesg | grep -iE "Intel VT-d Interrupt Remapping|Interrupt remapping enabled"
lspci -vvv -s 00:07.0
cd /opt/xtf && ./xtf-runner --results-mode=logfile test-pv64-example test-hvm64-example
```
Generating an operationalizable hypercall sequence to exhaust dynamic host IRQs and crash Xen via `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MULTI_MSI)` + `PHYSDEVOP_unmap_pirq` was declined under the active model safety policy against PoC crash generation.

### Decisive lines verbatim
From `probe` passive inspection:
```text
(XEN) [    0.262661] Intel VT-d Interrupt Remapping enabled.
(XEN) [    0.266377] Interrupt remapping enabled
00:07.0 USB controller: NEC Corporation uPD720200 USB 3.0 Host Controller (rev 03) (prog-if 30 [XHCI])
	Capabilities: [70] MSI: Enable+ Count=1/16 Maskable- 64bit+
```
Source invariant confirmed identical in `r44` and `r43`:
- In `map_domain_pirq()` (`irq.c:2308`), each completed Multi-MSI iteration `0 .. nr-1` calls `set_domain_irq_pirq(d, irq, info)`, setting `info_k->arch.irq = irq_k` (`> 0`) and inserting `d->arch.irq_pirq[irq_k] = pirq + k`.
- When iteration `nr >= 1` fails (`create_irq()`, `prepare_domain_irq_pirq()`, or `setup_msi_irq()`), the rollback at `irq.c:2359-2373` and `2388-2397` calls `cleanup_domain_irq_pirq(d, irq, info)` without first calling `clear_domain_irq_pirq(d, irq, info)`.
- Because `info_k->arch.irq` is still `irq_k != 0`, `pirq_cleanup_check()` (`irq.c:1421`) returns early, leaving `info_k` in `d->pirq_tree` with stale `info_k->arch.irq == irq_k > 0` while `cleanup_domain_irq_pirq()` (`irq.c:1356`) deletes `irq_k` from `d->arch.irq_pirq` and `msi_free_irq()` / `allocate_and_map_msi_pirq()` call `destroy_irq(irq_k)`.
- As `XV-015/VERIFY.md` noted (correcting `XF44-0145`), subsequent `unmap_domain_pirq()` passes line 2475 `BUG_ON(irq != domain_pirq_to_irq(d, pirq + i))` (because `domain_pirq_to_irq` reads `info_k->arch.irq == irq_k`) and then faults at line 2476 (`BUG_ON(desc->msi_desc != msi_desc + i)` if `desc->msi_desc` changed) or line 2479 (`clear_domain_irq_pirq` -> `radix_tree_lookup_slot(&d->arch.irq_pirq, irq_k) == NULL` -> `radix_tree_replace_slot(NULL, ...)`).

### Normal-use check
- `test-hvm64-example` (`SUCCESS`) and `test-pv64-example` (`SUCCESS`) passed on `probe`.

### Evidence tier
- Passive VT-d / Multi-MSI configuration check + source-only invariant verification (live IRQ-exhaustion / hypervisor crash PoC blocked by model safety policy).
