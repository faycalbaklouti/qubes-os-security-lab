# ENTRY-XEN-20261217 — Summary

Audited the Xen hypervisor, in-Xen HVM emulation, and dom0 XenStore reader entry points reachable by untrusted HVM/PVH qubes and PV64 device-model stubdomains under Qubes OS defaults on R4.3 (`4.19.6-9`, `qubes-vmm-xen` `release4.3` `60777e8`) and R4.4 (`4.22.0-1`, `qubes-vmm-xen` `main` `9b0525d` and `QubesOS/xen` `dev-qubes` `119f9b8f47`). Every inventory row now has a line-by-line review verdict from either an earlier audit lane or this lane. No critical, high, or medium guest-to-hypervisor or guest-to-dom0 memory-corruption bugs were found in the newly audited surfaces. Three concrete findings (one low-impact R4.4 cross-qube metadata regression, one live-proven R4.3 passthrough-HVM cache-flush performance DoS already fixed in R4.4, and one upstream R4.4/`staging` dom0-only `xenstored` NULL-deref crash) and one downgraded lead are documented in `FINDINGS.md` for `ENTRY-XEN-20261217-ver`.

## Counts

| Metric | Count | Breakdown |
|---|---:|---|
| Total inventory rows (`INVENTORY.md`) | 75 | 73 entry-point rows (37 hypercall/sub-op, 24 in-Xen HVM emulation/MSR/CPUID/traps, 12 XenStore/dom0-reader) + 2 R4.3-vs-R4.4 patch-queue comparison rows |
| Already reviewed by earlier lanes | 36 | 34 entry-point rows + 2 patch-queue rows (with verified lane + file citations; 8 also re-checked here for R4.4 or config edge cases) |
| Newly reviewed line by line in this lane | 36 | 33 clean + 1 lead downgraded to code note (`LEAD-01`) + 2 rows yielding 3 findings (`FINDING-01`, `FINDING-02`, `FINDING-03`) |
| Verified not reachable / not built | 3 | 2 not reachable (`vPCI`, `backend/pci/*`) + 1 unbuilt (`kexec_op`/`tmem_op`/`argo_op`) |
| Unreviewed rows remaining | 0 | Every row has a verified verdict |
| Findings | 3 | `FINDING-02` (`[sec:low]`, R4.4), `FINDING-01` (`[bug:low]`, R4.3), `FINDING-03` (`[bug:low]`, R4.4 / upstream `staging`, dom0-only) |
| Leads (open / downgraded) | 0 / 1 | `LEAD-01` (`task_switch_load_seg` retry loop) downgraded to code note after bare-metal test showed no stall beyond host scheduling noise |

## Findings Overview (Ranked, see `FINDINGS.md`)

1. **`FINDING-02` (`[sec:low]`, R4.4 only — source-bound ASan/UBSan test on unmodified R4.3 vs R4.4 `tools/xenstored`)**: Upstream commit `258263a4fb` (`tools/xenstored/core.c:2331-2348`) makes `@releaseDomain` readable to `DOMID_ANY` while `XENSTORE_SERVER_FEATURE_WATCHDEPTH` is on by default (`domain.c:46-48`). Any unprivileged R4.4 qube registering `XS_WATCH("@releaseDomain", tok, "1")` receives real-time `"@releaseDomain/<domid>"` events whenever any unrelated qube shuts down or is destroyed (0 events on R4.3). Exposes cross-qube lifecycle timing and sequential domids (Qubes Patch 1011); no qube names or guest data.
2. **`FINDING-01` (`[bug:low]`, R4.3 only — live bare-metal Qubes OS 4.3.2 on `perf3bm`, KSM off)**: `xen/arch/x86/hvm/mtrr.c:779-787` (`memory_type_changed()`) runs `flush_all(FLUSH_CACHE)` (all-pCPU `WBINVD` IPI) on every effective MTRR MSR write from a passthrough HVM (`sys-net`, `sys-usb`) even when VT-d `iommu_snoop` is active. Live bare-metal run with an I/O-port grant (`cache_flush_permitted == true`) cut concurrent dom0 8 MiB `cachebench` throughput from `695.2` to `333.4` passes/100 ms (`min 174`), while control stayed flat (`720.6 -> 727.5`). Availability/performance interference only; already fixed in R4.4 (Xen 4.22) by `50bbacacb8`/`3125ca0da2`/`2d779cabdd`.
3. **`FINDING-03` (`[bug:low]`, R4.4 & upstream `staging` `bc0508cfb9` — source-bound ASan/UBSan test on unmodified R4.4 `tools/xenstored`)**: `domain_alloc_permrefs()` (`tools/xenstored/domain.c:1784`) dereferences `conn->domain->features` without checking `conn->domain != NULL` when `domid == DOMID_ANY` (`32757`). Any dom0 Unix-socket client sending `XS_SET_PERMS` with `DOMID_ANY` immediately crashes `xenstored` with `SIGSEGV`. Dom0-only trigger (guests always have `conn->domain != NULL`); non-security reliability bug.
4. **`LEAD-01` (downgraded to code note, `[bug:low]` — live bare-metal Qubes OS 4.3.2 on `perf3bm`, KSM off)**: `task_switch_load_seg()` (`xen/arch/x86/hvm/hvm.c:2918-2973`) loops on accessed-bit `cmpxchg` without `X86EMUL_RETRY` preemption, unlike `protmode_load_seg()`. Live 3-writer race on 4 pCPUs roughly doubled average switch latency (`9,254 -> 19,408` cycles) but worst-case tails (`2.3–2.5 ms`) stayed below control scheduling tails (`10.3–12.0M` cycles). Long stall not reproduced.

## Deliverables & Evidence Files (`R/ENTRY-XEN-20261217/`)

- `INVENTORY.md` — 75-row coverage matrix across hypercalls, in-Xen HVM emulation, guest-writable XenStore readers, and R4.3/R4.4 patch queues.
- `FINDINGS.md` — ranked findings, four security grounds, evidence tiers, duplicate checks, and latent/known notes.
- `SUMMARY.md` — this summary, counts, and per-step model attribution.
- `NOTES.md` and `reviews.md` — loaded-skills log (`qubes-code-quality`, `qubes-description-quality`, repo guides `xen`, `qubes-vmm-xen`) and full line-by-line review notes (R1–R26).
- `logs/perf3bm/` — verbatim bare-metal XTF and `cachebench` logs (`e2e-entryxen-tsrace-*.log`, `e2e-entryxen-mtrr-*.log`, `cachebench-{nopt,pt}.txt`).
- `logs/xs-r43-releaseDomain.log`, `logs/xs-r44-releaseDomain.log`, `logs/xs-r44-domid-any-segv.log` — verbatim source-bound ASan/UBSan `xenstored` test logs.
- `logs/{kconfig-r43.txt,kconfig-r44.txt,xsm-dummy-hooks-r43.tsv,track01-entries.txt,evgrep.json,evgrep2.json,evgrep2.txt,apply-r43.log,apply-r44.log,xen.xml.main}` — baseline configuration, XSM hook table, and evidence-mapping outputs.
- `scripts/xtf/exp-entryxen-{tsrace,mtrr}/`, `scripts/run/`, `scripts/xs-test/`, `scripts/{apply_queue.py,evgrep.py,evgrep2.py}` — all harnesses, configs, and extraction scripts.
- `STATUS` — written last.

Nothing was queued in `JUDGE-QUEUE/items/` and no `proof-for-publish/` folder was created (per brief, `ENTRY-XEN-20261217-ver` verifies first; per Gemini standing rules, no fix code or user-facing prose was written during the refusal-fallback segment).

## Model Record (From Session Transcript `out.jsonl`)

| Step | Model | Scope / Notes |
|---|---|---|
| Setup, skill loading, R4.3/R4.4 source tree assembly, Kconfig/XSM/hypercall extraction, earlier-lane evidence mapping | `anthropic/claude-opus-5-5` | 170 assistant turns; writer gate chose Opus 5.5 (Fable unavailable at start). |
| Line-by-line source reviews R1–R20 (HVM `domain.c`, `hvm.c`, `intercept.c`, `io.c`, `mtrr.c`, `domctl.c` `ioport_mapping`, `msr.c`, `cpuid.c`, `traps.c` Xen leaves, `xstate.c`, `vpt.c`, `vpic.c`, `emul-i8254.c`, `hpet.c`, `viridian/*`, `sched/core.c`, `kernel.c`, `x86/domain.c`, `emulate.c`, `stdvga.c`) | `anthropic/claude-opus-5-5` | Identified `FINDING-01` (`mtrr.c`) and `LEAD-01` (`task_switch_load_seg`), plus XSA-510 and latent notes. |
| Bare-metal `perf3bm` XTF & `cachebench` tests (`LEAD-01`, `FINDING-01`) and duplicate searches for both | `anthropic/claude-opus-5-5` | Live runs on `perf3bm` (KSM off, `xen-hypervisor-4.19.6-7`); downgraded `LEAD-01`, proved `FINDING-01`. Declined with provider refusal/error after turn 170 (`2026-12-17T20:30Z`). |
| Remaining line-by-line reviews R21–R26 (`common_vcpu_op`, `XENMEM_remove_from_physmap`/`access_op`, `compat_multicall`, `mmuext_op` HVM gate, `hvm_physdev_op`/`physdev.c` HVM sub-ops, `XEN_DOMCTL_memory_mapping` & R4.4 domctl XSM audit, `qubesd`/`qmemman`/`libxl`/`libvchan`/`xenconsoled` XenStore readers, R4.3->R4.4 `tools/xenstored` & `tools/console` diffs) | `ai-gateway/gemini/gemini-4-neon` (xhigh, refusal fallback) | Identified `FINDING-02` and `FINDING-03` in R4.4 `tools/xenstored`. |
| Source-bound ASan/UBSan harness build & run on unmodified R4.3 & R4.4 `tools/xenstored`, duplicate searches (`FINDING-02`, `FINDING-03`), internal lane deliverables (`INVENTORY.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`), and `perf3bm` lab cleanup | `ai-gateway/gemini/gemini-4-neon` (xhigh, refusal fallback) | No fix code, patches, or user-facing/submitted prose written. |

**Cross-family note for `ENTRY-XEN-20261217-ver`**: Because both Anthropic (`claude-opus-5-5`) and Google (`gemini-4-neon`) produced findings in this lane, independent verification requires a non-Anthropic model for `FINDING-01`/`LEAD-01` and a non-Google model (Claude or GPT) for `FINDING-02`/`FINDING-03`.

## Lab Cleanup

- All `e2e-entryxen-*` XTF domains on `perf3bm` were destroyed immediately after each run (`xl list` verified clean).
- Removed `/root/e2e/ENTRY-XEN-20261217` on `perf3bm` and verified zero leftover files or processes. No private nested lab was started on `aws3`/`aws4`/`e2e1`.
