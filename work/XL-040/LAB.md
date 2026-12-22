# XL-040 lab results: X44-0275-01, V-037-01

Summary: `X44-0275-01` reproduced in every run across r44 (Xen 4.22.0, release and debug) and r43 (Xen 4.19.6-9, release and debug) on three CPU models: nested Intel Xeon 6527P, bare-metal Intel Xeon E-2386G, and bare-metal AMD Ryzen 7 9700X (Zen 5). `V-037-01` did not reproduce on any of those three CPUs across data-write breakpoint, data-read breakpoint, or MovSS-deferred `#DB` variations, because hardware cleared preset `DR6.B0..B3` on every Xen-context `#DB` even while preserving preset `DR6.BD|BT`.

## Shared setups

| Setup | Host / CPU | Xen version and build | KSM state | Runs |
|---|---|---|---|---|
| `xenlab` `xen44` release | Lab host `aws` (`xenlab`, Intel Xeon 6527P, Family 6 Model 173 Stepping 1, KVM nested VMX, `host_boot_id=843bd23c-1911-4b25-977e-80b053fa9928`), VM `XL-040-r44` (Debian 13, 4 vCPU, 8191 MB, `mem_merge=off`, `boot_id=3c48a781-4f3f-4a92-9a73-a85c8d7ad6cd`) | `Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:18:31 UTC 2026`, `build_id=1732212c769a56f201d9028c8c9b09debda9d5bd`, `Using IDT event delivery` (r44 tree, Qubes `main` queue; image sha512 `78fc8a0fd36dd1ab...`) | `aws`: `ksm/run=0`, VM `mem_merge=off`; dom0: `ksm/run=0` | 3 (`logs/xen44-release-run1..3.log`) |
| `xenlab` `xen44` debug | Same VM `XL-040-r44` rebooted into debug (`boot_id=3cfafb08-2179-443b-8aa4-de3ae2b98cf1`) | `Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=y Mon Dec 21 18:18:48 UTC 2026`, `build_id=55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`, `Using IDT event delivery` (`CONFIG_DEBUG=y`) | `aws`: `ksm/run=0`, VM `mem_merge=off`; dom0: `ksm/run=0` | 1 (`logs/xen44-debug-run1.log`) |
| `xenlab` `xen43` release | Same lab host `aws`, VM `XL-040-r43` (Debian 13, 4 vCPU, 8191 MB, `mem_merge=off`, `boot_id=8d14e6be-9103-4fa4-a765-2f90c2013ef2`) | `Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:17:30 UTC 2026`, `build_id=0197736936f768bd466f80b4a49c0c845a8c27c2` (r43 tree, Qubes `release4.3` rel 9; image sha512 `6cc2b0cfaabb7ea9...`) | `aws`: `ksm/run=0`, VM `mem_merge=off`; dom0: `ksm/run=0` | 3 (`logs/xen43-release-run1..3.log`) |
| `xenlab` `xen43` debug | Same VM `XL-040-r43` rebooted into debug (`boot_id=4e8617b4-c4a9-48cf-a2f2-5bf218199692`) | `Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=y Mon Dec 21 18:17:48 UTC 2026`, `build_id=5ad638fc94337b900b63772a1e8d43bb559474b1` (`CONFIG_DEBUG=y`) | `aws`: `ksm/run=0`, VM `mem_merge=off`; dom0: `ksm/run=0` | 1 (`logs/xen43-debug-run1.log`) |
| Bare-metal Intel (`perf2bm`) | Qubes OS 4.3.2 dom0, Intel Xeon E-2386G (Family 6 Model 167 Stepping 1), 6 online CPUs (`0,2,4,6,8,10`, `smt=off`), `boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8` | `rpm -q xen-hypervisor`: `xen-hypervisor-4.19.6-9.fc41.x86_64`, `# CONFIG_DEBUG is not set`, `gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`, `build_id=893686539984cf2275dd415f89754cb2c87dede0` | dom0: `ksm/run=0` | 3 (`logs/perf2bm-r43-run1..3.log`) |
| Bare-metal AMD (`amd1bm`) | Qubes OS 4.3.2 dom0, AMD Ryzen 7 9700X (Zen 5, Family 26 Model 68 Stepping 0), 8 online CPUs (`0,2,4,6,8,10,12,14`, `smt=off`), `boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93` | `rpm -q xen-hypervisor`: `xen-hypervisor-4.19.6-9.fc41.x86_64`, `# CONFIG_DEBUG is not set`, `gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`, `build_id=893686539984cf2275dd415f89754cb2c87dede0` | dom0: `ksm/run=0` | 3 (`logs/amd1bm-r43-run1..3.log`) + isolated readbp log |

Differences between `xenlab` and a full Qubes OS machine: `xenlab` runs Xen nested under KVM on `aws` with a Debian 13 dom0, `xl`, and GCC 14.2.0, and HVM tests use dom0 `qemu-xen` rather than a stub domain. The bare-metal Qubes OS 4.3.2 runs on `perf2bm` and `amd1bm` eliminate nested virtualization and test the shipped Fedora RPM (`xen-hypervisor-4.19.6-9.fc41.x86_64`) directly on bare metal with `type="pvh"` (matching Qubes AppVMs) and `type="pv"` (matching Qubes stub domains).

Build and test sources: 13 minimal XTF tests (`scripts/xtf-tests/xl040-*`) built inside `xenlab` against XTF `453490df6f65` with XTF's default `-Wall -Wextra -Werror`. Runner scripts: `scripts/run-xl040.sh` (for `xenlab`) and `scripts/run-bm.sh` (for bare metal under `/root/e2e/LOCK`). All tests ran with dom0 pinned off the last online pCPU (`pCPU 3` on `xenlab`, `pCPU 10` on `perf2bm`, `pCPU 14` on `amd1bm`) and sender/receiver domains pinned strictly to that pCPU.

---

LAB X44-0275-01: reproduced

Physical `%dr6` is not reset when a PV64 or Intel VMX (HVM/PVH) vCPU switches out. When a PV64 vCPU with inactive `DR7` (`0x00000400`) later runs on the same pCPU and takes a `#DB` under IDT delivery, `handle_DB_IDT()` reads the stale physical `%dr6` and merges the surviving bits into the receiving PV64 domain's `v->arch.dr6`, observable via `HYPERVISOR_get_debugreg(6)`.

### Where it ran, versions, and KSM state

Ran on all six setups in the table above: `xen44` release (3/3 runs), `xen44` debug (1/1), `xen43` release (3/3), `xen43` debug (1/1), bare-metal Intel `perf2bm` (3/3), and bare-metal AMD `amd1bm` (3/3). KSM was off (`0`) on every host and dom0 involved (`mem_merge=off` on `xenlab` VMs).

### Commands

```bash
# On aws (xenlab):
xenlab start XL-040-r44 xen44 release
for d in scripts/xtf-tests/xl040-*; do xenlab copy XL-040-r44 "$d" /opt/xtf/tests/; done
xenlab copy XL-040-r44 scripts/run-xl040.sh /root/run-xl040.sh
xenlab ssh XL-040-r44 'make -C /opt/xtf TESTS="$(echo /opt/xtf/tests/xl040-*)" -j4'
xenlab ssh XL-040-r44 bash /root/run-xl040.sh all

# On bare-metal Qubes 4.3.2 (perf2bm and amd1bm, under /root/e2e/LOCK):
bash /tmp/xl040-bm/run-bm.sh
```

Each sender writes `(X86_DR6_DEFAULT | B0 | B1 | B2 | B3 | BD | BT) & ~(RTM | BLD)` (`0xfffea7ff`) into `%dr6` with inactive `DR7` (`0x00000400`) via `HYPERVISOR_set_debugreg(6, ...)` (PV64) or `write_dr7(X86_DR7_DEFAULT); write_dr6(...)` (HVM64/PVH), then either exits or stays alive in blocked state (`-b----` via `SCHEDOP_block`). Control senders write `X86_DR6_DEFAULT` (`0xffff0ff0`). The PV64 receiver verifies `dr6_before=0xffff0ff0` and `dr7_before=0x00000400`, triggers a `#DB` via `EFLAGS.TF` single-step (`xl040-dr6-recv-pv`) or `ICEBP` (`0xf1`, `xl040-dr6-recv-pv-icebp`), and reads `HYPERVISOR_get_debugreg(6)`.

### Results matrix across all 14 runs

| Setup | PV64 -> PV64 (`TF`) | PV64 -> PV64 (`ICEBP`) | HVM64 / PVH -> PV64 (`TF`) | HVM64 / PVH -> PV64 (`ICEBP`) | Controls (default DR6) |
|---|---|---|---|---|---|
| `xen44` release (3/3) & debug (1/1), Intel Xeon 6527P | Leaked `0x0000a000` (`BD\|BT`): `0xffffeff0` | Leaked `0x0000a000` (`BD\|BT`): `0xffffaff0` | Leaked `0x0000a000` (`BD\|BT`) for both HVM64 and PVH (exited & blocked): `0xffffeff0` | Leaked `0x0000a000` (`BD\|BT`): `0xffffaff0` | Clean (`0xffff4ff0` TF, `0xffff0ff0` ICEBP) |
| `xen43` release (3/3) & debug (1/1), Intel Xeon 6527P | Leaked `0x0000a000` (`BD\|BT`): `0xffffeff0` | Leaked `0x0000a000` (`BD\|BT`): `0xffffaff0` | Leaked `0x0000a000` (`BD\|BT`) for both HVM64 and PVH (exited & blocked): `0xffffeff0` | Leaked `0x0000a000` (`BD\|BT`): `0xffffaff0` | Clean (`0xffff4ff0` TF, `0xffff0ff0` ICEBP) |
| Bare-metal Intel `perf2bm` (3/3), Xeon E-2386G, r43 | Leaked `0x0000a000` (`BD\|BT`): `0xffffeff0` | Leaked `0x0000a000` (`BD\|BT`): `0xffffaff0` | Leaked `0x0000a000` (`BD\|BT`) for PVH (exited & blocked): `0xffffeff0` | Leaked `0x0000a000` (`BD\|BT`): `0xffffaff0` | Clean (`0xffff4ff0` TF, `0xffff0ff0` ICEBP) |
| Bare-metal AMD `amd1bm` (3/3), Ryzen 7 9700X Zen 5, r43 | Leaked `0x0000a000` (`BD\|BT`): `0xffffeff0` | Leaked `0x0000a00f` (`BD\|BT\|B0..B3`, all 6 bits): `0xffffafff` | No leak (`0x00000000`): `0xffff4ff0` (AMD SVM keeps guest DR6 in VMCB across `#VMEXIT`) | No leak (`0x00000000`): `0xffff0ff0` | Clean (`0xffff4ff0` TF, `0xffff0ff0` ICEBP) |

### Decisive lines verbatim

From `logs/xen44-release-run1.log` (Intel Xeon 6527P, Xen 4.22.0 release; identical across runs 1-3, `xen44` debug, and `xen43` release/debug):

```text
--- ARM 2: PV64 blocked -> PV64 TF ---
[2026-12-21 18:34:16] xl040-dr6-send-pv-blk: READY_BLOCKED rc=0 wrote=0xfffea7ff dr6=0xffffafff dr7=0x00000400
xl040-send-pv-blk                            7   128     1     -b----       0.0
[2026-12-21 18:34:16] xl040-dr6-recv-pv: dr6_before=0xffff0ff0 dr7_before=0x00000400 fault=0x80010000 (#DB) dr6_after=0xffffeff0 pending=0x0000e000 leaked=0x0000a000
[2026-12-21 18:34:16] Fail: leaked DR6 bits 0x0000a000 (dr6_after=0xffffeff0)
[2026-12-21 18:34:16] Test result: FAILURE
--- ARM 3: PV64 control (default DR6) -> PV64 TF ---
[2026-12-21 18:34:16] xl040-dr6-send-pv-ctrl: rc=0 wrote=0xffff0ff0 dr6=0xffff0ff0 dr7=0x00000400
[2026-12-21 18:34:16] xl040-dr6-recv-pv: dr6_before=0xffff0ff0 dr7_before=0x00000400 fault=0x80010000 (#DB) dr6_after=0xffff4ff0 pending=0x00004000 leaked=0x00000000
[2026-12-21 18:34:16] Success: DR6 contains BS only (dr6_after=0xffff4ff0)
[2026-12-21 18:34:16] Test result: SUCCESS
--- ARM 10: PVH blocked -> PV64 TF ---
[2026-12-21 18:34:20] xl040-dr6-send-hvm-blk: READY_BLOCKED wrote=0xfffea7ff dr6=0xfffea7ff dr7=0x00000400
xl040-send-pvh-blk                          23   128     1     -b----       0.0
[2026-12-21 18:34:20] xl040-dr6-recv-pv: dr6_before=0xffff0ff0 dr7_before=0x00000400 fault=0x80010000 (#DB) dr6_after=0xffffeff0 pending=0x0000e000 leaked=0x0000a000
[2026-12-21 18:34:20] Fail: leaked DR6 bits 0x0000a000 (dr6_after=0xffffeff0)
[2026-12-21 18:34:20] Test result: FAILURE
--- ARM 11: PVH control -> PV64 TF ---
[2026-12-21 18:34:20] xl040-dr6-send-hvm-ctrl: wrote=0xffff0ff0 dr6=0xffff0ff0 dr7=0x00000400
[2026-12-21 18:34:20] xl040-dr6-recv-pv: dr6_before=0xffff0ff0 dr7_before=0x00000400 fault=0x80010000 (#DB) dr6_after=0xffff4ff0 pending=0x00004000 leaked=0x00000000
[2026-12-21 18:34:20] Success: DR6 contains BS only (dr6_after=0xffff4ff0)
[2026-12-21 18:34:20] Test result: SUCCESS
```

From `logs/perf2bm-r43-run1.log` (bare-metal Intel Xeon E-2386G, `xen-hypervisor-4.19.6-9.fc41`, identical across runs 1-3):

```text
--- ARM 2: PV64 blocked -> PV64 TF ---
xl040-send-pv-blk                          956   128     1     -b----       0.0
[2026-12-21 18:36:00] xl040-dr6-recv-pv: dr6_before=0xffff0ff0 dr7_before=0x00000400 fault=0x80010000 (#DB) dr6_after=0xffffeff0 pending=0x0000e000 leaked=0x0000a000
--- ARM 7: PVH blocked -> PV64 TF ---
xl040-send-pvh-blk                         966   128     1     -b----       0.0
[2026-12-21 18:36:02] xl040-dr6-recv-pv: dr6_before=0xffff0ff0 dr7_before=0x00000400 fault=0x80010000 (#DB) dr6_after=0xffffeff0 pending=0x0000e000 leaked=0x0000a000
--- ARM 8: PVH control -> PV64 TF ---
[2026-12-21 18:36:02] xl040-dr6-recv-pv: dr6_before=0xffff0ff0 dr7_before=0x00000400 fault=0x80010000 (#DB) dr6_after=0xffff4ff0 pending=0x00004000 leaked=0x00000000
```

From `logs/amd1bm-r43-run1.log` (bare-metal AMD Ryzen 7 9700X Zen 5, `xen-hypervisor-4.19.6-9.fc41`, identical across runs 1-3):

```text
--- ARM 2: PV64 blocked -> PV64 TF ---
xl040-send-pv-blk                          171   128     1     -b----       0.0
[2026-12-21 18:36:38] xl040-dr6-recv-pv: dr6_before=0xffff0ff0 dr7_before=0x00000400 fault=0x80010000 (#DB) dr6_after=0xffffeff0 pending=0x0000e000 leaked=0x0000a000
--- ARM 4: PV64 blocked -> PV64 ICEBP ---
xl040-send-pv-blk                          175   128     1     -b----       0.0
[2026-12-21 18:36:39] xl040-dr6-recv-pv-icebp: dr6_before=0xffff0ff0 dr7_before=0x00000400 fault=0x80010000 (#DB) dr6_after=0xffffafff leaked=0x0000a00f
--- ARM 5: PV64 control -> PV64 ICEBP ---
[2026-12-21 18:36:39] xl040-dr6-recv-pv-icebp: dr6_before=0xffff0ff0 dr7_before=0x00000400 fault=0x80010000 (#DB) dr6_after=0xffff0ff0 leaked=0x00000000
--- ARM 7: PVH blocked -> PV64 TF ---
xl040-send-pvh-blk                         181   128     1     -b----       0.0
[2026-12-21 18:36:39] xl040-dr6-recv-pv: dr6_before=0xffff0ff0 dr7_before=0x00000400 fault=0x80010000 (#DB) dr6_after=0xffff4ff0 pending=0x00004000 leaked=0x00000000
--- ARM 9: PVH blocked -> PV64 ICEBP ---
xl040-send-pvh-blk                         185   128     1     -b----       0.0
[2026-12-21 18:36:40] xl040-dr6-recv-pv-icebp: dr6_before=0xffff0ff0 dr7_before=0x00000400 fault=0x80010000 (#DB) dr6_after=0xffff0ff0 leaked=0x00000000
```

Xen console (`xl dmesg`) printed no lines for any `X44-0275-01` arm on either release or debug builds. Note also that on Intel Xeon 6527P, `xl040-dr6-send-hvm` cleared inverted-polarity `RTM` (bit 16) and `BLD` (bit 11) in physical `%dr6` (`dr6=0xfffea7ff`), whereas `x86_adj_dr6_rsvd()` masked those bits back to 1 in the receiving PV64 domain because its default CPU policy does not advertise `rtm` or `bld`.

### Normal-use check

On every `xenlab` run before the pinned tests: `test-pv64-example`, `test-hvm64-example`, `test-hvm64-debug-regs`, and `test-pv64-xsa-260` all passed `SUCCESS`. On every bare-metal run (`perf2bm`, `amd1bm`): `test-pv64-example`, `test-hvm64-example` (as PVH), and `test-hvm64-debug-regs` (as PVH) all passed `SUCCESS`. On every run across all four setups, every control arm (sender writes `X86_DR6_DEFAULT`) produced `leaked=0x00000000` (`dr6_after=0xffff4ff0` for TF, `0xffff0ff0` for ICEBP) and `Test result: SUCCESS`.

### Evidence tier

Live run of uninstrumented Qubes-patched Xen 4.22.0 (`r44`, release and debug) and Xen 4.19.6-9 (`r43`, release and debug) in nested `xenlab` VMs on Intel Xeon 6527P, plus live bare-metal runs of the shipped Qubes OS 4.3.2 `xen-hypervisor-4.19.6-9.fc41` release RPM on Intel Xeon E-2386G (`perf2bm`) and AMD Ryzen 7 9700X (`amd1bm`), all KSM-free (`ksm/run=0`).

### Commands to test a fix

Build and install the patched hypervisor inside a `xenlab` VM (`xen44` or `xen43`, following `/srv/qubes-lab/xenlab/README.md`), copy `scripts/xtf-tests/xl040-*` into `/opt/xtf/tests/` and `scripts/run-xl040.sh` into `/root/`, build the tests, and run:

```bash
xenlab ssh <VM> 'make -C /opt/xtf TESTS="$(echo /opt/xtf/tests/xl040-*)" -j4'
xenlab ssh <VM> bash /root/run-xl040.sh dr6
```

After a fix, every `xl040-dr6-recv-pv` and `xl040-dr6-recv-pv-icebp` arm across PV64, HVM64, and PVH senders must report `leaked=0x00000000` and `Test result: SUCCESS` (with `dr6_after=0xffff4ff0` for TF and `0xffff0ff0` for ICEBP). On AMD bare metal (`amd1bm`), repeat with `scripts/run-bm.sh` to confirm PV64->PV64 ICEBP also reports `leaked=0x00000000`.

---

LAB V-037-01: not-reproduced

Presetting `DR6.B0` (or `B0|B2|B3|BD|BT`) in a PV64 domain with `DR0` configured as an execute breakpoint did not trigger the `"Hit instruction breakpoint in Xen context"` branch (nor `ASSERT_UNREACHABLE()` on debug builds, nor physical `DR7` clearing) on any of the three CPUs tested. On every Xen-context `#DB` tested (data-write breakpoint during `copy_to_guest`, data-read breakpoint during `copy_from_guest`, and `MovSS`-deferred `#DB` on `SYSCALL`), hardware cleared the preset `B0..B3` bits in physical `%dr6` while keeping the preset `BD|BT` bits intact.

### Where it ran, versions, and KSM state

Same six setups and 14 runs as `X44-0275-01` above: `xen44` release (3/3), `xen44` debug (1/1, `CONFIG_DEBUG=y`), `xen43` release (3/3), `xen43` debug (1/1, `CONFIG_DEBUG=y`), bare-metal Intel `perf2bm` (3/3), and bare-metal AMD `amd1bm` (3/3 + isolated un-ratelimited `readbp` run). KSM was off (`0`) everywhere.

### Variations tried

1. **Verifier's exact scenario (`xl040-v037-preset` vs `xl040-v037-ctrl`):** PV64 sets `DR0` to a valid guest function address (`DR7_SYM(0, L, X, 8)`), `DR1` to a guest buffer (`DR7_SYM(1, L, W, 32)`), sets `DR7 = 0x00d00505`, presets `DR6 = 0xffff0ff1` (`B0` set) via `HYPERVISOR_set_debugreg(6, ...)`, and calls `HYPERVISOR_xen_version(XENVER_extraversion, xen_buf)` so Xen writes `xen_buf` inside `copy_to_guest_pv`/`copy_to_guest_ll`.
2. **Positive preset proof (`xl040-v037-bdproof`):** Identical setup, but presets `DR6 = 0xffffaffd` (`B0 | B2 | B3 | BD | BT`) right before `XENVER_extraversion`. Because `BD|BT` (`0xa000`) appeared verbatim in Xen's first `Hit #DB in Xen context` line (`dbg a002` / `dr6 ffffaff2`) and disappeared on the second `#DB` (`dbg 2` / `dr6 ffff0ff2`, after Xen reset physical `%dr6`), this proves physical `%dr6` genuinely carried our preset into the first `#DB` and the CPU itself cleared `B0, B2, B3`.
3. **Data-read breakpoint during `copy_from_guest` (`xl040-v037-readbp`):** Same `0xffffaffd` preset with `DR1` set to `DR7_SYM(1, L, RW, 32)` on `struct sched_poll` read by Xen in `HYPERVISOR_sched_op(SCHEDOP_poll, &poll_arg)` (`copy_from_guest_pv` / `copy_from_guest_ll`).
4. **MovSS shadow deferred `#DB` on `SYSCALL` (`xl040-v037-movss`):** Same `0xffffaffd` preset with `DR0` execute breakpoint, triggering `#DB` at Xen's `lstar_enter` stub via `mov %[ss], %ss; syscall` with `DR1` watching `&user_ss`, and also trying `pushfq; orq $0x100, (%rsp); popfq; mov %[ss], %ss; syscall`.
5. **Physical `DR7` check:** Because `handle_DB()` (`traps.c:2156`) calls `write_debugreg(7, 0)` without modifying `v->arch.dr7`, `HYPERVISOR_get_debugreg(7)` always returns `v->arch.dr7` (`util-xen.c:192`). Each test therefore checks both `xl dmesg` (for `"Hit instruction breakpoint in Xen context"` or an `ASSERT_UNREACHABLE` panic) and an immediate post-hypercall guest access to the watched buffer to confirm whether physical `DR7` is still active (`hw_dr7_fault=0x80010000 (#DB)`).

### Decisive lines verbatim

From `logs/xen44-debug-run1.log` (Intel Xeon 6527P, Xen 4.22.0 `debug=y` with `CONFIG_DEBUG=y`; identical `dbg` values on `xen44` release runs 1-3, and matching `dr6 ffffaff2`/`ffff0ff2`/`ffffaff0` on `xen43` release runs 1-3 and `xen43` debug):

```text
--- V037 ARM 2: Preset B0 in DR6 (data write bp) ---
[2026-12-21 18:33:52] xl040-v037-preset: rc=0,0,0,0 ver=0 dr7_cfg=0x00d00505 dr7_vcpu=0x00d00505 dr6_vcpu=0xffff0ff1 hw_dr7_fault=0x80010000 (#DB)
(XEN) [  580.801818] d34v0 Hit #DB in Xen context: e008:ffff82d040382423 [copy_to_guest_pv+0x48/0x54], stk e010:ffff830273dffa60, dbg 2

--- V037 ARM 3: Preset B0|B2|B3|BD|BT proof (data write bp) ---
[2026-12-21 18:33:54] xl040-v037-bdproof: rc=0,0,0,0 ver=0 dr6_preset=0xffffaffd dr7_vcpu=0x00d00505 dr6_vcpu=0xffffaffd hw_dr7_fault=0x80010000 (#DB)
(XEN) [  581.990171] d35v0 Hit #DB in Xen context: e008:ffff82d040382423 [copy_to_guest_pv+0x48/0x54], stk e010:ffff830273dffa60, dbg a002
(XEN) [  581.999306] d35v0 Hit #DB in Xen context: e008:ffff82d040382423 [copy_to_guest_pv+0x48/0x54], stk e010:ffff830273dffa60, dbg 2

--- V037 ARM 4: Preset B0|B2|B3|BD|BT (data read bp via copy_from_guest) ---
[2026-12-21 18:33:55] xl040-v037-readbp: rc=0,0,0,0 poll=0 dr6_preset=0xffffaffd hw_dr7_fault=0x80010000 (#DB)
(XEN) [  583.297209] d36v0 Hit #DB in Xen context: e008:ffff82d0403824e5 [copy_from_guest_pv+0x5d/0x6e], stk e010:ffff830273dffe38, dbg a002
(XEN) [  583.305423] d36v0 Hit #DB in Xen context: e008:ffff82d0403824e5 [copy_from_guest_pv+0x5d/0x6e], stk e010:ffff830273dffe38, dbg 2

--- V037 ARM 5: Preset B0|B2|B3|BD|BT (MovSS+DR1 and MovSS+TF) ---
[2026-12-21 18:33:56] xl040-v037-movss: syscalls=2 dr1_hw_fault=0x80010000 (#DB) tf_hw_fault=0x80010000 (#DB)
(XEN) [  584.480326] d37v0 Hit #DB in Xen context: e008:ffff82d07fffb180 [ffff82d07fffb180], stk e010:0000000000111ff8, dbg a000
```

From bare-metal Intel `perf2bm` (`logs/perf2bm-r43-run1.log` and `run3.log`, Xeon E-2386G, `xen-hypervisor-4.19.6-9.fc41`):

```text
(XEN) d975v0 Hit #DB in Xen context: e008:ffff82d040328dba [copy_to_guest_ll+0x2a/0x40], stk e010:ffff830837defaa8, dr6 ffff0ff2
(XEN) d976v0 Hit #DB in Xen context: e008:ffff82d040328dba [copy_to_guest_ll+0x2a/0x40], stk e010:ffff830837defaa8, dr6 ffffaff2
(XEN) d976v0 Hit #DB in Xen context: e008:ffff82d040328dba [copy_to_guest_ll+0x2a/0x40], stk e010:ffff830837defaa8, dr6 ffff0ff2
(XEN) d1033v0 Hit #DB in Xen context: e008:ffff82d040328dfa [copy_from_guest_ll+0x2a/0x40], stk e010:ffff830837defea0, dr6 ffffaff2
```

From bare-metal AMD `amd1bm` (`logs/amd1bm-r43-run1.log`, `run2.log`, and `logs/amd1bm-r43-readbp-dmesg.log`, Ryzen 7 9700X Zen 5, `xen-hypervisor-4.19.6-9.fc41`):

```text
(XEN) d190v0 Hit #DB in Xen context: e008:ffff82d040328dba [copy_to_guest_ll+0x2a/0x40], stk e010:ffff83102069faa8, dr6 ffff0ff2
(XEN) d191v0 Hit #DB in Xen context: e008:ffff82d040328dba [copy_to_guest_ll+0x2a/0x40], stk e010:ffff83102069faa8, dr6 ffffaff2
(XEN) d191v0 Hit #DB in Xen context: e008:ffff82d040328dba [copy_to_guest_ll+0x2a/0x40], stk e010:ffff83102069faa8, dr6 ffff0ff2
(XEN) d250v0 Hit #DB in Xen context: e008:ffff82d040328dfa [copy_from_guest_ll+0x2a/0x40], stk e010:ffff83102069fea0, dr6 ffffaff2
(XEN) d250v0 Hit #DB in Xen context: e008:ffff82d040328dfa [copy_from_guest_ll+0x2a/0x40], stk e010:ffff83102069fea0, dr6 ffff0ff2
(XEN) d221v0 Hit #DB in Xen context: e008:ffff82d07fff0700 [ffff82d07fff0700], stk e010:0000000000111ff8, dr6 ffffaff2
```

Zero occurrences of `"Hit instruction breakpoint in Xen context"` or `ASSERT_UNREACHABLE` occurred across all 14 runs (including both `xen44` debug and `xen43` debug), and `hw_dr7_fault` remained `0x80010000 (#DB)` on every arm.

### Normal-use check

Same normal-use checks as above (`test-pv64-example`, `test-hvm64-example`, `test-hvm64-debug-regs`, `test-pv64-xsa-260`, plus `xl040-v037-ctrl` confirming data-breakpoint `#DB` delivery in Xen context with clean `DR6` logs `dbg 2` / `dr6 ffff0ff2` and leaves hardware `DR7` active).

### Evidence tier and scope limits

Live runs of uninstrumented Qubes-patched Xen 4.22.0 (release and debug) and Xen 4.19.6-9 (release and debug) on Intel Xeon 6527P (nested), plus bare-metal Qubes OS 4.3.2 `xen-hypervisor-4.19.6-9.fc41` release builds on Intel Xeon E-2386G and AMD Ryzen 7 9700X, all KSM-free. Older or other x86 microarchitectures outside those three CPUs were not tested; the observed hardware behavior matches Xen's own note in `xen/arch/x86/debug.c` that only `ICEBP` on AMD (which executes in guest context, not Xen context) leaves `B0..B3` uncleared.
