# Summary — XF43-0073 (`X43-0073`, `tools/libs/light/libxl_domain.c:1-1459`, tree `r43`)

## Ledger Counts
- **Chunk:** `X43-0073` (`r43`, class `G`, `tools/libs/light/libxl_domain.c:1-1459`, Qubes patches `0614`, `0615`, `0616`, `1202`)
- **Total functions:** 52
- **clean:** 43
- **lead:** 4 functions (`libxl__domain_pvcontrol`, `libxl_domain_shutdown`, `libxl_domain_reboot`, `dm_destroy_cb`) representing 3 distinct leads
- **unreachable:** 5 (`libxl_domain_preserve`, `libxl_domain_remus_start`, `remus_failover_cb`, `libxl__domain_unpause_deprecated`, `libxl__domain_pvcontrol_read`)
- **not-built:** 0
- **Gate check:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0073 LEDGER.tsv` -> `OK X43-0073 rows=52`

## Leads by Confidence

1. **`X43-0073-01` — `tools/libs/light/libxl_domain.c:790` (`libxl__domain_pvcontrol`)** — `defect: medium`, `trigger under Qubes defaults: medium`
   - Qubes patches `0615` and `0616` (`r43`; `0613` and `0614` in `r44`; commits `603f65d7afe1` and `498696c3f846` in `QubesOS/xen` `dev-qubes`) wrap guest-writable `/local/domain/<domid>/control/feature-<cmd>` and `/local/domain/<domid>/control/shutdown` inside an unbounded `EAGAIN` XenStore transaction retry loop while holding `CTX_LOCK` (from `AO_CREATE`) and leaking 4 `ao->gc` allocations per retry (`libxl__ptr_add` O(N^2) linear scan + unbounded heap growth / `abort()` on exhaustion). Reachable from any default PVH AppVM or HVM qube on shutdown (`xl shutdown -F`), suspend (`libvirtd` `libxl_domain_suspend_only`), or reboot; sustained infinite livelock is constrained by default C `xenstored` Write Rate Limiting (`WRL_DBURST=10`, `WRL_GBURST=1000`, `WRL_RATE=200`). Same issue as `r44` lead `XF44-0227-01`; no public submission yet.
2. **`X43-0073-02` — `tools/libs/light/libxl_domain.c:851` (`libxl_domain_shutdown` and `libxl_domain_reboot`)** — `defect: high`, `trigger under Qubes defaults: low`
   - Both functions allocate `libxl__xswait_state *pvcontrol` with `GCNEW(pvcontrol)` (`libxl_domain.c:851, 866`) without calling `libxl__xswait_init(pvcontrol)`, leaving `pvcontrol->watch_ev.slotnum == 0` (instead of `-1`) and `path == NULL`. On any error in `libxl__xswait_start()`, `libxl__xswait_stop()` -> `libxl__ev_xswatch_deregister()` treats slot `0` as active and calls `xs_unwatch(CTX->xsh, NULL, token)` (`strlen(NULL)` SIGSEGV at `tools/libs/store/xs.c:1185`) before corrupting `CTX->watch_slots[0]` and decrementing `CTX->nwatches`. Present in `r43`, `r44`, and newest upstream `QubesOS/xen` (commit `b183e180bce9`); not filed by `XF44-0227` (only noted out-of-chunk in `XF44-0213/CHECKLIST.md:39`). Not directly triggerable by an unprivileged guest because triggering requires a dom0 timer or `xs_watch()` failure.
3. **`X43-0073-03` — `tools/libs/light/libxl_domain.c:1330` (`dm_destroy_cb`)** — `defect: medium`, `trigger under Qubes defaults: low`
   - Teardown of a Linux stub domain sends `SIGHUP` as root to the raw PID stored in `/local/domain/<dm_domid>/image/qmp-proxy-pid` via `libxl__kill_xs_path()` (`libxl_aoutils.c:630-659`) with no UID isolation or process-identity check. A compromised Linux stub domain can force the detached `vchan-socket-proxy` to exit early (`tools/vchan/vchan-socket-proxy.c:371-374, 552-559`) while the HVM qube continues running, leaving a stale PID that later signals any unrelated dom0 process reusing that PID on teardown. Present in `r43`, `r44`, and newest upstream `QubesOS/xen` (commit `83c845033dc8`). Same issue as `r44` lead `XF44-0227-02`; practical exploitation requires dom0 PID wraparound.

## Scope Note Verification
- `scope.tsv` classifies `tools/libs/light/libxl_domain.c` as class `G` ("libxl reads xenstore nodes a guest (its own `/local/domain/<id>/` tree), a stub domain (`device-model/<id>/`) or a driver-domain backend (`sys-net`, `sys-usb`) can write, or QMP replies").
- Verified against lines 1–1459: accurate for guest- and stubdom-writable `/local/domain/<id>/control/*` XenStore nodes (`libxl__domain_pvcontrol`, `pvcontrol_cb`) plus `@releaseDomain` / `SCHEDOP_shutdown` `shutdown_reason` (`domain_death_xswatch_callback`, `libxl__xcinfo2xlinfo`), and indirect stubdom vchan exit feeding stale `qmp-proxy-pid` (`dm_destroy_cb`). Note that lines 1–1459 do not directly read `device-model/<id>/` or parse QMP replies (those live in `libxl_pci.c`, `libxl_dom_suspend.c`, `libxl_qmp.c`, and lines 1460+ of `libxl_domain.c`).

## Model Record (from session transcript)
- **Full chunk review, ledger authoring, bug-class sweep, duplicate/r44/variant verification, and deliverable writing:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns; no refusal fallback triggered).
