# Verification Gate Results — `XEN-S3-S4-S8-GATES-20261222`

Internal diagnostic verification report closing the open verification gates in `R/XEN-DEVEL-PLAN-FIX2-SOL/REPORTS.md` for `N3`, `N2`, `N6`, `N7`, `S8`, and `S4`. No upstream fix patches, public prose, GitHub actions, Matrix posts, or mails were created.

## Summary Table

| Gate | Target (`REPORTS.md`) | Verdict | Evidence Tier | KSM | Primary Logs |
|---|---|---|---|---|---|
| **N3** | `x86emul`: `PEXTRB`/`PEXTRW` reg upper bits & `VPCMPESTRI/M` `VEX.W` outside 64-bit mode | **VERIFIED** | Userspace `x86_emulate()` linked from unmodified `staging` (`779c0514aa27`) & `r44`, compared against native Xeon 6527P 64-bit & 32-bit hardware oracles | `0` | `logs/N3-staging-repro.log`, `logs/N3-r44-repro.log`, `logs/N3-upstream-regression.log` |
| **N2** | `x86/vpt`: `pt_irq_vector()` reads `vpic[isa_irq >> 3]` without checking `pt->source` | **VERIFIED** | Live nested `xen44` (`debug=y ubsan=y`) on `xenlab` with XTF HVM64 guest (`HPET` GSI 20 + `PIT`/`PIC`) | `0` | `logs/N2-vpt-ubsan.log` |
| **N6** | `x86/AMD`: `amd_init_ssbd()`/`set_legacy_ssbd()` unlocked bring-up write (AMD & Hygon) | **VERIFIED** | Source/git/maintainer check across `stable-4.17..4.22`, `staging` (`28bd01fa26a3` & `779c0514aa27`), `r44`, `r43`, and `work/XL-004/LAB.md` audit (note: raw `epyc-*.log`/`dhyana-*.log` not mirrored into `work/XL-004/`) | `0` | `logs/N6-facts-check.log` |
| **N7** | `xen/sched`: `credit2` moves polling vCPU without its `sched_urgent_count` | **VERIFIED** | Live nested `xen44` (`credit2_runqueue=cpu`, read-only `sched_urgent_count` diagnostic printk) on `xenlab` with PV64 XTF guest | `0` | `logs/N7-credit2-urgent.log` |
| **S8** | `libxenguest` LZ4 decoder (`stable-4.21`): dom0 heap disclosure, `offset==0`, UBSan/ASan bounds | **VERIFIED** | Standalone userspace harness compiling unmodified `stable-4.21` (`5304bfb1577b`) `xg_dom_decompress_lz4.c` + `xen/common/lz4/decompress.c` under plain glibc & `-fsanitize=address,undefined` | `0` | `logs/S8-stable-4.21-asan.log`, `logs/S8-asan-ubsan-full.log` |
| **S4** | `vmx_vmenter_helper()` skips `INVEPT` with `vpid=0` | **VERIFIED** | Live nested `xen44` (`release` unmodified + `debug` read-only `INVEPT` counter) on `xenlab` comparing `vpid=0` vs `vpid=1` with XTF HVM64 guest | `0` | `logs/S4-vpid0-unmodified.log`, `logs/S4-vpid0-diag.log`, `logs/S4-vpid1-baseline.log`, `logs/S4-vpid1-diag.log` |

Shared lab host environment on `aws` (`xenlab`): Intel Xeon 6527P (`sse4_1 sse4_2 avx avx2 avx512f avx512dq avx512bw avx512vl`), host `boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`, host `/sys/kernel/mm/ksm/run = 0`, `gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0`. Nested `xenlab` image `xen44`: Xen `4.22.0` (`RELEASE-4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`, tree `r44`), Debian 13 dom0 (`6.12.122+deb13-amd64`), `gcc (Debian 14.2.0-19) 14.2.0`, XTF `453490df6f65`, QEMU `mem-merge=off`, dom0 `/sys/kernel/mm/ksm/run = 0`.

---

## N3 — `x86emul`: `PEXTRB`/`PEXTRW` register upper bits & `VPCMPESTRI/M` `VEX.W` outside 64-bit mode

- **Verdict:** `VERIFIED`
- **Versions & Environment:**
  - Upstream `xen.git` `staging` HEAD `779c0514aa27b5d6dc996d39f4c333fde9fa49fd` (`xen/arch/x86/x86_emulate/x86_emulate.c`: `pextr:` at lines 7206–7233, `0f3a 0x60..0x63` at lines 7591–7652)
  - Cross-checked on `r44` (`RELEASE-4.22.0` + Qubes `main` `9b0525df4bcc`: `pextr:` at lines 7188–7215, `0f3a 0x60..0x63` at lines 7571–7632)
  - Host `aws` (`xenlab`), `boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`, Intel Xeon 6527P (supports SSE4.1, SSE4.2, AVX, AVX-512BW), `gcc 13.3.0`, **KSM = `0`**
- **Commands:**
  ```bash
  # Build unmodified tools/tests/x86_emulator objects on staging
  make -C xen-staging/tools/include -j16
  make -C xen-staging/tools/tests/x86_emulator -j16 test_x86_emulator

  # 32-bit native hardware oracle for VPCMPESTRI/M with VEX.W=1 (imm8=0x00 Equal Any, EAX=EDX=-1)
  as --32 scripts/n3_compat32_oracle.S -o n3_compat32_oracle.o
  ld -m elf_i386 n3_compat32_oracle.o -o n3_compat32_oracle
  ./n3_compat32_oracle

  # Link standalone diagnostic harness against unmodified staging x86_emulate objects
  gcc -Wall -Werror -Wstrict-prototypes -O2 -fomit-frame-pointer -fno-strict-aliasing \
      -iquote xen-staging/xen/arch/x86 -Ixen-staging/tools/include -Ixen-staging/tools/tests/x86_emulator \
      -fno-PIE -no-pie -Og -g -c scripts/n3_x86emul_repro.c -o n3_x86emul_repro.o
  gcc -Wall -Werror -fno-PIE -no-pie -Wl,--wrap=fwrite -Wl,--wrap=memcmp -Wl,--wrap=memcpy \
      -Wl,--wrap=memset -Wl,--wrap=printf -Wl,--wrap=putchar -Wl,--wrap=puts -Wl,--wrap=snprintf \
      -Wl,--wrap=strstr -Wl,--wrap=vprintf -Wl,--wrap=vsnprintf -o n3_x86emul_repro \
      n3_x86emul_repro.o x86-emulate.o cpuid.o wrappers.o x86_emulate/{0f01,0fae,0fc7,blk,decode,fpu,util}.o
  ./n3_x86emul_repro
  ```
- **Decisive verbatim lines (`logs/N3-staging-repro.log`, identical on `logs/N3-r44-repro.log`):**
  ```text
  NATIVE 32-bit HW: VEX.W=1 -> VPCMPESTRI ECX=16 CF=0, VPCMPESTRM XMM0=0x0000
  NATIVE 32-bit HW: VEX.W=0 -> VPCMPESTRI ECX=16 CF=0, VPCMPESTRM XMM0=0x0000
  NATIVE 32-bit HW CONFIRMED: VEX.W=1 is ignored outside 64-bit mode!
  -- Guest mode: 64-bit (addr_size=64, lma=1) --
    legacy 66 0f3a 14 pextrb $0,%xmm0,%ebx         rc=0 native=0x0000000000000042 emul=0x00000000deadbe42 => MISMATCH_STALE_UPPER_BITS
    legacy 66 0f3a 15 pextrw $0,%xmm0,%ebx         rc=0 native=0x0000000000003342 emul=0x00000000dead3342 => MISMATCH_STALE_UPPER_BITS
    VEX 0f3a 14 vpextrb $0,%xmm0,%ebx              rc=0 native=0x0000000000000042 emul=0x00000000deadbe42 => MISMATCH_STALE_UPPER_BITS
    VEX 0f3a 15 vpextrw $0,%xmm0,%ebx              rc=0 native=0x0000000000003342 emul=0x00000000dead3342 => MISMATCH_STALE_UPPER_BITS
    EVEX 0f3a 14 vpextrb $0,%xmm0,%ebx             rc=0 native=0x0000000000000042 emul=0x00000000deadbe42 => MISMATCH_STALE_UPPER_BITS
    EVEX 0f3a 15 vpextrw $0,%xmm0,%ebx             rc=0 native=0x0000000000003342 emul=0x00000000dead3342 => MISMATCH_STALE_UPPER_BITS
    EVEX 0f c5 vpextrw $0,%xmm0,%ebx               rc=0 native=0x0000000000003342 emul=0x00000000dead3342 => MISMATCH_STALE_UPPER_BITS
  PEXTR SUMMARY: bugs_reproduced=14/14 controls_ok=8 controls_fail=0
  === N3 PART 2: VPCMPESTRI/VPCMPESTRM VEX.W outside 64-bit mode ===
    32-bit VPCMPESTRI reg VEX.W=1 (EAX=EDX=-1)   rc=0 ECX =0x0001 CF=1 (arch_expected: 0x0010 CF=0) => MISMATCH_VEX_W_HONORED
    32-bit VPCMPESTRM reg VEX.W=1 (EAX=EDX=-1)   rc=0 XMM0=0xfffe CF=1 (arch_expected: 0x0000 CF=0) => MISMATCH_VEX_W_HONORED
    32-bit VPCMPESTRI mem VEX.W=1 (EAX=EDX=-1)   rc=0 ECX =0x0001 CF=1 (arch_expected: 0x0010 CF=0) => MISMATCH_VEX_W_HONORED
    32-bit VPCMPESTRM mem VEX.W=1 (EAX=EDX=-1)   rc=0 XMM0=0xfffe CF=1 (arch_expected: 0x0000 CF=0) => MISMATCH_VEX_W_HONORED
  VPCMPESTR SUMMARY: bugs_reproduced=4/4 controls_ok=4 controls_fail=0
  ```
- **Normal-use & regression check:**
  - All 12/12 normal-use controls in `n3_x86emul_repro` matched hardware verbatim: legacy `66 0f c5` `pextrw`, VEX `0f c5` `vpextrw`, `pextrd`, memory-destination `pextrb`/`pextrw` (preserving surrounding bytes `0xaa`), 32-bit `VPCMPESTRI/M` with `VEX.W=0`, and 64-bit `VPCMPESTRI/M` with `VEX.W=1`.
  - Unmodified upstream `test_x86_emulator` (`logs/N3-upstream-regression.log`) passed 171 preceding tests before aborting on an unrelated pre-existing test encoding mismatch at `test_x86_emulator.c:4009` (`Testing {evex} vmovq %xmm11,32(%ecx)... failed!`, where `.byte 0x62, 0xf1, ...` encodes `%xmm1` while the inline asm loads `%xmm11`).
- **Artifacts:** `logs/N3-build.log`, `logs/N3-upstream-regression.log`, `logs/N3-staging-repro.log`, `logs/N3-r44-repro.log`, `scripts/n3_x86emul_repro.c`, `scripts/n3_compat32_oracle.S`.

---

## N2 — `x86/vpt`: `pt_irq_vector()` reads `vpic[isa_irq >> 3]` without checking `pt->source`

- **Verdict:** `VERIFIED`
- **Versions & Environment:**
  - `xen44` (`r44`, Xen `4.22.0`, unmodified `xen/arch/x86/hvm/vpt.c`, verified identical at lines 68–90 on fresh `xen.git` `staging` `779c0514aa27`), built with `CONFIG_DEBUG=y`, `CONFIG_UBSAN=y`, `CONFIG_UBSAN_FATAL=n` (`gcc (Debian 14.2.0-19) 14.2.0`)
  - `xenlab` VM `S348-n2`, host `boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`, dom0 `boot_id` `0454904c-7a24-42a0-9e32-16a94d5f936f`, **host KSM = `0`**, **dom0 KSM = `0`**, `mem-merge=off`
- **Mechanism verified live:** An HVM64 XTF guest (`scripts/n2-vpt-ubsan/main.c`) enables LAPIC xAPIC + LVT0 ExtINT (`0x700`), raises TPR to `0x60`, latches a master vPIC IRQ 0 via PIT mode 2 while `IF=0` (`pic_irr=0x01`), resets the PIT period (`0xffff`), configures HPET timer 0 on **GSI 20** (`PTSRC_ioapic`, `pt->irq = 20`, IO-APIC RTE 20 -> vector `0x50`) so HPET wins `pt_update_irq()` (`irq_issued = 1`) while `IF=0` keeps vPIC pending ahead of LAPIC, and then executes `sti; hlt`. On vPIC delivery (`intack.source = hvm_intsrc_pic`, vector `0x30`), `vmx_intr_assist()` calls `pt_intr_post()` -> `is_pt_irq()` -> `pt_irq_vector(pt, hvm_intsrc_pic)`, which indexes `vpic[20 >> 3]` = `vpic[2]` out of bounds of `struct hvm_hw_vpic vpic[2]`.
- **Commands:**
  ```bash
  xenlab start S348-n2 xen44 debug
  # Enable CONFIG_UBSAN=y (# CONFIG_UBSAN_FATAL is not set), rebuild /usr/src/xen-build/debug, install & reboot:
  xenlab reboot S348-n2 debug
  xenlab copy S348-n2 scripts/n2-vpt-ubsan /opt/xtf/tests/
  xenlab ssh S348-n2 "make -C /opt/xtf -j4 TESTS=tests/n2-vpt-ubsan"
  xenlab ssh S348-n2 "xl dmesg -c >/dev/null"
  xenlab xtf S348-n2 test-hvm64-example
  xenlab ssh S348-n2 "xl dmesg | grep -i ubsan || echo ZERO_UBSAN_WARNINGS_ON_NORMAL_USE"
  xenlab ssh S348-n2 "xl dmesg -c >/dev/null"
  xenlab xtf S348-n2 test-hvm64-n2-vpt-ubsan
  xenlab ssh S348-n2 "xl dmesg"
  ```
- **Decisive verbatim lines (`logs/N2-vpt-ubsan.log`):**
  ```text
  [2026-12-22 13:01:43] N2_DONE pic_irr=0x01 pic_irr2=0x01 pic_after_sti=1 hpet_during_tpr=0 hpet_total=387
  test-hvm64-n2-vpt-ubsan                  SUCCESS
  (XEN) [  347.527409] UBSAN: Undefined behaviour in /usr/src/xen-4.22.0/xen/arch/x86/hvm/vpt.c:80:41
  (XEN) [  347.528985] index 2 is out of range for type 'hvm_hw_vpic [2]'
  (XEN) [  347.530096] ----[ Xen-4.22.0  x86_64  debug=y ubsan=y  Not tainted ]----
  (XEN) [  347.534360] RFLAGS: 0000000000010082   CONTEXT: hypervisor (d10v0)
  (XEN) [  347.540023] r12: 0000000000000002   r13: ffff830278fc0528   r14: ffff83027db64000
  (XEN) [  347.541416] r15: 0000000000000014   cr0: 0000000080050033   cr4: 00000000007526e0
  (XEN) [  347.574614] Xen call trace:
  (XEN) [  347.575198]    [<ffff82d0402fc019>] R ubsan.c#ubsan_epilogue+0xa/0xd5
  (XEN) [  347.576434]    [<ffff82d0402fce10>] F __ubsan_handle_out_of_bounds+0x9d/0xd4
  (XEN) [  347.577751]    [<ffff82d040444c8e>] F pt_intr_post+0x1c5/0x3e6
  (XEN) [  347.578881]    [<ffff82d0403c37f0>] F vmx_intr_assist+0x497/0x898
  (XEN) [  347.580082]    [<ffff82d0403e8508>] F vmx_asm_vmexit_handler+0x108/0x220
  ```
- **Normal-use check:** `test-hvm64-example` passed (`SUCCESS`) under the same `debug=y ubsan=y` hypervisor with `ZERO_UBSAN_WARNINGS_ON_NORMAL_USE`.
- **Artifacts:** `logs/N2-vpt-ubsan.log`, `scripts/n2-vpt-ubsan/{Makefile,main.c}`.

---

## N6 — `x86/AMD`: CPU bring-up writes core-shared legacy SSBD bit without per-core lock (write-up facts check)

- **Verdict:** `VERIFIED` (with archival caveat for downstream writer)
- **Versions & Branches Checked (`logs/N6-facts-check.log`, KSM = `0`):**
  - Introducing commit `f6cd15188e097de1eb04855eb790a5f51c3ad71a` (`"amd/msr: implement VIRT_SPEC_CTRL for HVM guests using legacy SSBD"`) verified as ancestor of all 7 branches: `stable-4.17` (`8c9ebf3f31a4`), `stable-4.18` (`8ebd3d91128b`), `stable-4.19` (`f671f965a517`), `stable-4.20` (`fd2ecf4e2b7b`), `stable-4.21` (`5304bfb1577b`), `stable-4.22` (`59e7e3917930`), and `staging` (`28bd01fa26a3` and fresh `779c0514aa27`).
  - Line numbers verified unchanged on both `staging` `28bd01fa26a3` and `779c0514aa27`:
    - `xen/arch/x86/cpu/amd.c`: `amd_init_ssbd()` at line 642 calls `set_legacy_ssbd(c, opt_ssbd)` unlocked at line **657** (`panic("CPU feature mismatch: no legacy SSBD\n")` at line **660**); `core_set_legacy_ssbd()` takes `ssbd_ls_cfg[...].lock` and runs `BUG_ON(!set_legacy_ssbd(c, enable))` at line **737**; `init_amd()` calls `amd_init_ssbd(c)` at line **1066** before `amd_get_topology(c)` at line **1177**.
    - `xen/arch/x86/cpu/hygon.c`: `init_hygon()` calls `amd_init_ssbd(c)` at line **40** before `hygon_get_topology(c)` at line **80**.
  - Recipients verified verbatim via `scripts/get_maintainer.pl --no-git -f xen/arch/x86/cpu/amd.c -f xen/arch/x86/cpu/hygon.c`: `xen-devel@lists.xenproject.org`, Jan Beulich, Andrew Cooper, Roger Pau Monné, Teddy Astie.
- **B3 Emulated Run Provenance & Archival Audit (important for N6 writer):**
  - `work/XL-004/LAB.md` (tracker commit `01aab43240b3`, also in `R/XL-004/LAB.md`) and `scripts/xl004-ssbd/{run_xl004_amd_suite.py,read_lscfg.py}` preserve the verbatim decisive traces from the B3 runs on unmodified `xen44` (`4.22.0`, 3x `release` + 1x `debug` each for `EPYC` and `Dhyana,vendor=HygonGenuine`, KSM=`0`, 5,000 normal toggles passing, silent SSBD clear + `count==2` desync, `Panic on CPU 3` at `amd.c:703`, and `Xen BUG at amd.c:780` on CPU 2).
  - **Archival caveat:** Full raw `epyc-*.log`, `dhyana-*.log`, and `kvm_lscfg_core.c` files were audited on 21 Dec by `XEN-WAVE-TRIAGE-B3-REV-20261221` but were **not** mirrored into `work/XL-004/` or `R/XL-004/`. The N6 proof/report write-up MUST state honestly that the runs used emulated `EPYC` / `Dhyana,vendor=HygonGenuine` CPU models plus a VMM userspace `MSR_AMD64_LS_CFG` shim (not real Zen 1/Zen+/Hygon silicon), cite `work/XL-004/LAB.md`, and avoid broken links to unarchived raw log filenames.
- **Artifacts:** `logs/N6-facts-check.log`.

---

## N7 — `xen/sched`: `credit2` moves a polling vCPU without its `sched_urgent_count`

- **Verdict:** `VERIFIED`
- **Versions & Environment:**
  - `xen44` (`r44`, Xen `4.22.0`, `debug=y`, `gcc 14.2.0`), booted with `XEN_ARGS="credit2_runqueue=cpu"` (creating 4 per-CPU credit2 runqueues: `runqueue 0..3` on CPUs `0..3`), plus read-only diagnostic `printk` lines (`scripts/n7_apply_diag.py`) appending `urgent=%d` (`atomic_read(&per_cpu(sched_urgent_count, i))`) to `xl debug-keys r` (`xen/common/sched/core.c:3468`) and logging `N7_DIAG` in `credit2.c:migrate()` (`:2667`) when moving an `is_urgent` vCPU; zero scheduler logic modified.
  - `xenlab` VM `S348-n7`, host `boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`, dom0 `boot_id` `f34d9c94-6c49-4c00-acc9-02157bc594fe`, **host KSM = `0`**, **dom0 KSM = `0`**, `mem-merge=off`
- **Commands:**
  ```bash
  XEN_ARGS="credit2_runqueue=cpu" xenlab start S348-n7 xen44 debug
  xenlab copy S348-n7 scripts/n7_apply_diag.py /root/n7_apply_diag.py
  xenlab copy S348-n7 scripts/n7-poll /opt/xtf/tests/
  xenlab ssh S348-n7 "python3 /root/n7_apply_diag.py && make -C /usr/src/xen-4.22.0/xen O=/usr/src/xen-build/debug -j4 && cp /usr/src/xen-build/debug/xen.gz /boot/xen-4.22.0~debug.gz && make -C /opt/xtf -j4 TESTS=tests/n7-poll"
  xenlab reboot S348-n7 debug
  xenlab copy S348-n7 scripts/n7_run_inside.sh /root/n7_run_inside.sh
  xenlab ssh S348-n7 "bash /root/n7_run_inside.sh"
  ```
- **Decisive verbatim lines (`logs/N7-credit2-urgent.log`):**
  ```text
  (XEN) [    1.172645]  runqueues arrangement: cpu
  (XEN) [    1.175027] Adding cpu 0 to runqueue 0
  (XEN) [    1.176500] Adding cpu 1 to runqueue 1
  (XEN) [    1.177970] Adding cpu 2 to runqueue 2
  (XEN) [    1.179442] Adding cpu 3 to runqueue 3
  ...
  === 3. Trigger run: unpinned test-pv64-n7-poll + overloaded-runqueue load shifting ===
  [2026-12-22 13:07:54] N7_POLL_DONE port=3 rounds=80
  test-pv64-n7-poll                        SUCCESS
  --- Active domains after test exit ---
  Name                                        ID   Mem VCPUs	State	Time(s)
  Domain-0                                     0  2048     4     r-----      12.5
  --- Diagnostic N7_DIAG lines and final post-exit per-CPU sched_urgent_count ---
  (XEN) [   14.730367] N7_DIAG: credit2 migrate() moved urgent d3v0 cpu1->cpu3 (urgent_old=1 urgent_new=0)
  (XEN) [   15.806666] N7_DIAG: credit2 migrate() moved urgent d3v0 cpu3->cpu1 (urgent_old=0 urgent_new=1)
  (XEN) [   16.706366] N7_DIAG: credit2 migrate() moved urgent d3v0 cpu1->cpu2 (urgent_old=1 urgent_new=0)
  (XEN) [   18.474028] CPU[00] current=d[IDLE]v0, curr=d[IDLE]v0, prev=NULL, urgent=0
  (XEN) [   18.475297] CPU[01] current=d0v0, curr=d0v0, prev=NULL, urgent=1
  (XEN) [   18.476430] CPU[02] current=d[IDLE]v2, curr=d[IDLE]v2, prev=NULL, urgent=-1
  (XEN) [   18.477709] CPU[03] current=d[IDLE]v3, curr=d[IDLE]v3, prev=NULL, urgent=0
  ```
  After `d3` exited and was destroyed, `CPU[01]` remained permanently stuck at `sched_urgent_count = 1` and `CPU[02]` remained permanently stuck at `sched_urgent_count = -1` (both non-zero, keeping `sched_has_urgent_vcpu()` permanently true on both CPUs).
- **Normal-use checks:**
  - Initial post-boot check: `urgent=0` on CPUs 0–3.
  - Normal-use check A (`test-pv64-example`): `SUCCESS`, `urgent=0` on CPUs 0–3.
  - Normal-use check B (`test-pv64-n7-poll` pinned to CPU 1 via `cpus = "1"`, 80 polling rounds without cross-runqueue migration): exited cleanly with zero `N7_DIAG` hits and `urgent=0` on CPUs 0–3.
- **Artifacts:** `logs/N7-credit2-urgent.log`, `scripts/n7-poll/{Makefile,main.c}`, `scripts/n7_apply_diag.py`, `scripts/n7_run_inside.sh`.

---

## S8 — `libxenguest` LZ4 decoder (`stable-4.21`)

- **Verdict:** `VERIFIED`
- **Versions & Environment:**
  - Upstream `xen.git` `stable-4.21` HEAD `5304bfb1577bf2b5455e5df79938e55b12e191d6` (`tools/libs/guest/Makefile.common:46` builds `xg_dom_decompress_lz4.o` for x86 dom0 `libxenguest` outside `CONFIG_LIBXC_MINIOS`; `xg_dom_decompress_lz4.c` includes `xen/common/lz4/decompress.c` under `#ifndef __MINIOS__`; `stable-4.22` and `staging` replaced this with system `liblz4` in `38492dc098a1`)
  - Host `aws` (`xenlab`), `boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`, `gcc 13.3.0`, **KSM = `0`**
- **Commands:**
  ```bash
  git clone --depth 1 --branch stable-4.21 https://github.com/xen-project/xen.git xen-4.21
  # Compile standalone harness including unmodified xen-4.21 xg_dom_decompress_lz4.c + xen/common/lz4/decompress.c
  gcc -O1 -g -Wall -Wextra -I"$OUT/stub_inc/tools/libs/guest" scripts/s8_lz4_harness.c -o s8_plain
  ./s8_plain
  gcc -O1 -g -Wall -Wextra -fsanitize=address,undefined -fno-omit-frame-pointer \
      -I"$OUT/stub_inc/tools/libs/guest" scripts/s8_lz4_harness.c -o s8_asan_ubsan
  ASAN_OPTIONS="detect_leaks=1:malloc_fill_byte=190:max_malloc_fill_size=8192" \
  UBSAN_OPTIONS="print_stacktrace=0:halt_on_error=0" ./s8_asan_ubsan
  ```
- **Decisive verbatim lines (`logs/S8-stable-4.21-asan.log`):**
  ```text
  === S8 TEST 1: Normal-use valid LZ4 legacy kernel stream ===
  normal_valid: rc=0 out_size=64 expected=64 content_match=1 => PASS
  === S8 TEST 2A: Uninitialized dom0 heap disclosure (short decoded chunk < out_len) ===
  short_output_decode: rc=0 returned_psize=4096 decoded_actual=16 uninit_tail=4080
    output[0..15]  = 53484f52545f4b45524e454c5f313642 ("SHORT_KERNEL_16B")
    output[32..63] = 444f4d305f484541505f5345435245545f4d41524b45525f3031323334353637 ("DOM0_HEAP_SECRET_MARKER_01234567")
    secret_marker_reclaimed=1 nonzero_uninit_tail=1 => REPRODUCED_HEAP_DISCLOSURE
  === S8 TEST 2B: 12-byte archive with chunksize==0 leaks 100% of malloc(out_len) ===
  zero_chunk_decode: rc=0 returned_psize=4096 decoded_actual=0 uninit_bytes=4096
    output[32..63] = 444f4d305f484541505f5345435245545f4d41524b45525f3031323334353637 ("DOM0_HEAP_SECRET_MARKER_01234567")
    secret_marker_reclaimed=1 nonzero_uninit=1 => REPRODUCED_FULL_HEAP_DISCLOSURE
  === S8 TEST 3: offset==0 match accepted & leaks uninitialized buffer bytes (even when outp-output == out_len) ===
  zero_offset_match: rc=0 dlen=33 (exact_len=33)
    out[0..32]=58 00 00 05 80 54 41 49 5a 54 41 49 5a 5a 5a 5a 5a 5a 5a 5a 5a 5a 5a 5a 5a 54 41 49 4c 35 36 37 38
    uninit_0x5a_bytes_in_decoded_output=14 => REPRODUCED_OFFSET_ZERO
  === Unique UBSan diagnostics (deduplicated by file:line & message) ===
        2 .../xen/common/lz4/decompress.c:290:3: runtime error: member access within misaligned address 0xADDR for type 'struct U64_S', which requires 8 byte alignment
        2 .../xen/common/lz4/decompress.c:276:4: runtime error: member access within misaligned address 0xADDR for type 'struct U64_S', which requires 8 byte alignment
        2 .../xen/common/lz4/decompress.c:263:4: runtime error: member access within misaligned address 0xADDR for type 'struct U64_S', which requires 8 byte alignment
        2 .../xen/common/lz4/decompress.c:259:5: runtime error: member access within misaligned address 0xADDR for type 'struct U32_S', which requires 4 byte alignment
        2 .../xen/common/lz4/decompress.c:219:3: runtime error: member access within misaligned address 0xADDR for type 'struct U64_S', which requires 8 byte alignment
  === Any AddressSanitizer errors? ===
  NONE (0 ASan heap-buffer-overflow errors across all crafted cases + 50,000 structured sweep)
  ```
- **Precise scope & negative finding (important for `security@xenproject.org`):**
  1. **Confirmed dom0 heap disclosure (two distinct bugs):**
     - `xc_try_lz4_decode()` (`xg_dom_decompress_lz4.c:60,113-115`) returns `*psize = out_len` from uninitialized `malloc(out_len)` without checking `outp - output == out_len` (even a 12-byte `chunksize == 0` archive returns 100% uninitialized dom0 heap bytes; plain glibc reclaimed `"DOM0_HEAP_SECRET_MARKER_01234567"` verbatim, and ASan returned `0xbe` fill bytes).
     - `lz4_uncompress_unknownoutputsize()` (`decompress.c:224-227`) accepts `offset == 0` (`ref == cpy`), reading and replicating uninitialized `malloc()` buffer bytes (`14` `0x5a` bytes + wildcopy overshoot) into the decoded output even when `outp - output == out_len`.
  2. **Confirmed UBSan misaligned struct accesses** (`defs.h:43-55`, `decompress.c:219,259,263,276,290`).
  3. **Confirmed NO ASan heap-buffer-overflow in `lz4_uncompress_unknownoutputsize()`:** across all edge inputs (`*psize = 0..7`, `small_buf_4B`, `truncated_matchlen_eof`) and a 50,000-case structured LZ4 sweep with exact-size `malloc()` allocations under `-fsanitize=address,undefined`, **0 ASan heap-buffer-overflow errors occurred**. (The input-unbounded read bug lives only in boot-time/MiniOS `__init lz4_uncompress()`, not in dom0 `lz4_uncompress_unknownoutputsize()`.)
- **Normal-use check:** Valid 64-byte LZ4 legacy kernel stream decoded bit-for-bit accurately (`rc=0 out_size=64 content_match=1 => PASS`) under both plain glibc and ASan+UBSan.
- **Artifacts:** `logs/S8-stable-4.21-asan.log`, `logs/S8-asan-ubsan-full.log`, `scripts/s8_lz4_harness.c`.

---

## S4 — `vmx_vmenter_helper()` skips `INVEPT` with `vpid=0`

- **Verdict:** `VERIFIED`
- **Versions & Environment:**
  - `xen44` (`r44`, Xen `4.22.0`, unmodified `release` `debug=n` + read-only diagnostic `debug=y`; identical code confirmed on fresh `xen.git` `staging` `779c0514aa27` at `xen/arch/x86/hvm/vmx/vmx.c:4937` `if ( !cpu_has_vmx_vpid ) goto out;`)
  - `xenlab` VMs `S348-s4-vpid0` (`XEN_ARGS="vpid=0"`, dom0 `boot_id` `90da9d55-0861-4cd6-87f3-95cddd3ee08f`) and `S348-s4-vpid1` (`XEN_ARGS="vpid=1"`, dom0 `boot_id` `6add3e08-2e10-4330-a5ad-cd7650fe6510`), host `boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`, **host KSM = `0`**, **dom0 KSM = `0`**, `mem-merge=off`
- **Commands:**
  ```bash
  # Unmodified xen44 release with vpid=0 vs vpid=1 baseline
  XEN_ARGS="vpid=0" xenlab start S348-s4-vpid0 xen44 release
  xenlab copy S348-s4-vpid0 scripts/s4-vpid-invept /opt/xtf/tests/
  xenlab ssh S348-s4-vpid0 "make -C /opt/xtf -j4 TESTS=tests/s4-vpid-invept"
  xenlab xtf S348-s4-vpid0 test-hvm64-example
  xenlab xtf S348-s4-vpid0 test-hvm64-s4-vpid-invept

  # Read-only hypervisor counter check in vmx_vmenter_helper() (vpid=0 vs vpid=1)
  xenlab copy S348-s4-vpid0 scripts/s4_apply_diag.py /root/s4_apply_diag.py
  # rebuild debug, xenlab reboot S348-s4-vpid0 debug, run test-hvm64-s4-vpid-invept, read xl dmesg | grep S4_DIAG
  # repeat identically on S348-s4-vpid1 with XEN_ARGS="vpid=1"
  ```
- **Decisive verbatim lines:**
  1. **Unmodified `xen44 release` with `vpid=0` (`logs/S4-vpid0-unmodified.log`):**
     ```text
     (XEN) [    1.107592] VMX: Supported advanced features:
     (XEN) [    1.109752]  - Extended Page Tables (EPT)
     (XEN) [    1.118984] HVM: HAP page sizes: 4kB, 2MB, 1GB
     [2026-12-22 13:08:52] S4_GUEST gfn=0x11c rc_dec=1 rc_pop=1 before=0x1122334455667788 after_unmap=0x1122334455667788 after_remap=0x1122334455667788
     ```
     With `vpid=0`, after `XENMEM_decrease_reservation` (`rc_dec=1`) unmapped GFN `0x11c` from EPT and freed the backing page, the HVM64 guest executed `invlpg` and **still read the freed page (`after_unmap=0x1122334455667788`)** through the stale un-invalidated EPT translation.
  2. **Unmodified `xen44 release` baseline with `vpid=1` (`logs/S4-vpid1-baseline.log`):**
     ```text
     (XEN) [    0.461655] VMX: Supported advanced features:
     (XEN) [    0.463802]  - Extended Page Tables (EPT)
     (XEN) [    0.464530]  - Virtual-Processor Identifiers (VPID)
     [2026-12-22 13:10:03] S4_GUEST gfn=0x11c rc_dec=1 rc_pop=1 before=0x1122334455667788 after_unmap=0xffffffffffffffff after_remap=0x1122334455667788
     ```
     With `vpid=1`, `INVEPT` ran properly and reading unmapped GFN `0x11c` returned `after_unmap=0xffffffffffffffff` (EPT violation / unmapped hole). *(Note on `after_remap`: Xen's `XENMEM_populate_physmap` can re-allocate a domain's own recently freed unscrubbed page back to it, so `after_unmap` — `0x1122334455667788` vs `0xffffffffffffffff` — is the decisive guest-visible indicator.)*
  3. **Hypervisor-level `INVEPT` diagnostic counters (`logs/S4-vpid0-diag.log` vs `logs/S4-vpid1-diag.log`):**
     ```text
     # vpid=0 (exec_cnt=0, ept->invalidate stuck at 0xf on every VMENTER):
     (XEN) [   10.883218] S4_DIAG: d1 vpid=0 skipped INVEPT on cpu1 (skip_cnt=1 exec_cnt=0 ept_inv_mask=f)
     (XEN) [   10.884866] S4_DIAG: d1 vpid=0 skipped INVEPT on cpu1 (skip_cnt=2 exec_cnt=0 ept_inv_mask=f)
     (XEN) [   10.886467] S4_DIAG: d1 vpid=0 skipped INVEPT on cpu1 (skip_cnt=3 exec_cnt=0 ept_inv_mask=f)
     (XEN) [   10.888036] S4_DIAG: d1 vpid=0 skipped INVEPT on cpu1 (skip_cnt=4 exec_cnt=0 ept_inv_mask=f)
     (XEN) [   10.889601] S4_DIAG: d1 vpid=0 skipped INVEPT on cpu1 (skip_cnt=5 exec_cnt=0 ept_inv_mask=f)

     # vpid=1 (exec_cnt increments cleanly on each EPT sync, skip_cnt=0):
     (XEN) [   10.857534] S4_DIAG: d1 vpid=1 executed INVEPT inv=1 on cpu3 (exec_cnt=1 skip_cnt=0)
     (XEN) [   11.111681] S4_DIAG: d1 vpid=1 executed INVEPT inv=1 on cpu3 (exec_cnt=2 skip_cnt=0)
     (XEN) [   11.126527] S4_DIAG: d1 vpid=1 executed INVEPT inv=1 on cpu3 (exec_cnt=3 skip_cnt=0)
     ```
- **Nested-virtualization caveat:** On `xenlab`, Xen runs nested under L0 KVM, which shadows L1 EPT (`ept12`) into `ept02` and invalidates `ept02` upon L1 `INVEPT` — making the skipped `INVEPT` directly observable as a persistent stale translation across `VMCALL` on unmodified `xen44 release`. On bare-metal Intel hardware with `ENABLE_VPID=0`, Intel SDM Vol. 3 Section <public-ip> likewise states that VM entry/exit invalidates combined mappings (VPID 0000H) but does **not** invalidate guest-physical mappings (EPT paging-structure caches); only `INVEPT` invalidates guest-physical mappings.
- **Normal-use check:** `test-hvm64-example` passed (`SUCCESS`) under both `vpid=0` and `vpid=1`.
- **Artifacts:** `logs/S4-vpid0-unmodified.log`, `logs/S4-vpid0-diag.log`, `logs/S4-vpid1-baseline.log`, `logs/S4-vpid1-diag.log`, `scripts/s4-vpid-invept/{Makefile,main.c}`, `scripts/s4_apply_diag.py`.
