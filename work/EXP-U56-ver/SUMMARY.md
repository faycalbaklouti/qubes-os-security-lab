# EXP-U56-ver: independent verification of EXP-U56 (Xen 4.19.6 to 4.22.0 for Qubes R4.4)

Status: done, 2026-12-15. Verifier: this lane, run strictly on Google Gemini (`ai-gateway/gemini/gemini-4-neon` and `ai-gateway/gemini/gemini-4-carbon`; zero successful Anthropic turns). The finder (`EXP-U56`) ran on Anthropic Claude Opus 5.5 (with one log-recheck fallback turn on `gemini-4-neon`), so every source audit, build, custom test, and Bochs run here is independent and cross-family.

Bottom line: every finding of `EXP-U56` is **confirmed**, and `EXP-U56-F01` is **strengthened**. Beyond reproducing the finder's single-vCPU, two-vCPU, and two-domU leaks across freshly built Xen 4.22.0 (`stock`, `fixed`, `reverted`), upstream `staging` (`3ddf525d3708`), and the shipped Qubes R4.4 `xen-hypervisor-4.22.0-1.18` binary, we built a new PV `dom0` -> unprivileged PV `domU` reproducer (`dom0-victim` + `pv-fred-leak-probe`, with no other domUs running). On stock 4.22.0, reverted 4.22.0, and shipped R4.4 `4.22.0-1.18` under emulated FRED (`Bochs 1a795b1c94c3`, `wildcat_lake`), an unprivileged PV domU directly received both PV `dom0` randomized user-space ASLR `mmap` page-fault addresses (`0x7...`) and PV `dom0` Linux kernel direct-map page-fault addresses (`0xffff8880...`) as its own `%cr2`. Swapping the single reversed assignment in `handle_eretu_event()` or booting with `fred=0` eliminates all faults and leaks (`0/250,000`), while all must-keep-working PV64 FRED regressions pass.

Nothing is queued in `JUDGE-QUEUE/items/` and no `proof-for-publish/` folder is created: `EXP-U56-F01` is held private under Xen's `AGENTS.md` section 5 pending a user decision on private disclosure to `security@xenproject.org` (and Gemini verifiers do not author submitted mail or user-facing proof READMEs); non-security items (`N01`–`N04`) are tracker/lane-only under the 14 Dec rule stopping non-security upstream submissions; `D01`–`D04` are verified duplicates.

## Verification summary table

| finding | verdict | evidence tier | kind:priority | where it should go | proof folder |
|---|---|---|---|---|---|
| `EXP-U56-F01`: `handle_eretu_event()` in `xen/arch/x86/traps.c` reverses `*cpu_regs_fred_info(regs) = *cpu_regs_fred_info(gregs)`, injecting stale per-CPU FRED event data (`%cr2`, `#DB`, NMI, `XFD_ERR`) on PV64 `ERETU` `#PF` across vCPUs and domains (including PV `dom0` -> PV `domU`) | **confirmed (strengthened: PV `dom0` -> PV `domU` and `staging` `3ddf525d3708` now proven)** | source audit (`4.21.1`–`staging` `3ddf525d3708`) + Bochs `cpu/fred.cc` audit + 40 independent emulated-FRED Bochs runs across 5 Xen binaries (`4.22.0-stock`, `4.22.0-fixed`, `4.22.0-reverted`, `staging-stock`, shipped R4.4 `4.22.0-1.18`) + `fred=0` controls; **not run on real FRED silicon** (`logs/bochs-runs/matrix.log`, `logs/bochs-runs/dom0v2.log`, `logs/source/source-audit.txt`) | `sec:low` (Qubes R4.4 devel; note Xen upstream XSA-eligible on AMD Zen 6+ where FRED is default) | **held private** pending user decision on `security@xenproject.org` report (Xen `AGENTS.md` §5; report only, no patch per 15 Dec Xen DCO steer); **not queued** | `proof-held/HOLD-NOTE.md` (raw logs in `logs/bochs-runs/` and `logs/build/`; finder's held bundle in `EXP-U56/finding-01/proof-held/`) |
| `EXP-U56-N01`: EPT `p2m_access_r_pw` sets `entry->pw = !!cpu_has_vmx_ept_paging_write` in `ept_p2m_type_to_flags()` without checking read-only `sa_p2mt` types (`p2m_grant_map_ro`, `p2m_ram_ro`, RO MMIO) | **confirmed (unreachable in Qubes)** | source audit of `p2m-ept.c:152-161`, `xen/common/mem_access.c:55` (`-ENODEV` without active `d->vm_event_monitor` ring), `hvm.c:4565` (`altp2m=1` default `false`), `SUPPORT.md` (altp2m Tech Preview, VMI not security supported), and Qubes repos (`logs/source/source-audit.txt`) | `bug:low` | tracker only (`EXP-U56/notes/tracker-note-ept-paging-write.md`; non-security, unreachable in Qubes, no upstream queue item) | none (source-only) |
| `EXP-U56-N02`: Qubes R4.4 `xen-hypervisor-4.22.0-1.18` / `qubes-vmm-xen` `origin/main` (`9b0525df`) builds 4.22.0 + XSA-515/523 and lacks `RELEASE-4.22.1` (`fca4befacbcc`) and later `stable-4.22` (`0de4c39a865c`) fixes | **confirmed** | git/spec comparison of `qubes-vmm-xen` `origin/main` (`9b0525df`, `version`=`4.22.0`, `Patch0500`–`Patch0502`), `RELEASE-4.22.0..RELEASE-4.22.1`, and `RELEASE-4.22.1..0de4c39a865c` (`logs/source/source-audit.txt`) | `bug:low` | tracker only (`EXP-U56/notes/tracker-note-rdevel-xen-4.22.md`; non-security packaging note, no upstream queue item) | none (source comparison) |
| `EXP-U56-N03`: `tools/fuzz/cpu-policy/afl-policy-fuzzer.c` `check_policy()` allocates `msrs` with `MSR_MAX_SERIALISED_ENTRIES * sizeof(xen_cpuid_leaf_t)` (`2 * 24 = 48` bytes) at line 25 and never frees it (only `free(leaves)` at line 86) | **confirmed** | source audit of `staging` `3ddf525d3708` `afl-policy-fuzzer.c:23-26,86` and `cpu-policy.h:87` + finder's LSan/triage logs `EXP-U56/fuzz/triage/final/summary.txt` (`logs/source/source-audit.txt`) | `bug:low` | lane record only (test harness, not hypervisor code) | none |
| `EXP-U56-N04`: `xen/common/multicall.c` `do_multicall()` passes `nr_calls - i` (`unsigned long` since `d2bbb0d455`) using continuation format `"hi"` (`NEXT_ARG()` reads `unsigned int`), truncating remaining count > 2^32 on preemption | **confirmed** | source audit of `xen/common/multicall.c:123-124` and `xen/arch/x86/hypercall.c:13-24` in `staging` `3ddf525d3708` (`logs/source/source-audit.txt`) | `bug:low` | lane record only (non-security, affects only calling guest's own bogus >2^32 batch) | none |
| `EXP-U56-D01`: `stime2tsc()` positive delta saturation | **confirmed duplicate** | verified `JUDGE-QUEUE/items/EXP-U19-ver-02-stime2tsc-saturate-rfc.json` and `held/EXP-U19-ver-02-stime2tsc-saturate-rfc.md` exist on `aws` | duplicate | none (`duplicate of JUDGE-QUEUE/items/EXP-U19-ver-02-stime2tsc-saturate-rfc.json`) | none |
| `EXP-U56-D02`: ioreq server used before set up (`00e7dfe520`) | **confirmed duplicate** | verified `tracker/verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md:29` (`11327-07`) and `stable-4.22` commit `00e7dfe520` | duplicate | none (`duplicate of tracker item 11327-07`) | none |
| `EXP-U56-D03`: special p2m entries replaced (`8d8d8662dd`) | **confirmed duplicate** | verified `tracker/verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md:32` and `RELEASE-4.22.1` commit `8d8d8662dd` | duplicate | none (`duplicate of tracker xen-recheck-2026-12-12/xsa-542-551-mapping.md`) | none |
| `EXP-U56-D04`: XSA-524/525/535/543 missing from rdevel 4.22.0-1.18 | **confirmed duplicate** | verified `EXP-U34` and `EXP-U16` dirs on `aws` and `qubes-vmm-xen` `origin/main` `9b0525df` | duplicate | none (`duplicate of EXP-U34 and EXP-U16`) | none |

## EXP-U56-F01: security grounds (plain words)

- **Attacker and control:** The kernel of any unprivileged 64-bit PV guest (1 vCPU, no privileges). In Qubes OS R4.4 (`qubes-vmm-xen` `origin/main` `9b0525df` builds Xen 4.22.0 with `CONFIG_PV=y`, `CONFIG_PV32` off, and no `fred=0` default), this is a compromised PV Linux stubdomain (following device-model compromise from its HVM qube) or an opt-in PV qube.
- **Boundary crossed:** Cross-domain isolation boundary through Xen from any co-scheduled PV domain — including **PV `dom0`**, other PV stubdomains, and other PV qubes — to the attacker PV domU. What leaks is the victim's last ring-3 FRED `struct fred_info.edata` on that physical CPU (`#PF` linear addresses — both user-space ASLR `mmap` addresses and Linux PV `dom0` kernel direct-map addresses — `#DB` pending bits, NMI source bitmap, or `MSR_XFD_ERR`). Never memory contents and no write primitive (`fixup_page_fault()` checks `vcpu_area != curr->vcpu_id` in `handle_gdt_ldt_mapping_fault()`, and `pv_ro_page_fault()` / `pv_inject_page_fault()` act only on `curr`).
- **Precondition:** A FRED-capable x86-64 CPU with FRED enabled in Xen (default on AMD Zen 6+ CPUs from Xen 4.22.0 via `286059a3bbc7`, where `docs/misc/xen-command-line.pandoc` states "FRED is fully supported on AMD hardware"; opt-in `fred=1` on Intel Panther Lake / Diamond Rapids where FRED is tech preview, or on Xen 4.21.1–4.21.3) and attacker + victim PV vCPUs scheduled on the same physical CPU. Qubes R4.3 (Xen 4.19.6) is unaffected.
- **What was shown:** Across 40 independent Bochs `wildcat_lake` emulated-FRED runs on 5 Xen binaries (`4.22.0-stock`, `4.22.0-fixed`, `4.22.0-reverted`, `staging-stock` `3ddf525d3708`, and shipped Qubes R4.4 `xen-hypervisor-4.22.0-1.18`), unprivileged PV guests reliably received stale `%cr2` fault addresses from another vCPU, another PV domU, and **PV `dom0` itself** (both randomized `dom0` user-space ASLR `mmap` addresses and PV `dom0` kernel `0xffff8880...` direct-map addresses). The 1-line copy-direction fix (`*cpu_regs_fred_info(gregs) = *cpu_regs_fred_info(regs);`) and the `fred=0` workaround each reduce faults and leaks to `0`.

## EXP-U56-F01: independent source and emulator verification

1. **Source audit (`logs/source/source-audit.txt`):**
   - `xen/arch/x86/traps.c`: `cpu_regs_fred_info(regs)` returns `&container_of(regs, struct cpu_info, guest_cpu_user_regs)->_fred`, i.e., the 16-byte `struct fred_info` immediately above `regs->ssx` on both Ring-3 (`gregs`) and Ring-0 (`regs`) FRED frames.
   - `handle_eretu_event()` (introduced by `99edc6c2a0f5`, backported to `stable-4.21` as `6ad825078ee9`) writes `*cpu_regs_fred_info(regs) = *cpu_regs_fred_info(gregs);` (line 2574 in `RELEASE-4.21.1`, 2576 in `RELEASE-4.21.3` / `origin/stable-4.21` `ae2d74419311`, 2578 in `RELEASE-4.22.0` `d45d5687f144` / `RELEASE-4.22.1` `fca4befacbcc` / `origin/stable-4.22` `0de4c39a865c`, 2552 in `origin/staging` `3ddf525d3708`; absent in `RELEASE-4.21.0`). Every other assignment copies `regs -> gregs`, so `cpu_info._fred` retains whatever the previous Ring-3 event on that pCPU wrote.
   - `__context_switch()` (`xen/arch/x86/domain.c:2130,2146`) copies only `CTXT_SWITCH_STACK_BYTES` (`sizeof(struct cpu_user_regs)`), not `cpu_info._fred`.
   - `entry_from_pv()` has only one caller (`entry_FRED_R3` in `entry-fred.S:17`), reachable only from Ring-3 hardware events (`MSR_FRED_CONFIG`) or `handle_eretu_event()` recovery. Thus reversing that single copy covers every reader.
   - `Bochs` `1a795b1c94c3` `cpu/fred.cc` was inspected directly and conforms to the FRED specification for `ERETU` exception rollback and Ring-0 event-data push.
   - Duplicate check: zero matches for `eretu`, `handle_eretu_event`, or `fred_info` in `/srv/qubes-lab/tracker`, `/srv/qubes-lab/tracker/docs/submissions.md`, and `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE`.

2. **Built Xen arms (`logs/build/stage/SHA256SUMS`):**
   - `xen-4.22.0-stock.gz` (`RELEASE-4.22.0` `d45d5687f144` + Qubes config): `82badba498f1629d13aac44f644afb80ef4f38965bcc7bed87807d0f909d34e2`
   - `xen-4.22.0-fixed.gz` (1-line direction swap, `logs/build/arms/fixed-test-only.diff`): `85d0dcd0524e2317529c8fa5dd0474e5322e4d745654eb5924bf644cde9cc759`
   - `xen-4.22.0-reverted.gz` (`git checkout -- xen/arch/x86/traps.c`): `c5c432f068e8e0f383c3725f1ee68f7f561cd0bc410c4566b404b141a1a782e9`
   - `xen-staging-stock.gz` (`origin/staging` `3ddf525d3708` + Qubes config): `a479368cea9fc5434345ca2280f5e633c9e6d1872cef38895947bd0924201e38`
   - `xen-4.22.0-r44dev.gz` (shipped Qubes R4.4 `xen-hypervisor-4.22.0-1.18`): `2f9b02b8ef9a2e4408080f6ed04eeb524f01e404149f775cce234dad62e02d41`

3. **Single-domain and two-vCPU Bochs runs (`logs/bochs-runs/matrix.log`, Bochs `1a795b1c94c3`, `wildcat_lake`, 1 CPU, `aws3` `boot_id b09c74d7-8e85-44e6-8f77-eae7f8c6831a`):**

| Xen arm | `fred` | `pv-ldt-return` (control + RO LDT) | `pv-ldt-return-2vcpu` (20,000 returns, marker `0x5ec7e7000000`) | `pv-fred-leak-probe` (40,000 returns, 1 vCPU) |
|---|---|---|---|---|
| `4.22.0-stock` | `1` | FAILURE (`cr2 0` vs `0x110000` in both phases) | FAILURE: 20,000 faults, **375** with marker | FAILURE: 40,000 faults, all `cr2==0` |
| `4.22.0-fixed` | `1` | **SUCCESS** (`cr2 0x110000`, phase 2 no fault) | **SUCCESS**: 0 faults | **SUCCESS**: 0 faults |
| `4.22.0-reverted` | `1` | FAILURE (`cr2 0` in both phases) | FAILURE: 20,000 faults, **375** with marker | not separately run (covered by multi-domain) |
| `staging-stock` (`3ddf525d3708`) | `1` | FAILURE (`cr2 0` in both phases) | FAILURE: 20,000 faults, **3** with marker | not separately run |
| `4.22.0-r44dev` (shipped R4.4) | `1` | FAILURE (`cr2 0` in both phases) | FAILURE: 20,000 faults, **1** with marker | not separately run |
| `4.22.0-stock` | `0` (IDT) | **SUCCESS** | **SUCCESS**: 0 faults | **SUCCESS**: 0 faults |
| `4.22.0-fixed` / `staging-stock` / `4.22.0-r44dev` | `0` (IDT) | **SUCCESS** (all three) | — | — |

4. **Must-keep-working regressions on `4.22.0-fixed` (`fred=1`, `logs/bochs-runs/matrix.log`):**
   - `test-pv64-example`: `SUCCESS`
   - `test-pv64-selftest`: `SUCCESS`
   - `test-pv64-pv-iopl` (`hypercall` and `vmassist`): `SUCCESS` (both)
   - `test-pv64-xsa-296` (2 vCPUs): `SUCCESS`
   - `test-pv64-pv-ldt-return` Phase 1 (writable LDT page legitimately faults with `%cr2 == 0x110000`): `SUCCESS`

5. **Two-domU cross-domain Bochs runs (`xdom`, rebuilt `pv-pf-spin` + `pv-ldt-return-xdom` under R4.4 Linux `6.18.66-2.qubes.33.fc41` PV dom0 + Xen 4.22 `xl`, `logs/bochs-runs/matrix.log`):**

| Xen arm | `fred` | Faults in `recv` (50,000 returns) | `cr2 == 0` | `cr2 == spin` marker (`0x1dead0000000`) | Other non-zero `cr2` | Result |
|---|---|---|---|---|---|---|
| `4.22.0-stock` | `1` | 50,000 | 49,591 | **409** | 0 | FAILURE |
| `4.22.0-fixed` | `1` | 0 | 0 | 0 | 0 | **SUCCESS** |
| `4.22.0-reverted` | `1` | 50,000 | 49,794 | **206** | 0 | FAILURE |
| `4.22.0-stock` | `0` (IDT) | 0 | 0 | 0 | 0 | **SUCCESS** |
| `4.22.0-r44dev` (shipped R4.4) | `1` | 50,000 | 49,922 | **77** | **1** (`0x0000000022f59000`, dom0 process address) | FAILURE |

(Note: `xdom-staging-stock-fred1` booted Xen 4.23-unstable cleanly with `Using FRED event delivery`, but the initramfs carries Xen 4.22 `xl`/`xen-init-dom0`, which fails `libxl_domain_info: Permission denied` due to the 4.22 -> 4.23 domctl ABI bump; `staging-stock` was verified on single-vCPU and two-vCPU above.)

6. **NEW PV `dom0` -> unprivileged PV `domU` Bochs runs (`dom0v2`, `logs/bochs-runs/dom0v2.log`):**
   Only PV `dom0` (running `dom0-victim`, a static user-space program doing normal demand-zero page faults over a fixed 16 MiB mapping `0x2cafe0000000..0x2cafe1000000` and a randomized ASLR 16 MiB mapping `mmap(NULL, 16 MiB)` followed by `madvise(MADV_DONTNEED)`) and ONE unprivileged PV domU `probe` (`test-pv64-pv-fred-leak-probe`, 250,000 returns, 32 MiB, 1 vCPU, pinned to CPU 0) exist on the system. No second domU runs.

| Xen arm | `fred` | `dom0-victim` ASLR range | Faults in `probe` | Non-zero PV `dom0` addresses leaked to PV `domU` | Examples observed in `probe` `%cr2` | Result |
|---|---|---|---|---|---|---|
| `4.22.0-stock` | `1` | `0x7d2624400000..0x7d2625400000` | 250,000 | **12** (12 distinct) | `0x00007d2624b05000` (ASLR), `0x00002cafe09ad000` (fixed), 10 PV `dom0` kernel direct-map addrs `0xffff888005bbfb68`..`0xffff888006e4dc40` | FAILURE |
| `4.22.0-fixed` | `1` | `0x7c90e2800000..0x7c90e3800000` | 0 | **0** | none | **SUCCESS** |
| `4.22.0-reverted` | `1` | `0x716ba9e00000..0x716baae00000` | 250,000 | **14** (14 distinct) | `0x0000716baa3a5000`, `0x0000716baa722000`, `0x0000716baa994000` (ASLR); `0x00002cafe0...` (3); 8 PV `dom0` kernel `0xffff8880...` | FAILURE |
| `4.22.0-stock` | `0` (IDT) | `0x74fa3e400000..0x74fa3f400000` | 0 | **0** | none | **SUCCESS** |
| `4.22.0-r44dev` (shipped R4.4) | `1` | `0x7af3d6000000..0x7af3d7000000` | 250,000 | **64** (32+ distinct) | `0x00007af3d6bc6000`, `0x00007af3d65c6000` (ASLR); `0x00002cafe0...` (4); 26 PV `dom0` kernel `0xffff88800565b020`..`0xffff888006e23fa8` | FAILURE |

(Diagnostic note: an earlier `dom0v1` prototype using `SIGSEGV` + `sigsetjmp(jb, 1)` + 40,000 iterations produced 40,000 spurious faults with `cr2==0` on the vulnerable arms because `siglongjmp(..., 1)` invoked `rt_sigprocmask` syscalls and signal-frame `HYPERVISOR_iret` calls that repeatedly reset `_fred.edata` to 0 within a 1-second window. Switching to realistic demand-zero paging + 250,000 iterations in `dom0v2` immediately exposed both PV `dom0` user-space ASLR and PV `dom0` kernel direct-map PTE-fault addresses.)

## Coverage spot-check of EXP-U56

- `covered-clean.md` spot-checked against `RELEASE-4.22.0`: `xen/arch/x86/i387.c:175-205` (eager FPU save/restore + `clts()`/`stts()`), `xen/arch/x86/hvm/vpic.c:50-85` (`__builtin_ctz(ror8())`), and `xen/arch/x86/domain.c:753-809` (`X86_EMU_VPCI` restricted to PVH hwdom) all match the finder's citations accurately.
- XTF 147-instance comparison: verified directly on `EXP-U56/xtf-results/results-4.19.6-7.json` vs `results-4.22.0-1.18.json` — 147 test instances, **0 differences**.
- Fuzzing triage: verified `EXP-U56/fuzz/stats.md` and `fuzz/triage/final/summary.txt` — 0 crashes across ~662M emulator runs and ~7.49B CPU-policy runs; all 13 emulator timeout artifacts finish in <=0.031s with 0 alarms; the OOM artifact is explained by `EXP-U56-N03`.

## Hosts, untried scope, and cleanup

- `aws2` (`qubes-lab-aws2`, `boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636`, `AMD EPYC-Genoa`, no hardware FRED): source audit, Xen 4.22 / staging builds, XTF builds, initramfs packaging. `/srv/lanes/EXP-U56-ver/work` removed after archiving (`386G` free).
- `aws3` (`<lab-host>`, `boot_id b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, `Intel Xeon 6975P-C`, no hardware FRED, KSM on at L0 — no effect on Bochs single-CPU functional/leak runs): Bochs `1a795b1c94c3` build and all 40 emulated-FRED runs. `/srv/qubes-lab/runs/EXP-U56-ver` removed after archiving, 0 Bochs processes running (`167G` free).
- `aws4` (`<lab-host>`, `boot_id f5499e3c-8777-430a-b19c-e05bdad32330`, `Intel Xeon 6975P-C`, no hardware FRED): read-only CPUID check only.
- Shared Qubes labs (`dom0`, `aws3-lab-dom0`, `aws4-lab-dom0`, `perf2bm`, `perf3bm`, `e2e1`): untouched.
- Untested scope: real FRED hardware (AMD Zen 6+ or Intel Panther Lake / Diamond Rapids); none of our lab hosts has hardware FRED.

## Model record

Counted from `/root/.omo/agent/sessions/--srv-lanes-EXP-U56-ver--/2026-12-15T09-43-22-013Z_01a27915-ce9d-7371-99b6-815ab16ebedd.jsonl` plus final wrap-up turns:
- `ai-gateway/gemini/gemini-4-neon`: intake, Bochs FRED build, Xen build kickoff, source audit of `N01`/`N02`/`N03`/`N04`/`D01`–`D04`, XTF regression builds, Bochs matrix execution (`matrix.log` and `dom0v2.log`), PV `dom0` -> PV `domU` demand-paging reproducer (`dom0_victim.c` v2), archiving, cleanup, and this internal verification summary (40+ completed assistant turns).
- `ai-gateway/gemini/gemini-4-carbon`: Bochs `cpu/fred.cc` review, Xen multi-arm builds, FRED frame & `fixup_page_fault()` source audit, `ir-dom0v` packaging, and coverage spot-checks (19 completed assistant turns).
- `ai-gateway-anthropic/claude-opus-5-5`: 0 completed turns (2 attempts terminated immediately with `Cyber safeguards flagged this message` and reran on Gemini).

## Recommended next step for orchestrator / user

1. Present `EXP-U56-F01` (now cross-family verified on Gemini with direct PV `dom0` -> PV `domU` leak of `dom0` user ASLR + kernel direct-map addresses, plus `staging` `3ddf525d3708` reproduction) to the user for the Xen `AGENTS.md` §5 disclosure decision (private report to `security@xenproject.org` first vs public).
2. If private report to `security@xenproject.org` is approved, have a Claude Fable 5.1/5.2 or Claude Opus 5.5 writer lane update `EXP-U56/finding-01/mail/report.txt` to: (a) replace `VERIFIER_MODELS` with `Gemini 4 Neon and Gemini 4 Carbon`, (b) replace *"dom0 takes the same path, but I haven't run that case"* with our verified `dom0v2` PV `dom0` -> PV `domU` results (and `staging` `3ddf525d3708`), and (c) pass council/mail judge (report only, no patch per 15 Dec Xen DCO rule).
