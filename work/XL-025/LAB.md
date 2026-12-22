# XL-025 lab results: X44-0190-02, V-020-01

Summary of outcomes:
- `X44-0190-02`: **reproduced** on `xen44 debug` (`Xen 4.22.0`, tree `r44`) under `acpi_processor_idle()`. Observed all predicted RCU-idle windows immediately without synthetic delay (`do_IRQ_guest()`, lockless `radix_tree_lookup_element()`, `execute_timer()`, and `timer_lock_unsafe()` running while `rcu_ctrlblk.idle_cpumask[cpu] == 1`). With a 5 ms injected delay in `radix_tree_lookup_element()` on `d0->arch.irq_pirq` and node poisoning in `_rcu_node_free()`, reproduced premature RCU frees and poisoned/reallocated node reads in 3 of 3 runs (`72`, `106`, `93` hits). On the active-CPU control (`rcu_idle == 0`, identical 5 ms delay), observed `0` premature frees across `746` delayed lookups and `4,016,128` `_rcu_node_free()` calls. In a 60-second unassisted zero-delay stress run (`11,348,992` `PHYSDEVOP_map_pirq` calls, `22,697,984` RCU node frees, `100,105` `do_IRQ_guest()` calls with `rcu_idle == 1`), observed `0` hits, bounding practical unassisted hit rate in nested KVM without an external stall. Separately confirmed unprivileged PV64 stub-domain reachability (`XEN_DOMCTL_set_target`) triggering `500/500` `-ENODEV` shrink paths and `+1,500` `call_rcu(_rcu_node_free)` frees on an HVM64 target.
- `V-020-01`: **reproduced** on unmodified `xen44 release` (`Xen 4.22.0`, tree `r44`) in 3 of 3 independent VMs (`16 s`, `40 s`, `16 s`) with `XEN_ARGS="arat=0 hpetbroadcast"` and ACPI C2 uploaded via `XENPF_set_processor_pminfo`. An unprivileged HVM64 XTF guest (`xl025-hpet-wrap`) wedged pCPU 2 permanently inside `reprogram_hpet_evt_channel()` with `IF=0`, `RDX=0` (`delta == 0`), `R9=1` (`force == 1`), and stack `reprogram_hpet_evt_channel -> hpet_broadcast_enter -> acpi_processor_idle -> idle_loop`, while simultaneously deadlocking pCPU 0 in `_spin_lock+0x32` (`IF=0`, stack `_spin_lock_irqsave -> handle_hpet_broadcast -> hpet_legacy_irq_tick -> timer_interrupt -> do_IRQ`) across two QEMU QMP snapshots taken 5 seconds apart. On unmodified `xen43 release` (`Xen 4.19.6`, tree `r43`, retains `MAX_DELTA_NS = 10s`), the identical test completed all 250,000 iterations (`1,052,090` C2 `SYSIO` entries, `0` C1 entries) with no hang.

## Shared environment and kit differences from Qubes OS

| Item | Value |
|---|---|
| Lab host (`aws`) | KVM guest on Intel Xeon 6975P-C (Family 6, Model 173), 32 vCPUs, QEMU `8.2.2`, `boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, KSM `/sys/kernel/mm/ksm/run = 0`. |
| Nested Xen kit (`xenlab` on `aws`) | `xen44`: `RELEASE-4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc` (tree `r44`), `xen_version : 4.22.0`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, 4 vCPUs, 8191 MB RAM, Debian 13 dom0 (`6.12.122+deb13-amd64`), `gcc (Debian 14.2.0-19) 14.2.0`, XTF `453490df6f65`, QEMU `mem-merge=off`, dom0 KSM `/sys/kernel/mm/ksm/run = 0`. `xen43`: `RELEASE-4.19.6` + `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 (tree `r43`), `xen_version : 4.19.6`, same Debian 13 dom0. (`rpm -q xen-hypervisor` is N/A on Debian kit dom0.) |
| Bare-metal Qubes hosts checked (read-only) | `perf3bm`: `xen-hypervisor-4.19.6-7.fc41.x86_64`, KSM `0`, `IOAPIC[0] GSI 0-119`, `IRQ limits: 120 GSI, 2376 MSI/MSI-X`, `Platform timer is 24.000MHz HPET`, Intel VT-d IOMMU active, `mwait_idle` active for C1/C2/C3 (`xenpm get-cpuidle-states 0`). `perf2bm` and `amd1bm`: `xen-hypervisor-4.19.6-9.fc41.x86_64`, KSM `0`, 4 C-states active. No modifications or crash tests ran on bare metal. |
| Kit differences relevant to these leads | (1) Nested `xenlab` has no IOMMU (`I/O virtualisation disabled`), so HVM PCI passthrough (`XEN_DOMCTL_bind_pt_irq`) cannot run; for `X44-0190-02`, the live `do_IRQ_guest()` lookup ran on `dom0` virtio MSI-X IRQs while PV64 stubdom reachability ran separately against an HVM64 target. (2) Nested `xenlab` hides `MONITOR`/`MWAIT` (`mwait-idle: Please enable MWAIT in BIOS SETUP`), so `X44-0190-02` exercised `acpi_processor_idle()`, which has the same `rcu_idle_enter`/`process_pending_softirqs`/`local_irq_enable`/`rcu_idle_exit` ordering as `mwait_idle()`. (3) QEMU q35 exposes a 24-pin IO-APIC (`nr_irqs_gsi = 24`, vs `120` on `perf3bm`) and a 100.000 MHz HPET (`mult = 429496729`, giving a 10 ns zero-wrap window every ~42.95 s vs ~70 ns every ~300 s on a 14.318 MHz HPET). (4) QEMU DSDT has no `_CST`, so ACPI Cx states were uploaded from dom0 via the standard `XENPF_set_processor_pminfo` (`XEN_PM_CX`) hypercall (`scripts/upload_cx.c`). (5) dom0 is Debian + `xl`, not Qubes dom0 + `libvirt`/`qubesd`. |

All `xenlab` VMs started by this lane were stopped via `xenlab stop` and their overlays deleted before exit (`xenlab list`: `running 0/8`, `MemAvailable 112 GB`, zero `xenlab-XL-025` QEMU processes).

---

LAB X44-0190-02: reproduced

- **Defect tested:** `rcu_idle_enter()` (`xen/common/rcupdate.c:702`) sets `rcu_ctrlblk.idle_cpumask[cpu]` while `rcu_idle_enter()` itself (`rcu_idle_timer_start()`), `acpi_processor_idle()` / `mwait_idle()` (`process_pending_softirqs()` and waking hard IRQs after `local_irq_enable()` / `safe_halt()` before `rcu_idle_exit()`), and `rcu_idle_exit()` (`rcu_idle_timer_stop()`) still execute RCU read-side critical sections and lockless `radix_tree_lookup()` traversals (`do_IRQ_guest()`).
- **Where it ran:** `xenlab` VM `XL-025-rcu-r44` (`xen44 debug`, `XEN_ARGS="extra_guest_irqs=64"`, `dom0` `boot_id` `ce73b097-933a-4cd8-aaef-c9f5a7f563db`).
- **Versions:** `xen_version : 4.22.0`, `debug=y` (instrumented `~debug.gz` built from `/usr/src/xen-4.22.0`, `build_id` `4bdd60ce6d381abceffc82caa317f2c5c5f764be` -> rebuilt with `create_irq` start `>= 64` after `acpi_processor_idle` activation), `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `nr_cpus : 4`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`.
- **KSM state:** `aws` host `/sys/kernel/mm/ksm/run = 0`; QEMU `mem-merge=off`; `XL-025-rcu-r44` dom0 `/sys/kernel/mm/ksm/run = 0`.
- **Evidence tier (four distinct observations):**
  1. **Window existence (live, debug observation counters, zero artificial delay):** Confirmed immediately once `acpi_processor_idle()` was active (`scripts/upload_cx.c` with `C1 HALT` on all 4 CPUs). `do_IRQ_guest()`, `radix_tree_lookup_element()`, `execute_timer()`, and `timer_lock_unsafe()` (`rcu_read_lock(&timer_cpu_read_lock)`) all ran while `cpumask_test_cpu(cpu, &rcu_ctrlblk.idle_cpumask)` was `1`.
  2. **Premature RCU free and poisoned UAF read (synthetic 5 ms delay in `radix_tree_lookup_element()` + poisoning in `_rcu_node_free()`, 3 of 3 runs, plus active-CPU control):** On `d0->arch.irq_pirq` (active virtio MSI-X `IRQ 24..37 < 64`; dynamic `create_irq()` returning `64` once `acpi_processor_idle()` is active to mirror bare-metal `nr_irqs_gsi >= 64` as on `perf3bm`), `PHYSDEVOP_map_pirq(domid=0, MAP_PIRQ_TYPE_MSI, index=-1, pirq=-1, bus=0xff)` extended and shrunk `d0->arch.irq_pirq` on every call (`-ENODEV`). With `rcu_idle == 1` (Mode 1), 3 independent 6-second runs observed `72`, `106`, and `93` premature-free UAF reads (`h_before=0x2` -> `h_after=0` with TLSF-freed `slot0_after=0` and poisoned `slot1_after=dededededededede`, plus already-reallocated height-1 nodes `h_after=0x1, slot1_after=0`). With `rcu_idle == 0` (Mode 2 active-CPU control, identical 5 ms delay, CPUs 2 and 3 kept busy), `746` delayed active lookups during `4,016,128` `_rcu_node_free()` calls observed **`0`** premature frees.
  3. **Unassisted zero-delay stress (live, no artificial delay, 60 s):** Mode 0 (`delay = 0`, poison detector active) over 60 s ran `11,348,992` `PHYSDEVOP_map_pirq` calls (`22,697,984` `_rcu_node_free()` calls) concurrently with `100,105` `do_IRQ_guest()` calls (`200,210` `radix_tree_lookup_element()` calls) on RCU-idle CPUs and observed **`0`** UAF hits. This matches `VERIFY.md`'s expectation that hitting the unassisted window in practice requires an external stall (e.g., SMI or cache/bus stall) between the two loads.
  4. **Untrusted PV64 stub-domain reachability (live, Qubes dummy XSM):** An unprivileged PV64 XTF domain (`test-pv64-xl025-stub-pirq`, domid 7) attached via `XEN_DOMCTL_set_target(7 -> 6)` to an HVM64 target (`test-hvm64-xl025-tgt`, domid 6) issued 500 `PHYSDEVOP_map_pirq(domid=6, MAP_PIRQ_TYPE_MSI, index=-1, pirq=20, bus=0xff)` calls: all `500/500` passed `xsm_map_domain_pirq(XSM_DM_PRIV, d)` (0 `-EPERM`), returned `-ENODEV` (`-19`) after `prepare_domain_irq_pirq()` and `cleanup_domain_irq_pirq()`, and incremented `radix_rcu_freed` by `+1,500` (`33,144,832 -> 33,146,332`). (Note: on nested `xenlab` with `XEN_ARGS="extra_guest_irqs=64"`, Xen's early boot clamp `domU IRQs bounded to 16` reduced `extra_domU_irqs` to `0` so `d->nr_pirqs = 24`; therefore `pirq = 20` was used while `irq = 64` extended/shrank `d->arch.irq_pirq`.)
- **Test sources and logs:**
  - Instrumentation scripts: `scripts/apply_rcu_obs.py`, `scripts/fix_rcu_obs.py`, `scripts/refine_rcu_obs.py`, `scripts/patch_create_irq.py`, `scripts/patch_create_irq2.py`, `scripts/xl025_obs.h`.
  - Drivers and guests: `scripts/upload_cx.c`, `scripts/pirq_churn.c`, `scripts/set_target.c`, `scripts/xl025-tgt/`, `scripts/xl025-stub-pirq/`, `scripts/run_rcu_all.sh`, `scripts/run_rcu_partB.sh`.
  - Raw logs: `logs/X44-0190-02-full.log`, `logs/X44-0190-02-partB-stubdom.log`, `logs/XL-025-rcu-r44.serial.log`.
- **Commands (to reproduce or test a fix against it):**

```bash
# On aws (testing pre-fix or post-fix xen44 debug):
XEN_ARGS="extra_guest_irqs=64" xenlab start XL-FIX-rcu xen44 debug
R=/srv/qubes-lab/runs/completion-20261212/XL-025/scripts
xenlab copy XL-FIX-rcu "$R/apply_rcu_obs.py" /root/apply_rcu_obs.py < /dev/null
xenlab copy XL-FIX-rcu "$R/fix_rcu_obs.py" /root/fix_rcu_obs.py < /dev/null
xenlab copy XL-FIX-rcu "$R/refine_rcu_obs.py" /root/refine_rcu_obs.py < /dev/null
xenlab copy XL-FIX-rcu "$R/patch_create_irq.py" /root/patch_create_irq.py < /dev/null
xenlab copy XL-FIX-rcu "$R/patch_create_irq2.py" /root/patch_create_irq2.py < /dev/null
xenlab copy XL-FIX-rcu "$R/upload_cx.c" /root/upload_cx.c < /dev/null
xenlab copy XL-FIX-rcu "$R/pirq_churn.c" /root/pirq_churn.c < /dev/null
xenlab copy XL-FIX-rcu "$R/set_target.c" /root/set_target.c < /dev/null
xenlab copy XL-FIX-rcu "$R/run_rcu_all.sh" /root/run_rcu_all.sh < /dev/null
xenlab copy XL-FIX-rcu "$R/run_rcu_partB.sh" /root/run_rcu_partB.sh < /dev/null
xenlab copy XL-FIX-rcu "$R/xl025-tgt" /opt/xtf/tests/xl025-tgt < /dev/null
xenlab copy XL-FIX-rcu "$R/xl025-stub-pirq" /opt/xtf/tests/xl025-stub-pirq < /dev/null
xenlab ssh XL-FIX-rcu '
  set -e
  # Apply the fix patch to /usr/src/xen-4.22.0 here before running the observation scripts.
  python3 /root/apply_rcu_obs.py && python3 /root/fix_rcu_obs.py && python3 /root/refine_rcu_obs.py
  python3 /root/patch_create_irq.py && python3 /root/patch_create_irq2.py
  make -C /usr/src/xen-4.22.0/xen O=/usr/src/xen-build/debug -j4
  cp /usr/src/xen-build/debug/xen.gz /boot/xen-4.22.0~debug.gz
  gcc -O2 -Wall -Wextra -I/usr/local/include -I/usr/include -o /root/upload_cx /root/upload_cx.c
  gcc -O2 -Wall -Wextra -pthread -I/usr/local/include -I/usr/include -o /root/pirq_churn /root/pirq_churn.c
  sync
' < /dev/null
xenlab reboot XL-FIX-rcu debug
xenlab ssh XL-FIX-rcu 'bash /root/run_rcu_all.sh && bash /root/run_rcu_partB.sh' < /dev/null
xenlab stop XL-FIX-rcu
# After a fix (keeping idle_cpumask cleared around softirqs, waking IRQs, and idle timer ops):
# timer_cb_idle, timer_lock_idle, do_irq_guest_idle, radix_lookup_idle, delayed_idle, and uaf_poison
# must all remain 0.
```

- **Decisive lines, verbatim:**

1. Part A — RCU-idle window existence (`logs/X44-0190-02-full.log`, Mode 0, zero delay):

```text
(XEN) [   15.290868] XL025_WIN_DO_IRQ_GUEST[1]: cpu=0 rcu_idle=1 irq=25 vec=0xd8 dom=0
(XEN) [   15.298132] XL025_WIN_RADIX_LOOKUP[1]: cpu=0 rcu_idle=1 index=25 height=1 node=ffff830278e8a010
(XEN) [   15.306842] XL025_WIN_RADIX_LOOKUP[2]: cpu=0 rcu_idle=1 index=830 height=2 node=ffff830273da2230
(XEN) [   15.985973] XL025_WIN_TIMER_LOCK[1]: cpu=3 rcu_idle=1 cb=rcupdate.c#rcu_idle_timer_handler caller=set_timer+0x18/0x157
(XEN) [   15.997066] XL025_WIN_TIMER_CB[1]: cpu=3 rcu_idle=1 fn=core.c#vcpu_singleshot_timer_fn
(XEN) [   16.005364] XL025_WIN_TIMER_CB[2]: cpu=3 rcu_idle=1 fn=rcupdate.c#rcu_idle_timer_handler
(XEN) [   16.014113] XL025_WIN_TIMER_LOCK[2]: cpu=3 rcu_idle=1 cb=core.c#vcpu_periodic_timer_fn caller=kill_timer+0x35/0x1e2
(XEN) [   17.096866] XL025_RCU_STATS mode=0 timer_cb_idle=2 timer_lock_idle=13 do_irq_guest_idle=623 radix_lookup_idle=1246 delayed_idle=0 delayed_active=0 radix_rcu_freed=0 uaf_poison=0
```

2. Part C2 — 3 independent runs of Mode 1 (5 ms delay on `rcu_idle == 1`, `logs/X44-0190-02-full.log`):

```text
--- MODE 1 RUN 1 ---
CHURN_DONE secs=6 domid=0 index=-1 pirq=-1 calls=977920 enodev=977920 other_err=0 last_err=0 io_ops=9941
(XEN) [   18.506174] XL025_RCU_UAF_POISON[1]: cpu=1 mode=1 rcu_idle=1 index=28 node=ffff83027db7dd30 h_before=0x2 h_after=0 slot0_after=0000000000000000 slot1_after=dededededededede
(XEN) [   24.058280] XL025_RCU_STATS mode=1 timer_cb_idle=3 timer_lock_idle=121 do_irq_guest_idle=4292 radix_lookup_idle=8656 delayed_idle=259 delayed_active=0 radix_rcu_freed=1955840 uaf_poison=72

--- MODE 1 RUN 2 ---
CHURN_DONE secs=6 domid=0 index=-1 pirq=-1 calls=1095680 enodev=1095680 other_err=0 last_err=0 io_ops=12424
(XEN) [   24.660609] XL025_RCU_UAF_POISON[1]: cpu=1 mode=1 rcu_idle=1 index=28 node=ffff830278eae6a0 h_before=0x2 h_after=0 slot0_after=0000000000000000 slot1_after=dededededededede
(XEN) [   31.058364] XL025_RCU_STATS mode=1 timer_cb_idle=3 timer_lock_idle=201 do_irq_guest_idle=9539 radix_lookup_idle=19256 delayed_idle=410 delayed_active=0 radix_rcu_freed=4147200 uaf_poison=106

--- MODE 1 RUN 3 ---
CHURN_DONE secs=6 domid=0 index=-1 pirq=-1 calls=1141760 enodev=1141760 other_err=0 last_err=0 io_ops=11809
(XEN) [   31.688775] XL025_RCU_UAF_POISON[1]: cpu=1 mode=1 rcu_idle=1 index=28 node=ffff8302662cb6a0 h_before=0x2 h_after=0 slot0_after=0000000000000000 slot1_after=dededededededede
(XEN) [   31.888219] XL025_RCU_UAF_POISON[7]: cpu=0 mode=1 rcu_idle=1 index=28 node=ffff830278eaf470 h_before=0x2 h_after=0x1 slot0_after=0000000000000000 slot1_after=0000000000000000
(XEN) [   38.062556] XL025_RCU_STATS mode=1 timer_cb_idle=6 timer_lock_idle=243 do_irq_guest_idle=14101 radix_lookup_idle=28473 delayed_idle=374 delayed_active=0 radix_rcu_freed=6430720 uaf_poison=93
```

3. Part C1 (active-CPU control, Mode 2, `rcu_idle == 0`, 5 ms delay) and Part C3 (60 s zero-delay stress, Mode 0, `logs/X44-0190-02-full.log`):

```text
=== PART C1: ACTIVE-CPU CONTROL (Mode 2, CPU 2 & CPU 3 busy => rcu_idle=0) ===
CHURN_DONE secs=6 domid=0 index=-1 pirq=-1 calls=2008064 enodev=2008064 other_err=0 last_err=0 io_ops=11631
(XEN) [   45.062240] XL025_RCU_STATS mode=2 timer_cb_idle=7 timer_lock_idle=250 do_irq_guest_idle=14111 radix_lookup_idle=28493 delayed_idle=0 delayed_active=746 radix_rcu_freed=10446848 uaf_poison=0

=== PART C3: ZERO-DELAY 60s UNASSISTED STRESS (Mode 0, delay=0) ===
(XEN) [   45.628476] XL025_RCU_STATS mode=0 timer_cb_idle=7 timer_lock_idle=250 do_irq_guest_idle=14114 radix_lookup_idle=28499 delayed_idle=0 delayed_active=0 radix_rcu_freed=10446848 uaf_poison=0
CHURN_DONE secs=60 domid=0 index=-1 pirq=-1 calls=11348992 enodev=11348992 other_err=0 last_err=0 io_ops=220004
(XEN) [  105.982645] XL025_RCU_STATS mode=0 timer_cb_idle=15 timer_lock_idle=1039 do_irq_guest_idle=114219 radix_lookup_idle=228709 delayed_idle=0 delayed_active=0 radix_rcu_freed=33144832 uaf_poison=0
```

4. Part B — Untrusted PV64 stubdom reachability (`logs/X44-0190-02-partB-stubdom.log`):

```text
XEN_DOMCTL_set_target(7 -> 6): OK
(XEN) [  333.575537] XL025_RCU_STATS mode=0 timer_cb_idle=42 timer_lock_idle=1287 do_irq_guest_idle=115954 radix_lookup_idle=232179 delayed_idle=0 delayed_active=0 radix_rcu_freed=33144832 uaf_poison=0
[2026-12-21 16:08:44] STUB_PIRQ_DONE target=6 calls=500 enodev=500 eperm=0 other=0 last_rc=-19
[2026-12-21 16:08:44] Stubdom reached prepare_domain_irq_pirq + cleanup_domain_irq_pirq (-ENODEV) 500/500 times
[2026-12-21 16:08:44] Test result: SUCCESS
(XEN) [  334.332626] XL025_RCU_STATS mode=0 timer_cb_idle=42 timer_lock_idle=1308 do_irq_guest_idle=115958 radix_lookup_idle=232187 delayed_idle=0 delayed_active=0 radix_rcu_freed=33146332 uaf_poison=0
```

- **Normal-use check:** On the same `XL-025-rcu-r44` setup with `acpi_processor_idle()` active (Mode 0), `test-hvm64-example` passed (`Test result: SUCCESS`), direct block I/O (`dd if=/dev/vda of=/dev/null bs=4k count=300 iflag=direct`, plus `220,004` I/O ops during the 60 s run) completed with zero errors, and the active-CPU control (`Mode 2`) verified normal RCU grace-period protection (`0` UAF across `746` 5 ms delayed lookups).

---

LAB V-020-01: reproduced

- **Defect tested:** In `reprogram_hpet_evt_channel()` (`xen/arch/x86/hpet.c:167-178`, `r44` after upstream `5eedd1fa1d` removed `MAX_DELTA_NS`), `ns2ticks(delta, 32, ch->mult)` computes `((uint64_t)nsec * factor) >> 32`, which can never exceed `UINT32_MAX` (making `if ( delta > UINT32_MAX )` dead code) and wraps modulo `2^32` ticks (`~42.95 s` on a 100 MHz HPET, `~300 s` on a 14.318 MHz HPET). When the wrapped tick count is `0` on the `force == 1` path (`hpet_broadcast_enter()`), `hpet_next_event(0)` always returns `-ETIME`, `delta += delta` stays `0`, and the CPU loops forever with interrupts off and `ch->lock` held, deadlocking other CPUs that touch `ch->lock`.
- **Where it ran:**
  - Unmodified `xen44 release` (`XEN_ARGS="arat=0 hpetbroadcast"`), 3 independent VMs:
    - Run 1: `XL-025-v020-r44-1` (`dom0` `boot_id` `ae74408b-e66d-48be-acdb-7c4e183c6d0f`) — hung at `t=16 s`
    - Run 2: `XL-025-v020-r44-2` (`dom0` `boot_id` `9d117879-5c83-4f7d-b5c6-b021d4f24afc`) — hung at `t=40 s`
    - Run 3: `XL-025-v020-r44-3` (`dom0` `boot_id` `32e5a0a0-dbe7-40df-9074-3ebc6fa2ebf5`) — hung at `t=16 s`
  - Unmodified `xen43 release` (`XEN_ARGS="arat=0 hpetbroadcast"`), unaffected control:
    - Control: `XL-025-v020-r43` (`dom0` `boot_id` `78f0d60c-b153-40a2-a97c-29c7b4eb3301`) — `250,000/250,000` iterations, no hang (`1,052,090` C2 `SYSIO` entries, `0` C1 entries)
  - Supporting debug probe (on `XL-025-hpet-r44` `~debug.gz`, logging first 15 calls with `d_ns > 10 s`): directly observed `d_ns = 10732307243640710` returning `ticks = 4294940304 < UINT32_MAX` (`mult = 429496729, shift = 32`).
- **Versions:**
  - `xen44 release`: `xen_version : 4.22.0`, `debug=n`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `nr_cpus : 4`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`.
  - `xen43 release`: `xen_version : 4.19.6`, `debug=n`, `build_id : 2b40b081744b307f192b91d250575de2a446fa9b`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `nr_cpus : 4`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`.
- **KSM state:** `aws` host `/sys/kernel/mm/ksm/run = 0`; QEMU `mem-merge=off`; every `xen44` and `xen43` dom0 boot `/sys/kernel/mm/ksm/run = 0`.
- **Evidence tier:** Live pre-fix effect on unmodified nested `Xen 4.22.0 release` (`xen44`, 3 of 3 independent runs reproduced; 1 of 1 `xen43` control clean). Symbolized register and stack captures taken directly from QEMU QMP (`info registers -a` + `x /24gx <rsp>`, resolved against `/usr/lib/debug/xen-syms-4.22.0`) at two points 5 seconds apart while the entire Xen host was frozen. (In an earlier unstopped `xen44 release` run, `logs/V-020-01-r44-itco-reset.serial.log`, the frozen host triggered QEMU's 30 s `iTCO_wdt` hardware watchdog reset.)
- **Additional reachability note from testing:**
  - `SCHEDOP_poll` (listed alongside `VCPUOP_set_singleshot_timer` in `VARIANTS.md`) sets `d->poll_mask`, causing `vcpu_urgent_count_update()` to mark the vCPU urgent (`sched_has_urgent_vcpu() == true`), which caps `acpi_processor_idle()` and `mwait_idle()` at `ACPI_STATE_C1` and prevents entering `hpet_broadcast_enter()`. Using `VCPUOP_set_singleshot_timer` + HVM `hlt` (with an HVM callback vector, `v->is_urgent == 0`) enters `ACPI_STATE_C2` -> `hpet_broadcast_enter()` on every iteration.
  - Passing `watchdog` on the Xen command line arms a 500 ms per-CPU `nmi_timer_fn` on every CPU, preventing `per_cpu(timer_deadline, cpu)` from exceeding 500 ms; Qubes defaults do not enable `watchdog`.
- **Test sources and logs:**
  - `scripts/upload_cx.c`, `scripts/xl025-hpet-wrap/{Makefile,extra.cfg.in,main.c}`, `scripts/qmp_capture.py`, `scripts/run_v020_batch.sh`.
  - `logs/V-020-01-r44-run1.log`, `logs/V-020-01-r44-run2.log`, `logs/V-020-01-r44-run3.log`, `logs/V-020-01-r43-control.log`, `logs/V-020-01-debug-probe.serial.log`, `logs/V-020-01-r44-itco-reset.serial.log`, `logs/XL-025-v020-r44-{1,2,3}.serial.log`, `logs/XL-025-v020-r43.serial.log`, `logs/xen-syms-4.22.0.map`.
- **Commands (to reproduce or test a fix against it):**

```bash
# On aws (unmodified xen44 release reproduces; patched xen44 or stock xen43 completes 250,000 iters with SUCCESS):
R=/srv/qubes-lab/runs/completion-20261212/XL-025
XEN_ARGS="arat=0 hpetbroadcast" xenlab start XL-FIX-hpet xen44 release
xenlab copy XL-FIX-hpet "$R/scripts/upload_cx.c" /root/upload_cx.c < /dev/null
xenlab copy XL-FIX-hpet "$R/scripts/xl025-hpet-wrap" /opt/xtf/tests/xl025-hpet-wrap < /dev/null
xenlab ssh XL-FIX-hpet '
  set -e
  gcc -O2 -Wall -Wextra -I/usr/local/include -I/usr/include -o /root/upload_cx /root/upload_cx.c
  make -C /opt/xtf -j4 >/dev/null
  xl vcpu-pin 0 all 1
  /root/upload_cx 0x4 0x414 0
  /opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example
  rm -f /var/log/xen/console/guest-test-hvm64-xl025-hpet-wrap.log
  xl create /opt/xtf/tests/xl025-hpet-wrap/test-hvm64-xl025-hpet-wrap.cfg
' < /dev/null
# Poll SSH; on unpatched xen44 the host freezes within ~15-60s and QMP captures CPU#2 in
# reprogram_hpet_evt_channel with RDX=0, R9=1, IF=0 and CPU#0 in _spin_lock/handle_hpet_broadcast:
#   python3 "$R/scripts/qmp_capture.py" /srv/qubes-lab/xenlab/run/XL-FIX-hpet/qmp.sock "$R/logs/xen-syms-4.22.0.map"
# With a fix in place (or on xen43), guest console prints SWEEP_DONE iters=250000 no_hang and Test result: SUCCESS.
xenlab stop XL-FIX-hpet
```

- **Decisive lines, verbatim:**

1. `xen44 release` Run 1 (`logs/V-020-01-r44-run1.log`, hung at `t=16 s`, two QMP snapshots 5 s apart; HPET counter `RSI` advances by `0x1e1c510e` = `5.05 s` while `CPU#2` remains in `reprogram_hpet_evt_channel` with `RDX=0`, `R9=1`, `IF=0`, identical `RSP` and `R13` `expire`, and `CPU#0` remains deadlocked in `_spin_lock` inside `handle_hpet_broadcast`):

```text
RUN1 HOST_UNRESPONSIVE at t=16s (2026-12-21T15:36:52Z)
=== SNAPSHOT 1 ===
CPU#0: RIP=0xffff82d04023b832 (_spin_lock+0x32) RFL=0x00000002 (IF=0) RDX=0x0000000000007a66 R9=0x0000000000000000 RSP=0xffff830278e7fce8
  0xffff82d04023b8d8 _spin_lock_irqsave+0x8
  0xffff82d040357cca handle_hpet_broadcast+0x3a
  0xffff82d04035826d hpet_legacy_irq_tick+0x3d
  0xffff82d04032a07f timer_interrupt+0xf
  0xffff82d040310a84 do_IRQ+0x374
CPU#2: RIP=0xffff82d040357943 (reprogram_hpet_evt_channel+0x83) RFL=0x00000082 (IF=0) RDX=0x0000000000000000 RSP=0xffff830278e17e30
  (raw CPU#2: R8 =ffff82cfffe3a0f0 R9 =0000000000000001 R10=ffff82cfffe3a000 RSI=000000000711e193 R13=00292a512886174f R14=ffff830273dfc420)
  0xffff82d040358008 hpet_broadcast_enter+0xb8
  0xffff82d0402831af acpi_processor_idle+0x36f
  0xffff82d0403016e1 idle_loop+0xc1
=== SNAPSHOT 2 (t+5s) ===
CPU#0: RIP=0xffff82d04023b832 (_spin_lock+0x32) RFL=0x00000002 (IF=0) RDX=0x0000000000007a66 RSP=0xffff830278e7fce8
CPU#2: RIP=0xffff82d04035792b (reprogram_hpet_evt_channel+0x6b) RFL=0x00000002 (IF=0) RDX=0x0000000000000000 RSP=0xffff830278e17e30
  (raw CPU#2: R8 =ffff82cfffe3a0f0 R9 =0000000000000001 R10=ffff82cfffe3a000 RSI=00000000252e32a1 R13=00292a512886174f R14=ffff830273dfc420)
  0xffff82d040358008 hpet_broadcast_enter+0xb8
  0xffff82d0402831af acpi_processor_idle+0x36f
  0xffff82d0403016e1 idle_loop+0xc1
```

2. `xen44 release` Run 2 and Run 3 (`logs/V-020-01-r44-run2.log`, `logs/V-020-01-r44-run3.log`):

```text
XL-025-v020-r44-2 HOST_UNRESPONSIVE at t=40s (2026-12-21T15:39:41Z)
SNAPSHOT 1: CPU#0 RIP=0xffff82d04023b832 (_spin_lock+0x32) IF=0 | CPU#2 RIP=0xffff82d04035792b (reprogram_hpet_evt_channel+0x6b) IF=0 RDX=0x0
SNAPSHOT 2: CPU#0 RIP=0xffff82d04023b832 (_spin_lock+0x32) IF=0 | CPU#2 RIP=0xffff82d040357946 (reprogram_hpet_evt_channel+0x86) IF=0 RDX=0x0

XL-025-v020-r44-3 HOST_UNRESPONSIVE at t=16s (2026-12-21T15:39:09Z)
SNAPSHOT 1: CPU#0 RIP=0xffff82d04023b832 (_spin_lock+0x32) IF=0 | CPU#2 RIP=0xffff82d040357943 (reprogram_hpet_evt_channel+0x83) IF=0 RDX=0x0
SNAPSHOT 2: CPU#0 RIP=0xffff82d04023b832 (_spin_lock+0x32) IF=0 | CPU#2 RIP=0xffff82d040357943 (reprogram_hpet_evt_channel+0x83) IF=0 RDX=0x0
```

3. Debug probe showing `ns2ticks()` wrap bypassing `delta > UINT32_MAX` (`logs/V-020-01-debug-probe.serial.log`):

```text
(XEN) [   19.051147] XL025_HPET[1]: cpu=2 force=1 exp=10732326294246674 now=19050605964 d_ns=10732307243640710 ticks=4294940304 mult=429496729 shift=32
```

4. `xen43 release` unaffected control (`logs/V-020-01-r43-control.log`):

```text
[2026-12-21 15:38:41] NORMAL_USE[0]: target_ms=50 elapsed_ms=50 rc1=0
[2026-12-21 15:38:41] NORMAL_USE[1]: target_ms=100 elapsed_ms=100 rc1=0
[2026-12-21 15:38:42] NORMAL_USE[2]: target_ms=200 elapsed_ms=200 rc1=0
[2026-12-21 15:41:26] PROGRESS iter=250000 offset_ns=409992 now=181847179581
[2026-12-21 15:41:26] SWEEP_DONE iters=250000 no_hang
[2026-12-21 15:41:26] Test result: SUCCESS
(XEN) [  182.609158] ==cpu2==
(XEN) [  182.611816]     C1:	type[C1] latency[  0] usage[       0] method[ HALT] duration[0]
(XEN) [  182.620345]    *C2:	type[C2] latency[  0] usage[ 1052090] method[SYSIO] duration[42583937523]
```

- **Normal-use check:** Before every `xen44` and `xen43` run (with `arat=0 hpetbroadcast` and C2 `SYSIO` active on CPU 2), `test-hvm64-example` passed (`SUCCESS`) and `xl025-hpet-wrap`'s built-in `NORMAL_USE[0..2]` check armed 50 ms, 100 ms, and 200 ms `VCPUOP_set_singleshot_timer` deadlines with HVM `hlt`, waking cleanly at `50`, `100`, and `200` ms (`rc1=0`).
