# Summary — Chunk X43-0072 (`tools/libs/light/libxl_dom_suspend.c:1-830`, `r43`)

## Counts

- **Chunk:** `X43-0072` (`r43`, class `G`, `tools/libs/light/libxl_dom_suspend.c:1-830`)
- **Total functions audited:** 30
  - `clean`: 22
  - `lead`: 5 (`libxl__domain_suspend_init_inner`, `libxl__domain_suspend_dispose`, `domain_suspend_common_wait_guest_evtchn`, `domain_suspend_common_pvcontrol_suspending`, `libxl__dm_resume`)
  - `unreachable`: 3 (`libxl__domain_resume_device_model_deprecated`, `libxl__domain_resume_deprecated`, `dm_resume_xswatch_cb`)
  - `not-built`: 0
- **Total leads in `FINDINGS.md`:** 6 (2 distinct defects in `domain_suspend_common_pvcontrol_suspending`; 1 each in the other 4 `lead` functions)
- **Ledger gate (`ledger_check.py`):** `OK X43-0072 rows=30` (30 sequential timestamps recorded in `LEDGER.times`)

## Leads by Confidence (`defect` / `trigger under Qubes defaults`)

| Lead ID | Location (`r43`) | Summary | Defect | Trigger (Qubes defaults) | Duplicate / `r44` status |
|---|---|---|---|---|---|
| `X43-0072-01` | `tools/libs/light/libxl_dom_suspend.c:706` (`libxl__dm_resume`) | Reads `libxl__domain_resume`-private `dmrs->suspend_cancel` (`0` on `libxl__domain_unpause`) and invokes slow PV64 `xc_domain_resume_any` (`xg_resume.c:200-213`), giving a compromised PV64 stubdomain an unchecked 64-bit `p2m` OOB read back into stubdom RAM or `libvirtd` `SIGSEGV` | high | medium | **New** (not in `XF44-0226` or tracker; `xg_resume.c` excluded from `xenwave`); present in `r44` (`:662`) |
| `X43-0072-02` | `tools/libs/light/libxl_dom_suspend.c:313` (`domain_suspend_common_wait_guest_evtchn`) | Immediately re-arms and unmasks `guest_evtchn` inside `evtchn_fd_callback`'s unbounded `for (;;)` loop under `CTX_LOCK`; guest/stubdom `EVTCHNOP_send` spam starves 60s timeout and permanently hangs `libvirtd`/`xl` | high | high | Also in `work/XF44-0226` (`X44-0226-02`); present in `r44` (`:306`) |
| `X43-0072-03` | `tools/libs/light/libxl_dom_suspend.c:356` (`domain_suspend_common_pvcontrol_suspending`) | Timeout cancel transaction overwrites `rc` with `0` on commit success before `goto err;`, reporting suspend success (`rc = 0`) while guest/stubdom stays running | high | high | Also in `work/XF44-0226` (`X44-0226-01`); present in `r44` (`:349`) |
| `X43-0072-05` | `tools/libs/light/libxl_dom_suspend.c:118` (`libxl__domain_suspend_dispose`) | Omits `xc_suspend_evtchn_release`, leaking `guest_evtchn_lockfd` and bound `CTX->xce` port on every `libxl_domain_suspend_only`, `do_domain_soft_reset`, stubdom init failure, and `dm_dsps` save (incomplete XSA-368 fix) | high | high | Also in `work/XF44-0226` (`X44-0226-04`); present in `r44` (`:118`) |
| `X43-0072-06` | `tools/libs/light/libxl_dom_suspend.c:48` (`libxl__domain_suspend_init_inner`) | Parses guest/stubdom-writable `device/suspend/event-channel` via `atoi` with hard `ERROR_FAIL` instead of fallback, and synchronously drains shared `CTX->xce` via `xc_await_suspend`, losing other domains' pending suspend events | medium | high | Also in `work/XF44-0226` (`X44-0226-05`); present in `r44` (`:48`) |
| `X43-0072-04` | `tools/libs/light/libxl_dom_suspend.c:342` (`domain_suspend_common_pvcontrol_suspending`) | Unbounded synchronous XenStore transaction `EAGAIN` retry loop under `CTX_LOCK` on guest-writable `control/shutdown` with monotonic `ao->gc` allocation | medium | medium | Also in `work/XF44-0226` (`X44-0226-03`); present in `r44` (`:335`) |

## Model Record (from session transcript)

- **Source audit, per-function ledger, bug-class checklist, variant/duplicate search, and lead documentation:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; all assistant turns in `PI_SESSION_FILE`, no refusal fallbacks). No submitted patches or user-facing prose were written in this source-audit lane.
