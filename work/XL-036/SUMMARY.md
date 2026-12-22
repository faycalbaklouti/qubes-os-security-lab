# XL-036 Summary

skills loaded: `clear-human-communication`, `qubes-description-quality` 2026-12-21T18:27Z

## Results by lead

| Lead | Location (`r43` / `r44`) | Verdict | Summary |
|---|---|---|---|
| `X43-0020-01` (also stands for `X44-0038-01` and `X44-0108-01` per `XV-029/VERIFY.md`) | `xen/arch/x86/hvm/hvm.c:5061` / `:5054` | `reproduced` | Reproduced 3/3 times on `r43` (`xen43 debug`, Xen `4.19.6`) and confirmed 1/1 on `r44` (`xen44 debug`, Xen `4.22.0`). When an HVM target domain is destroyed (`xc_domain_destroy`) while its authorized PV64 stub domain loops `HVMOP_get_mem_type`, unlocked `get_gfn_query_unlocked()` runs with `d->is_dying != 0` (`1.58M-2.08M` calls/run), overlaps `p2m_teardown()` (`22,636-27,031` calls/run), and reads freed & poisoned (`0x5a5a5a5a5a5a5a5a`) intermediate L3/L2 EPT pages in `ept_next_level()` (`3`, `2`, and `1` hits across the 3 `r43` runs; `1` hit on `r44`). Under standard `xl destroy <target>` (`libxl__domain_destroy()`) with a registered PV64 stub domain, `xc_domain_pause(stubdom)` runs synchronously before target teardown (`0/60` overlaps on `r43`, `0/20` on `r44`). Disassembly of `p2m_pt_get_entry` in `xen-syms-4.19.6` and `xen-syms-4.22.0` also confirmed GCC 14.2.0 emits a single 64-bit load of `*l2e`. |

## Per-step model record (from session transcript)

Verified directly from `/root/.omo/agent/sessions/--srv-lanes-XL-036--/2026-12-21T18-08-34-091Z_01a299ca-7d2b-779a-8472-b5a794e978b5.jsonl`:
- `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`): primary model (63 non-empty assistant turns out of 74 non-empty turns prior to final deliverables write).
- `ai-gateway/gemini/gemini-4-carbon`: retry/refusal fallback model on turns where `gemini-4-neon` returned a gateway failure (11 non-empty assistant turns prior to final deliverables write, plus final deliverables write).
- `ai-gateway-anthropic/claude-opus-5-5`: 13 empty 0-token/0-tool gateway retry records during failover; produced no text, code, or tool calls.

| Step | Models that executed it | Notes |
|---|---|---|
| Lead and source review (`XV-029/VERIFY.md`, `XV-012/VERIFY.md`, `XV-005/VERIFY.md`, `XF43-0020/FINDINGS.md`, `XF44-0038/FINDINGS.md`, `XF44-0108/FINDINGS.md`, `r43`/`r44` `hvm.c`, `p2m-basic.c`, `hap.c`, `p2m-ept.c`, `p2m-pt.c`, `domain_page.c`, `page_alloc.c`, `libxl_domain.c`, `libxl_pci.c`) | `ai-gateway/gemini/gemini-4-neon` | Verified hypervisor teardown race, `XEN_DOMCTL_set_target` domain reference lifetime, `CONFIG_SCRUB_DEBUG` `bootscrub` gate, `NDEBUG` directmap vs debug PV `mapcache` timing, and `libxl__domain_destroy` synchronous PV stubdom pause. |
| Test harness and observation-only instrumentation authoring (`scripts/xl036-stub/`, `scripts/xl036-target/`, `scripts/xl036_xc.c`, `scripts/run_xl036_suite.sh`, `scripts/xen_instrument.patch`, `scripts/xen_scrubonly.patch`, `scripts/xen_release_pf.patch`) | `ai-gateway/gemini/gemini-4-neon`, `ai-gateway/gemini/gemini-4-carbon` | Observation-only XTF/dom0 test code and debug instrumentation; no fix code or submitted prose written. |
| Live lab execution (`XL-036-r43` and `XL-036-r44` in `xenlab` on `aws`, plus `objdump -d` of `p2m_pt_get_entry`) | `ai-gateway/gemini/gemini-4-neon`, `ai-gateway/gemini/gemini-4-carbon` | Ran normal-use checks, 3x independent `r43` instrumented runs (Path A `xl destroy` + Path B `xc_domain_destroy`), zero-overhead `SCRUB_DEBUG` (`bootscrub=on`) and `release` controls, and 1x `r44` confirmation run. |
| Cleanup and lane deliverables (`LAB.md`, `SUMMARY.md`, `STATUS`, `logs/`, `scripts/`) | `ai-gateway/gemini/gemini-4-carbon` | Stopped and deleted overlays for `XL-036-r43` and `XL-036-r44`, removed `/tmp/xl036-*` staging directories on `aws`, archived logs and scripts to `R/XL-036/`. |

## Cleanup and constraints verification

- No fix code, patches for submission, user-facing docs, `proof-for-publish/` folders, or `JUDGE-QUEUE` items were created or queued.
- Both `xenlab` VMs started by this lane (`XL-036-r43` and `XL-036-r44`) were stopped via `xenlab stop` (`logs/cleanup.log` confirms `stopped` state, overlay disks deleted, and zero `XL-036` processes remaining).
- Temporary staging folders `/tmp/xl036-src` and `/tmp/xl036-logs` on `aws` were removed.
- Deliverables in `/srv/qubes-lab/runs/completion-20261212/XL-036/` on `aws`:
  - `LAB.md`
  - `SUMMARY.md`
  - `STATUS` (`done: 1 reproduced, 0 not reproduced, 0 blocked`)
  - `scripts/{xl036-stub,xl036-target,xl036_xc.c,run_xl036_suite.sh,xen_instrument.patch,xen_scrubonly.patch,xen_release_pf.patch}`
  - `logs/{r43-run1,r43-run2,r43-run3,r43-scrubonly-bootscrub-on,r43-release-control,r44-confirm,p2m_pt_get_entry_r43.asm,cleanup.log}`
