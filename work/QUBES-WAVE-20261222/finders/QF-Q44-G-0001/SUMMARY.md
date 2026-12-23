# Audit Summary: Q44-G-0001

- **Chunk**: `Q44-G-0001` (`r44`, class `G`, `qubes-core-vchan-xen/vchan/init.c:1-286`)
- **Model**: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger Gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0001 LEDGER.tsv` -> `OK Q44-G-0001 rows=5` (exit `0`)

## Function Verdict Counts
- **Total functions**: `5`
- **clean**: `3` (`parse_domid`, `libvchan_server_init`, `libvchan_client_init_async`)
- **lead**: `2` (`libvchan_client_init_async_finish`, `libvchan_client_init`)
- **unreachable**: `0`
- **not-built**: `0`

## Leads Grouped by Confidence

### High
- None

### Medium
- **LEAD Q44-G-0001-01** (`qubes-core-vchan-xen/vchan/init.c:241`, **new**, `r44`-only regression/gap in PR #48): Peer death (`XEN_DOMINF_dying` / `ESRCH`) between `libxenvchan_client_init()` (`init.c:235`) and `libvchan__watch_peer_death()` (`init.c:241`, `io.c:110`) causes `libvchan__domctl_alive() != 1` to conflate dead (`0`) with unprivileged (`-1`), leaving `ctrl->death_xs == NULL` and `ctrl->peer_dead == false` and returning `0`. Immediate blocking `libvchan_recv()` in dom0 `qrexec-daemon` (`qrexec-daemon.c:410, 1646` -> `handle_agent_hello` -> `qrexec-daemon.c:241`) bypasses the death watch (`io.c:308`) and hangs permanently in `libxenvchan_wait()`, pinning a zombie `(null)` domain (reliability / per-VM DoS, non-QSB).

### Low
- **LEAD Q44-G-0001-02** (`qubes-core-vchan-xen/vchan/init.c:278`, **known in tracker** via `11327b-qubes-core-vchan-xen-init-cleanup-{main,r43}.patch` / `ADV:31` / `qubes-issues#11327`, still unfixed in `r44` and `r43`): `libvchan_client_init()` returns `NULL` without calling `libvchan_close(ctrl)` when `libvchan_client_init_async_finish()` fails (`connect_ret < 0`), leaking `ctrl`, `ctrl->xc_handle`, `ctrl->xs` (socket FD, watches, and reader thread if failure occurs before `init.c:227`), and `ctrl->xs_path`. Low security impact in Qubes OS defaults because all current Qubes callers exit immediately on `NULL` return.
