# XL-039 lab verification: V-033-01

## V-033-01

LAB V-033-01: reproduced

On unmodified Qubes OS 4.3 `xen43` (`Xen 4.19.6-9`, both `release` and `debug`, booted with `tdt=0`), the signed 64-bit multiplication overflow in `reprogram_timer()` (`xen/arch/x86/apic.c:1314`) reproduced 3/3 times on `xen43` release (and across the full matrix on both `xen43` release and `xen43` debug, in PV64 and HVM64 guests, via both `VCPUOP_set_singleshot_timer` and `HYPERVISOR_set_timer_op`): when a guest sets a far-future timer whose remaining delta `expire = timeout - NOW()` falls in `[k * W, k * W + UINT32_MAX_duration)` (`W = 2^64 / bus_scale`), `APIC_TMICT` wraps to a short positive count instead of saturating to `UINT32_MAX` (`4294967295`) and fires the LAPIC timer early. On unmodified `xen44` (`r44`, `Xen 4.22.0-1` with upstream commit `4f14d97a62`), the exact same inputs saturate immediately to `4294967295` with zero wrap and zero early fire.

Important scope note on impact (no security/DoS impact demonstrated): the verifier's hypothesized stall effect ("Either the CPU's LAPIC timer fires early and keeps firing, or the CPU loops in TIMER_SOFTIRQ, the stall that the mailed stime2tsc report describes for the TSC-deadline branch") did **not** reproduce. Across every tested expiry, domain type, hypercall path, and build, the co-pinned probe guest on CPU 1 always completed 5/5 ticks in 1021-1089 ms (`Test result: SUCCESS`), with zero CPU stalls, zero assertions, and zero soft lockups. Disassembly of `xen-syms-4.19.6` (`release` and `debug`) and live QMP `info lapic` traces explain why:
1. Unlike `stime2tsc()` (where `local_stime`/`local_tsc` stop advancing when `TIMER_SOFTIRQ` starves `TIME_CALIBRATE_SOFTIRQ`), the non-TDT branch computes `expire = timeout - NOW()`, where `NOW()` reads live hardware `rdtsc()` on every call and strictly decreases with wall-clock time.
2. GCC 14.2.0 compiles `(bus_scale * expire) >> BUS_SCALE_SHIFT` inside `min_t(uint64_t, ..., UINT32_MAX)` as `imul` + `sar $0x12` + unsigned `cmp $0xffffffff` + `cmovbe`/`cmova`.
3. Whenever `(bus_scale * expire) mod 2^64` is `>= 2^63` (negative as `int64_t`, including immediately below every wrap multiple `k * W`), `sar $18` sign-extends to `>= 0xffffc00000000000`, which as `uint64_t` exceeds `UINT32_MAX` and clamps to `0xffffffff` (`4294967295`).
4. Only when `expire` lands in `[k * W, k * W + 2^50 / bus_scale)` (width `4.295 s` every `19.55 h` at 1 GHz QEMU LAPIC; width `42.95 s` every `8.14 d` at 100 MHz bare-metal LAPIC) does `APIC_TMICT` wrap below `UINT32_MAX`. That wrapped timer fires early **once** after `expire - k * W`; when it fires, `NOW()` has passed `timeout - k * W`, so `expire < k * W` wraps negative and immediately saturates to `UINT32_MAX`. Even if `expire` lands in the `apic_tmict == 0` sub-window (`1 ns` wide at 1 GHz, `10 ns` wide at 100 MHz), `reprogram_timer()` returns `0` and re-raises `TIMER_SOFTIRQ` **once** before `NOW()` advances past `k * W` on the retry and clamps to `UINT32_MAX`.

### Where it ran, versions, and KSM state

- **Lab host (`aws` / `xenlab`):** Intel Xeon 6527P (bare-metal KVM host, `kvm_intel` `nested=Y`, Linux `6.8.0-155-generic`, `boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`).
- **KSM state:** `aws` `/sys/kernel/mm/ksm/run = 0`; QEMU launched with `-machine q35,accel=kvm,mem-merge=off`; dom0 `/sys/kernel/mm/ksm/run = 0` in all runs (`xen43` release, `xen43` debug, and `xen44` release control).
- **`xen43` release (unmodified `r43`, `RELEASE-4.19.6` + `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9, built from source, no RPM):**
  - `Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:17:30 UTC 2026`
  - `build_id`: `0197736936f768bd466f80b4a49c0c845a8c27c2`
  - `xen43.qcow2` sha512: `6cc2b0cfaabb7ea9cc74bddde5440e81f9f60d24d671984ce773722687f448a477429def91ddf524d2cd0f7807da4fc6f18e4d322248d2cd8e06e29305c907bd`
  - dom0: Debian 13, `Linux xen43 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64`, `boot_id` `0e4f6780-477f-4b79-8444-fa5701a7e5de`, `nr_cpus: 4`, `xen_scheduler: credit2`
  - `xen_commandline`: `placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 tdt=0 apic_verbosity=verbose`
- **`xen43` debug (unmodified `r43`, `CONFIG_DEBUG=y`, `CONFIG_FRAME_POINTER=y`, `CONFIG_TRACEBUFFER=y`):**
  - `Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=y Mon Dec 21 18:17:48 UTC 2026`
  - `build_id`: `5ad638fc94337b900b63772a1e8d43bb559474b1`
  - dom0 `boot_id`: `99efcdc3-8905-4094-bac4-4457b5345cff`
- **`xen44` release control (unmodified `r44`, `RELEASE-4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc` rel 1, includes upstream `4f14d97a62`):**
  - `Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:18:31 UTC 2026`
  - `build_id`: `1732212c769a56f201d9028c8c9b09debda9d5bd`
  - `xen44.qcow2` sha512: `78fc8a0fd36dd1abaf5d5319fa665cb21c7ac60141dcaaa7d0ea496e3f26d6d667fa7968b35e0361836481f7e69e9388bdd389bd11ac7c4a7921d5bab0e159f3`
  - dom0 `boot_id`: `bbe7c5d7-891f-4280-ae52-7a62c62c898b`
- **Read-only bare-metal check (`amd1bm`, no test executed there):** AMD Ryzen 7 9700X running Qubes OS 4.3.2 `xen-hypervisor-4.19.6-9.fc41.x86_64` (`build_id` `893686539984cf2275dd415f89754cb2c87dede0`, `/sys/kernel/mm/ksm/run = 0`). `xl info` reports `hw_caps` word 1 `0x76d8320b` (bit 24 `X86_FEATURE_TSC_DEADLINE` is 0), confirming AMD Qubes OS 4.3 hosts run the non-TDT LAPIC one-shot branch by default without `tdt=0`.
- **How `xenlab` differs from bare-metal Qubes OS 4.3:** nested KVM exposes a 1000 MHz emulated LAPIC (`bus_scale = 0x40000`, wrap period `W = 2^46` ns ≈ 19.55 h, `UINT32_MAX` ≈ 4.295 s; on 100 MHz bare metal `bus_scale = 0x6666`, `W` ≈ 8.14 d, `UINT32_MAX` ≈ 42.95 s); `tdt=0` was passed on Intel to select the non-TDT branch; dom0 is Debian 13 with `xl` and GCC 14.2.0 rather than Qubes Fedora dom0 with `libvirt`/`qubesd` and GCC 14.3.1. None of these change the `reprogram_timer()` wrap math or recovery mechanism.

### Commands

Commands run on `aws` (`scripts/` holds the exact scripts and XTF source `scripts/xl039-tmict/`):

```bash
# 1. Start unmodified xen43 release with non-TDT LAPIC one-shot timer enabled
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
XEN_ARGS="tdt=0 apic_verbosity=verbose" /srv/qubes-lab/xenlab/bin/xenlab start XL-039-r43 xen43 release

# 2. Build custom XTF test xl039-tmict inside the VM
/srv/qubes-lab/xenlab/bin/xenlab copy XL-039-r43 /srv/qubes-lab/runs/completion-20261212/XL-039/scripts/xl039-tmict /opt/xtf/tests/
/srv/qubes-lab/xenlab/bin/xenlab ssh XL-039-r43 'make -C /opt/xtf -j4' < /dev/null

# 3. Run full pre-fix matrix + normal-use checks on xen43 release
/srv/qubes-lab/runs/completion-20261212/XL-039/scripts/run_r43_tests.sh XL-039-r43 \
  > /srv/qubes-lab/runs/completion-20261212/XL-039/logs/r43-release-matrix.log 2>&1

# 4. Run 3x repeat trials (W + 1.5 s), tiny-offset sweep (W + 10us/1us/0), and negative s_time_t check
/srv/qubes-lab/runs/completion-20261212/XL-039/scripts/run_repeats.sh XL-039-r43 \
  > /srv/qubes-lab/runs/completion-20261212/XL-039/logs/r43-release-repeats.log 2>&1

# 5. Reboot same VM into xen43 debug and re-run full matrix + normal-use checks
/srv/qubes-lab/xenlab/bin/xenlab reboot XL-039-r43 debug \
  > /srv/qubes-lab/runs/completion-20261212/XL-039/logs/r43-debug-run.log 2>&1
/srv/qubes-lab/runs/completion-20261212/XL-039/scripts/run_r43_tests.sh XL-039-r43 \
  >> /srv/qubes-lab/runs/completion-20261212/XL-039/logs/r43-debug-run.log 2>&1

# 6. Run unmodified xen44 control (contains upstream 4f14d97a62) and stop it
/srv/qubes-lab/runs/completion-20261212/XL-039/scripts/run_r44_control.sh \
  > /srv/qubes-lab/runs/completion-20261212/XL-039/logs/r44-control.log 2>&1

# 7. Stop and remove XL-039-r43
/srv/qubes-lab/xenlab/bin/xenlab stop XL-039-r43
```

To verify a fix (such as backporting upstream `4f14d97a62` to `r43`), apply the patch and rebuild `/boot/xen-4.19.6.gz` in a `xen43` VM booted with `XEN_ARGS="tdt=0 apic_verbosity=verbose"`, copy `scripts/xl039-tmict` into `/opt/xtf/tests/`, run `make -C /opt/xtf -j4`, and run `scripts/run_repeats.sh <VM>` (or `scripts/run_r43_tests.sh <VM>`). Before the fix, `wrap_W_plus_2p5s`, `wrap_2p60_plus_2p5s`, `repeat1..3_W_plus_1p5s`, and `wrap_W_plus_2p5s_set_timer_op` show QMP `initial_count` wrapping to `~1.5e9` / `~2.5e9` before jumping to `4294967295` after the early fire; after the fix (as observed on `xen44`), `initial_count` is `4294967295` from the very first sample.

### Decisive lines verbatim

#### 1. Boot calibration (`xen43` release, `logs/r43-serial.log`) and disassembly (`logs/r43-objdump-reprogram_timer.txt`)

```text
(XEN) [00000001e1b4bd36] Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:17:30 UTC 2026
(XEN) [    0.351057] Using local APIC timer interrupts.
(XEN) [    0.351819] calibrating APIC timer ...
(XEN) [    0.402543] ..... host bus clock speed is 1000.0000 MHz.
(XEN) [    0.403443] ..... bus_scale = 0x40000
```

Release `reprogram_timer()` (`/usr/lib/debug/xen-syms-4.19.6`, unchecked `imul` + `sar $0x12`):

```text
ffff82d0402fabfb:	8b 15 7f 00 15 00    	mov    0x15007f(%rip),%edx        # ffff82d04044ac80 <bus_scale>
ffff82d0402fac01:	48 0f af d0          	imul   %rax,%rdx
ffff82d0402fac05:	b8 ff ff ff ff       	mov    $0xffffffff,%eax
ffff82d0402fac0a:	48 c1 fa 12          	sar    $0x12,%rdx
ffff82d0402fac0e:	48 39 c2             	cmp    %rax,%rdx
ffff82d0402fac11:	48 0f 46 c2          	cmovbe %rdx,%rax
ffff82d0402fac15:	48 85 d2             	test   %rdx,%rdx
ffff82d0402fac18:	40 0f 95 c5          	setne  %bpl
```

Contrast with `xen44` (`r44`, `/usr/lib/debug/xen-syms-4.22.0`, `logs/r44-control.log`, upstream `4f14d97a62`):

```text
ffff82d0402fef45:	8b 05 dd 7f 16 00    	mov    0x167fdd(%rip),%eax        # ffff82d040466f28 <bus_scale>
ffff82d0402fef4b:	48 f7 e7             	mul    %rdi
ffff82d0402fef4e:	70 2f                	jo     ffff82d0402fef7f <reprogram_timer+0xef>
ffff82d0402fef50:	48 c1 e8 12          	shr    $0x12,%rax
...
ffff82d0402fef7f:	83 cd ff             	or     $0xffffffff,%ebp
```

#### 2. Unmodified `xen43` release: 3/3 repeat reproductions of `APIC_TMICT` wrap and early fire (`logs/r43-release-repeats.log`)

Repeat 1 (`delta = 2^46 + 1.5 s = 0x400059682f00`, ~19.55 h ahead):

```text
[2026-12-21 18:30:00] xl039: mode=sshot now=628710980988 (0x9262183d7c) tsc_shift=-1 tsc_mul=0xaaab296d delta=0x400059682f00
[2026-12-21 18:30:00] xl039: stop_per=0 set_singleshot_timer(0x4092bb815e64) rc=0
[2026-12-21 18:30:00] xl039: blocking
[18:30:01.144] LVTTHMR	 0x00010000 active-hi edge  masked                      Fixed  (vec 0) LVTT	 0x000000fa active-hi edge                 one-shot     Fixed  (vec 250) Timer	 DCR=0xb (divide by 1) initial_count = 1499935002 current_count = 1499766000
[18:30:02.291] LVTTHMR	 0x00010000 active-hi edge  masked                      Fixed  (vec 0) LVTT	 0x000000fa active-hi edge                 one-shot     Fixed  (vec 250) Timer	 DCR=0xb (divide by 1) initial_count = 1499935002 current_count = 1499771577
[18:30:02.577] LVTTHMR	 0x00010000 active-hi edge  masked                      Fixed  (vec 0) LVTT	 0x000000fa active-hi edge                 one-shot     Fixed  (vec 250) Timer	 DCR=0xb (divide by 1) initial_count = 4294967295 current_count = 4294808493
```

Repeat 2 (`delta = 2^46 + 1.5 s = 0x400059682f00`):

```text
[2026-12-21 18:30:05] xl039: stop_per=0 set_singleshot_timer(0x4093c8f35275) rc=0
[18:30:05.666] ... LVTT 0x000000fa active-hi edge one-shot Fixed (vec 250) Timer DCR=0xb (divide by 1) initial_count = 1499955481 current_count = 1499800110
[18:30:06.820] ... Timer DCR=0xb (divide by 1) initial_count = 1499955481 current_count = 1499795368
[18:30:07.108] ... Timer DCR=0xb (divide by 1) initial_count = 4294967295 current_count = 4294768693
(XEN) [  636.293177] CPU01:
(XEN) [  636.293615]   ex= 70367192375us timer=ffff830273d9d070 cb=core.c#vcpu_singleshot_timer_fn(ffff830273d9d000)
probe_exited=1 wall_ms=1072
[2026-12-21 18:30:09] Test result: SUCCESS
```

Repeat 3 (`delta = 2^46 + 1.5 s = 0x400059682f00`):

```text
[2026-12-21 18:30:10] xl039: stop_per=0 set_singleshot_timer(0x4094dae3a2ba) rc=0
[18:30:10.262] ... Timer DCR=0xb (divide by 1) initial_count = 1499955565 current_count = 1499799126
[18:30:11.411] ... Timer DCR=0xb (divide by 1) initial_count = 1499955565 current_count = 1499757810
[18:30:11.697] ... Timer DCR=0xb (divide by 1) initial_count = 4294967295 current_count = 4294830865
(XEN) [  640.852378] CPU01:
(XEN) [  640.852821]   ex= 70367227526us timer=ffff830273dc3070 cb=core.c#vcpu_singleshot_timer_fn(ffff830273dc3000)
probe_exited=1 wall_ms=1080
[2026-12-21 18:30:14] Test result: SUCCESS
```

#### 3. Unmodified `xen43` release: `2^60 + 2.5 s`, `do_set_timer_op` (`W + 2.5 s`), and HVM64 (`logs/r43-release-matrix.log`)

```text
CASE: wrap_2p60_plus_2p5s (env=pv64 mode=sshot hex=0x100000009502f900 abs=0)
[2026-12-21 18:25:19] xl039: stop_per=0 set_singleshot_timer(0x10000051672cd860) rc=0
[18:25:19.607] ... Timer DCR=0xb (divide by 1) initial_count = 2499943935 current_count = 2499756661
[18:25:20.885] ... Timer DCR=0xb (divide by 1) initial_count = 2499943935 current_count = 2499793211
[18:25:21.925] ... Timer DCR=0xb (divide by 1) initial_count = 4294967295 current_count = 4294798183
(XEN) [  351.647471] CPU01:
(XEN) [  351.647920]   ex=1152921502592470us timer=ffff8302653e4070 cb=core.c#vcpu_singleshot_timer_fn(ffff8302653e4000)
probe_exited=1 wall_ms=1057
[2026-12-21 18:25:25] Test result: SUCCESS

CASE: wrap_W_plus_2p5s_set_timer_op (env=pv64 mode=set_timer_op hex=0x40009502f900 abs=0)
[2026-12-21 18:25:56] xl039: stop_per=0 set_timer_op(0x405a18cb61fb) rc=0
[18:25:56.944] ... Timer DCR=0xb (divide by 1) initial_count = 2499958370 current_count = 2499786240
[18:25:59.256] ... Timer DCR=0xb (divide by 1) initial_count = 4294967295 current_count = 4294796208
probe_exited=1 wall_ms=1036
[2026-12-21 18:26:02] Test result: SUCCESS

CASE: wrap_2p60_plus_2p5s_hvm64 (env=hvm64 mode=sshot hex=0x100000009502f900 abs=0)
[2026-12-21 18:26:02] xl039: stop_per=0 set_singleshot_timer(0x1000005b8d8036e8) rc=0
[18:26:03.198] ... Timer DCR=0xb (divide by 1) initial_count = 260458287 current_count = 260299764
[18:26:03.735] ... Timer DCR=0xb (divide by 1) initial_count = 2239216693 current_count = 2239029979
[18:26:05.519] ... Timer DCR=0xb (divide by 1) initial_count = 4294967295 current_count = 4294856574
probe_exited=1 wall_ms=1063
[2026-12-21 18:26:08] Test result: SUCCESS
```

#### 4. Unmodified `xen43` debug (`CONFIG_DEBUG=y`, `logs/r43-debug-run.log`)

```text
(XEN) [00000001ea206c05] Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=y Mon Dec 21 18:17:48 UTC 2026
(XEN) [    0.401430] ..... host bus clock speed is 1000.0003 MHz.
(XEN) [    0.402377] ..... bus_scale = 0x40000
CASE: wrap_W_plus_2p5s (env=pv64 mode=sshot hex=0x40009502f900 abs=0)
[18:30:50.411] ... Timer DCR=0xb (divide by 1) initial_count = 2499921475 current_count = 2499751101
[18:30:52.730] ... Timer DCR=0xb (divide by 1) initial_count = 4294967295 current_count = 4294793670
probe_exited=1 wall_ms=1070
[2026-12-21 18:30:56] Test result: SUCCESS
```

Zero assertions, panics, or BUGs in `r43-serial.log`.

#### 5. Control comparison on unmodified `xen44` (`r44`, includes upstream `4f14d97a62`, `logs/r44-control.log`)

```text
(XEN) [00000001dae12f3e] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:18:31 UTC 2026
(XEN) [    0.394082] ..... host bus clock speed is 999.9999 MHz.
(XEN) [    0.394958] ..... bus_scale = 0x40000

XEN44 CONTROL CASE: r44_wrap_W_plus_2p5s (env=pv64 mode=sshot hex=0x40009502f900)
[2026-12-21 18:30:39] xl039: stop_per=0 set_singleshot_timer(0x4003df6915fd) rc=0
[18:30:39.526] ... Timer DCR=0xb (divide by 1) initial_count = 4294967295 current_count = 4294755290
(XEN) [   17.798139] CPU01:
(XEN) [   17.798586]   ex= 70367587037us timer=ffff830203599070 cb=core.c#vcpu_singleshot_timer_fn(ffff830203599000)

XEN44 CONTROL CASE: r44_wrap_W_plus_2p5s_set_timer_op (env=pv64 mode=set_timer_op hex=0x40009502f900)
[2026-12-21 18:30:47] xl039: stop_per=0 set_timer_op(0x4005c3915616) rc=0
[18:30:47.643] ... Timer DCR=0xb (divide by 1) initial_count = 4294967295 current_count = 4294768745
```

### Additional variations tested (all completed with probe `SUCCESS` and no CPU stall)

- `control_W_minus_1s` (`delta = 2^46 - 1 s = 0x3fffc4653600`): immediately clamps to `initial_count = 4294967295` (`sar $18` negative -> `min_t(uint64_t, ..., UINT32_MAX)`).
- `wrap_2p50_plus_2p5s` (`delta = 2^50 + 2.5 s`, ~13 days): wraps to `initial_count = 2499936750` (release) / `2499951500` (debug), fires early once, then saturates to `4294967295`.
- `wrap_5days` (`delta = 432000 s`), `wrap_2p60_plus_0`, `wrap_2p60_plus_100ms`, `wrap_W_plus_100us`, `tiny_W_plus_10us`, `tiny_W_plus_1us`, `tiny_W_plus_0`, `stime_max_minus_1` (`0x7ffffffffffffffe` absolute): all fire early (if within `[k*W, k*W + 4.295 s)`) or clamp directly to `4294967295`; none stalls CPU 1.
- `neg_stime_bit63` (`timeout_abs_ns = 0x8000000000000000` absolute): expires immediately in `timer_softirq_action()` (`t->expires < now` signed) leaving CPU 1 timer queue empty (`initial_count = 0`); probe `SUCCESS`.
- `wrap_W_plus_2p5s_periodic` (`VCPUOP_set_periodic_timer` with `period_ns = 0x40009502f900`, guest then blocks): Xen stops `v->periodic_timer` on deschedule, leaving CPU 1 timer queue empty; probe `SUCCESS`.
- `SCHEDOP_poll` (`mode=poll`, observed in initial pass `logs/r43-serial.log`): `do_poll()` does not migrate `v->poll_timer` from CPU 0, so it stayed on CPU 0 behind CPU 0's `time_calibration` timer; no stall.

### Normal-use check

On the exact same `XL-039-r43` VM (`tdt=0`, dom0 pinned to `0,2-3`, test guests pinned to CPU 1), both `xen43` release (`logs/r43-release-matrix.log`) and `xen43` debug (`logs/r43-debug-run.log`) passed:
- `test-pv64-selftest`: `Test result: SUCCESS`
- `test-hvm64-selftest`: `Test result: SUCCESS`
- `xl039-tmict` `mode=normal` (50 ms `VCPUOP_set_singleshot_timer` bound to `VIRQ_TIMER` via `EVTCHNOP_bind_virq` and awaited with `SCHEDOP_poll`):
  - PV64 (`xen43` release): `xl039-normal: stop_per=0 port=3 delta_ns=50000000 elapsed_ns=50032107` -> `Test result: SUCCESS`
  - HVM64 (`xen43` release): `xl039-normal: stop_per=0 port=5 delta_ns=50000000 elapsed_ns=50080295` -> `Test result: SUCCESS`
  - PV64 and HVM64 (`xen43` debug): both `Test result: SUCCESS`

### Evidence tier

Live pre-fix nested Xen (`xen43` release and debug, unmodified `r43` tree) with QMP LAPIC hardware-register (`TMICT`) readout, Xen debug-key `a`, co-pinned probe execution, `objdump` disassembly of `xen-syms-4.19.6` / `~debug`, and live post-fix control on unmodified `xen44` (`r44`, includes upstream `4f14d97a62`).

### Lab cleanup

- `xenlab stop XL-039-r44` completed (`XL-039-r44 stopped, overlay deleted`).
- `xenlab stop XL-039-r43` completed (`XL-039-r43 stopped, overlay deleted`).
- Verified via `xenlab list --running`: zero VMs started by `XL-039` remain running.
