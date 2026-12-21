# Summary — XF44-0341 (`X44-0341`, `xen/arch/x86/smpboot.c:1-1493`)

## Scope and counts
- **Chunk:** `X44-0341` | tree `r44` (Xen 4.22.0-1) | original class `BOOT` | `xen/arch/x86/smpboot.c:1-1493` (1,493 lines)
- **Functions reviewed:** 30 / 30 (all `built=yes`)
- **LEDGER.tsv verdicts:**
  - `unreachable`: 26 (22 dom0-only `D0`, 4 boot-only `BOOT`)
  - `lead`: 4 (`assign_stub_page`, `init_stubs`, `cpu_smpboot_free`, `cpu_smpboot_alloc` — covering 3 distinct dom0-only `code-note` memory-safety defects)
  - `clean`: 0
  - `not-built`: 0
- **Class changes (`CLASS.md`):** 25 total (`25` moved `BOOT -> D0`, `0` moved to `G`, `5` remain `BOOT`). No untrusted HVM/PVH qube, PV64 stub domain, or driver domain can reach any function in this file under Qubes OS defaults.
- **Leads (`FINDINGS.md`):** 3 `code-note` leads (0 security leads):
  1. `X44-0341-01` (`xen/arch/x86/smpboot.c:690`, also `:651,662,675,679,1018`) — `code-note` (dom0 only): `init_stubs()` allocates `stubs[]` with `num_present_cpus()` instead of `nr_cpu_ids`, causing heap OOB reads/writes and arbitrary physical page RX mappings in `assign_stub_page()` and `cpu_smpboot_free()` when dom0 hot-adds and onlines a CPU (`defect: high`, `trigger under Qubes defaults: low`, confidence `high`; unfixed in `r44` and upstream `4.23-unstable` `119f9b8f47`, not in `r43`).
  2. `X44-0341-02` (`xen/arch/x86/smpboot.c:988`) — `code-note` (dom0 only): `cpu_smpboot_free()` passes `socket_cpumask[socket]` to `cpumask_empty()` without a NULL check, crashing Xen on failed bringup of a CPU whose non-BSP socket was emptied and freed while parked or S3-suspended (`defect: high`, `trigger under Qubes defaults: low`, confidence `high`; unfixed in `r43`, `r44`, and upstream `4.23-unstable` `119f9b8f47`).
  3. `X44-0341-03` (`xen/arch/x86/smpboot.c:1134`) — `code-note` (dom0 only): `cpu_smpboot_alloc()` error path unconditionally calls `cpu_smpboot_free(cpu, true)` instead of respecting `park_offline_cpus`, freeing live `stack_base[cpu]`, GDT, IDT, and per-CPU cpumasks of a still-parked CPU (`defect: high`, `trigger under Qubes defaults: low`, confidence `high`; unfixed in `r43`, `r44`, and upstream `4.23-unstable` `119f9b8f47`).

## Verification
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0341 LEDGER.tsv`: `OK X44-0341 rows=30` (exit 0).
- Checked `FINDINGS.md` lead headers against `wave_status.py` `LEAD_RE`.
- No code patches, PoCs, lab runs, Matrix posts, or external submissions were produced (source review only).

## Model record (from session transcript)
- **Transcript file:** `/root/.omo/agent/sessions/--srv-lanes-XF44-0341--/2026-12-21T07-34-15-749Z_01a29785-c3c5-7b86-8586-4a2c2143971c.jsonl`
- **Model used for all steps:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; zero refusal fallbacks).

| Step | Model |
|---|---|
| Class check & caller tracing | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Exhaustive 30-function source review | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Upstream `4.23-unstable`, `r43`, XSA, tracker duplicate & variant checks | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Writing `LEDGER.tsv`, `LEDGER.times`, `FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, `STATUS` | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
