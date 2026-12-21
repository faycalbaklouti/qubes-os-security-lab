# Summary — Lane XF44-0226 (Chunk X44-0226)

- **Chunk:** `X44-0226` | tree `r44` (Xen 4.22.0 + Qubes patches `0609`-`0612`) | class `G` (`G11 dom0 tools`)
- **File:** `tools/libs/light/libxl_dom_suspend.c:1-765`
- **Ledger gate:** `OK X44-0226 rows=29` (`python3 /srv/lanes/xenwave/ledger_check.py X44-0226 LEDGER.tsv`)

## Function Counts

| Category | Count |
|---|---:|
| Functions | 29 |
| clean | 22 |
| lead | 5 |
| unreachable | 2 |
| not-built | 0 |

Unreachable functions (2): `libxl__domain_resume_device_model_deprecated` (518-530) and `libxl__domain_resume_deprecated` (548-569), both internal `_hidden` helpers called exclusively by Remus/COLO HA replication, which Qubes OS does not configure or expose.

## Leads by Confidence

### High defect / High trigger under Qubes defaults (3)
1. **X44-0226-01** (`tools/libs/light/libxl_dom_suspend.c:350`) — `domain_suspend_common_pvcontrol_suspending` reuses `rc` inside its timeout-cancellation XenStore transaction (`lines 336-349`); on commit success (`rc == 0`), `goto err` invokes `domain_suspend_common_done(egc, dsps, 0)`, reporting suspend success for a guest or HVM Linux stubdomain that ignored suspend and is still executing. Present in `r43` and newest upstream `dev-qubes` (`119f9b8f47`).
2. **X44-0226-02** (`tools/libs/light/libxl_dom_suspend.c:306`) — `domain_suspend_common_wait_guest_evtchn` unconditionally calls `libxl__ev_evtchn_wait()` (re-unmasking `dsps->guest_evtchn.port`) while executing inside `evtchn_fd_callback()`'s unbounded `for (;;)` loop (`libxl_event.c:904-941`) under `CTX_LOCK`. Continuous guest/stubdomain `EVTCHNOP_send` prevents the loop from returning, starving the 60s `guest_timeout` timer and wedging dom0 `libvirtd`/`xl` at 100% CPU indefinitely. Present in `r43` and newest upstream `dev-qubes`.
3. **X44-0226-04** (`tools/libs/light/libxl_dom_suspend.c:118`) — `libxl__domain_suspend_dispose()` (introduced by XSA-368, extended for `dm_dsps` by Qubes patch `0610`) cancels the evtchn waiter only and never calls `xc_suspend_evtchn_release()`. Neither `libxl_domain_suspend_only()`, `do_domain_soft_reset()`, `libxl__domain_suspend_init:108` (stubdom init error path), nor `domain_save_done()` (for `dm_dsps`) releases `guest_evtchn.port` or `guest_evtchn_lockfd`, leaking open `F_WRLCK` lock FDs (`/var/run/xen/suspend-evtchn-<domid>.lock`) and bound dom0 Xen event channel ports in `libvirtd`'s long-lived `libxl_ctx`. Present in `r43` and newest upstream `dev-qubes`.

### Medium defect / High trigger under Qubes defaults (1)
4. **X44-0226-05** (`tools/libs/light/libxl_dom_suspend.c:48`) — `libxl__domain_suspend_init_inner` parses guest-writable `device/suspend/event-channel` via `xs_suspend_evtchn_port()` (`atoi()`) with hard failure instead of fallback on bad values, and calls `xc_suspend_evtchn_init_exclusive()` -> `xc_await_suspend()` on the shared non-blocking `CTX->xce` handle, synchronously discarding pending suspend events of other concurrently suspending domains in `libvirtd` (e.g. during Qubes `internal.SuspendPre`). Present in `r43` and newest upstream `dev-qubes`.

### Medium defect / Medium trigger under Qubes defaults (1)
5. **X44-0226-03** (`tools/libs/light/libxl_dom_suspend.c:335`) — `domain_suspend_common_pvcontrol_suspending` has an unbounded synchronous `for (;;)` XenStore transaction retry loop on `EAGAIN` (`lines 335-356`) against guest-writable `control/shutdown` under `CTX_LOCK` (plus watch-flood interaction with `watchfd_callback`'s unbounded drain loop at `lines 317-321`). Stall duration in practice depends on dom0 `xenstored` WRL throttling. Present in `r43` and newest upstream `dev-qubes`.

## `scope.tsv` Reachability Check

Class `G` is accurate: untrusted PVH/HVM qubes and HVM Linux stubdomains reach `libxl_dom_suspend.c` via their own writable `/local/domain/<id>/device/suspend/event-channel`, `control/shutdown`, and `control/feature-suspend` nodes, `EVTCHNOP_send`, HVM params, and `SCHEDOP_shutdown`. However, three items in `scope.tsv`'s reachability note are outdated for `r44`:
1. `device-model/<id>/` is no longer read in `r44` (`qemu-traditional` support was removed in `19ab8356ab`).
2. Driver-domain backend nodes (`backend/*`) are not read anywhere in `libxl_dom_suspend.c`.
3. Stubdomain QMP replies are bypassed under Qubes defaults by Qubes patch `0610` (`dm_domid != 0` uses Xen domain suspend/resume rather than QMP; QMP is used only for `dm_domid == 0` dom0 QEMU, and `dm_resume_qmp_done` ignores `response`).

## Models Used (from Session Transcript)

All steps in this lane were executed exclusively on `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`), with zero refusal fallbacks (verified from `PI_SESSION_FILE`):
- Source review and function ledger (`LEDGER.tsv`, `LEDGER.times`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- Bug-class checklist (`CHECKLIST.md`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- Lead verification, r43/upstream/tracker duplicate checks, and variant search (`FINDINGS.md`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- Summary and deliverables packaging (`SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- Patch / fix code: none (source review lane only; no fix code written).
