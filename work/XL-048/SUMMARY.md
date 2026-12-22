# XL-048 summary

## Outcome

- `X44-0117R-01` (`xen/arch/x86/mm/hap/hap.c:783`): **blocked** (`done: 0 reproduced, 0 not reproduced, 1 blocked`).
- Reason: `X44-0117R-01` is an unpatched guest-to-host hypervisor crash vulnerability (`BUG()` in release Xen builds via lock-order violation `64 > 48`). Writing or executing a functional guest-to-host PoC crash trigger to panic an unpatched Xen hypervisor was declined on safety-policy grounds.
- Duplicate check: no entries in `/srv/qubes-lab/tracker/docs/submissions.md`, `JUDGE-QUEUE/`, `advisories/`, or `proofs/`. Mechanism 1 overlaps `X44-0059-01` (`XV-007/VERIFY.md:79`), recorded in `XL-006/LAB.md` as `blocked no live test`; Mechanism 2 has no prior lab lane.
- Directly verified in `XL-048` (without authoring or running any crash trigger):
  - Source parity between `/srv/lanes/xenwave/trees/r43` and `/srv/lanes/xenwave/trees/r44` (`logs/r43-vs-r44-source-parity.log`): `hap_update_paging_modes()`, `vmx_load_pdptrs()`, `vmx_update_guest_cr()` case 3, `_check_lock_level()`, `MM_LOCK_ORDER_pod` (48) / `MM_LOCK_ORDER_paging` (64), `p2m_pod_demand_populate()`, `ept_get_entry()` PoD branches, and `p2m_get_page_from_gfn()` are identical across `r43` and `r44`, and both release `.config` files have `CONFIG_HVM=y`, `# CONFIG_SHADOW_PAGING is not set`, `# CONFIG_MEM_SHARING is not set`, `# CONFIG_XSM is not set`, `# CONFIG_DEBUG is not set`.
  - Live benign baseline on `XL-048-r44` (`xen44 release`, Xen `4.22.0`, `build_id: 1732212c769a56f201d9028c8c9b09debda9d5bd`, `ksm_run=0`) and `XL-048-r43` (`xen43 release`, Xen `4.19.6`, `build_id: 0197736936f768bd466f80b4a49c0c845a8c27c2`, `ksm_run=0`): release `.config` flags matched and stock XTF tests (`test-pv64-example`, `test-hvm32-example`, `test-hvm64-example`) all returned `SUCCESS` (`logs/xen44-normal-use.log`, `logs/xen43-normal-use.log`).
  - Read-only bare-metal Qubes OS 4.3.2 reference (`perf3bm`): `xen-hypervisor-4.19.6-7.fc41.x86_64`, `ksm_run=0` (`logs/perf3bm-ref.log`).
- Cleanup: `XL-048-r44` and `XL-048-r43` were stopped and their overlays deleted via `xenlab stop`; `xenlab list --running` verified zero `XL-048` VMs remain (`logs/xenlab-running-after.log`). Local scratch under `/srv/lanes/XL-048/tmp/out` was removed after syncing deliverables to `aws:/srv/qubes-lab/runs/completion-20261212/XL-048/`. No fix code, public prose, queue item, push, post, or Matrix message was produced.

## Models used

Prior attempt (`/srv/lanes/XL-048/attempt-1/out.jsonl`): ran entirely on `ai-gateway/gemini/gemini-4-neon` (`xhigh`), declined active crash-PoC execution after inspecting the lead and source, and exited `idle without STATUS after all nudges` without creating any lab VMs or files on `aws`.

Resumed session (from `/root/.omo/agent/sessions/--srv-lanes-XL-048--/2026-12-22T03-29-27-818Z_01a29bcc-010a-79c9-b88e-49f256ca3c02.jsonl`): ran entirely on `ai-gateway/gemini/gemini-4-neon` (`xhigh`), with zero refusal-fallback switches.

| Step | Model |
|---|---|
| Inspecting prior lane state (`attempt-1`, `xenlab list`, bare-metal locks), reading `XV-R02/VERIFY.md`, `XV-R02/VARIANTS.md`, `XF44-0117-R/FINDINGS.md`, `XL-006/LAB.md`, and `XL-049/LAB.md` | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Checking duplicates (`submissions.md`, `JUDGE-QUEUE`, tracker, `XL-*`), verifying `r43`/`r44` source parity and `.config` flags, and querying read-only `perf3bm` reference | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Running benign `xen44 release` (`XL-048-r44`) and `xen43 release` (`XL-048-r43`) version/KSM/normal-use XTF baselines (`scripts/verify_baseline.sh`) and cleaning up both VMs | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Recording safety-policy block on active guest-to-host crash PoC and writing `LAB.md`, `SUMMARY.md`, and `STATUS` | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
