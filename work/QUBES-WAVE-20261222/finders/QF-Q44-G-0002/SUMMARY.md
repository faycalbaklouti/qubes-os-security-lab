# Audit Summary: Q44-G-0002

- **Chunk:** `Q44-G-0002` (`tree r44`, `class G`, 621 lines)
- **Files:** `qubes-core-vchan-xen/vchan/io.c:1-490`, `qubes-core-vchan-xen/vchan/libvchan.h:1-80`, `qubes-core-vchan-xen/vchan/libvchan_private.h:1-51`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`reasoning=xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0002 LEDGER.tsv` -> `OK Q44-G-0002 rows=18` (exit 0)

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions/blocks:** 18
- **clean:** 10
- **lead:** 8 (`libvchan__watch_peer_death`, `libvchan__arm_death_watch`, `libvchan_write`, `libvchan_send`, `libvchan_read`, `libvchan_recv`, `libvchan_wait`, `libvchan_is_open`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`, 4 distinct leads)

### High (1)
- **LEAD Q44-G-0002-01** (`qubes-core-vchan-xen/vchan/io.c:328`, `libvchan_wait` + `libvchan_fd_for_select`): New `r44` regression (introduced by PR #48). Writing `ring->cli_live = 2` in the guest-writable vchan shared page after connection causes dom0 `qubesdb-daemon` (and `qrexec-client`) to enter an infinite 10-second `poll(vchan_fd)` loop ignoring `death_xs` and `SIGTERM` whenever `@releaseDomain` fires on Xen < 4.22 (Xen 4.19 default). Calling default-allowed `qubes.FeaturesRequest` or `qubes.NotifyTools` (or any routine `qubesd` QubesDB operation) then blocks `qubesd`'s single-threaded `asyncio` loop permanently, freezing Qubes administration system-wide.

### Medium (1)
- **LEAD Q44-G-0002-02** (`qubes-core-vchan-xen/vchan/io.c:155`, `libvchan__arm_death_watch` & `io.c:469`, `libvchan_is_open`): New. Both functions check `libxenvchan_is_open(ctrl->xenvchan) == 2` without checking `ctrl->xenvchan->is_server` and trust peer-writable `ring->srv_live`/`cli_live`. Deterministically and without a race prevents arming `@releaseDomain` across all five blocking functions (`r44`), and bypasses `EVTCHNSTAT_interdomain` disconnect checks (`r43` and `r44`), hiding peer teardown and risking a circular grant-unmap deadlock in unprivileged peer domains (`VaultVM`, `sys-gui`, `sys-audio`).

### Low (2)
- **LEAD Q44-G-0002-03** (`qubes-core-vchan-xen/vchan/io.c:110`, `libvchan__watch_peer_death`): New `r44` bug. Conflates `libvchan__domctl_alive() == 0` (peer already dead/dying during init) with `-1` (unprivileged domain), leaving `ctrl->death_xs = NULL` and `ctrl->peer_dead = false` so subsequent blocking calls hang forever on an already-dead peer.
- **LEAD Q44-G-0002-04** (`qubes-core-vchan-xen/vchan/io.c:240,267,284,310`, `libvchan_{write,send,read,recv}`): Known/tracker-documented (`QubesOS__qubes-core-vchan-xen__48-blocking-toctou`), still unfixed in `r44`. Shared-memory double-fetch TOCTOU on `wr_cons`/`rd_prod` sends blocking `libxenvchan_*()` into its internal `libxenvchan_wait()`, bypassing `@releaseDomain` and leaving a `(null)` zombie domain in `xl list`.
