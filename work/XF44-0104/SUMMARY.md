# Summary — Lane XF44-0104 (Chunk X44-0104)

Chunk: `X44-0104` | Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | Class: `G`
Files reviewed: `xen/common/event_channel.h:1-83`, `xen/common/event_fifo.c:1-722` (805 lines, 33 functions).

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 33 |
| clean | 28 |
| lead | 2 |
| unreachable | 0 |
| not-built | 3 |

Gate verification: `python3 /srv/lanes/xenwave/ledger_check.py X44-0104 LEDGER.tsv` -> `OK X44-0104 rows=33`.

## Leads by Confidence

1. **`X44-0104-01` — `xen/common/event_fifo.c:74` (`evtchn_fifo_word_from_port`)**
   - Summary: `array_index_nospec(port / EVTCHN_FIFO_EVENT_WORDS_PER_PAGE, d->evtchn_fifo->num_evtchns)` passes the channel count (up to `131072`) instead of the page count (`num_evtchns / 1024`, max `128`) as the nospec bound for `event_array[128]`.
   - Ratings: `defect: high` (confirmed fixed upstream post-4.22.0 in commit `3a6cb6aae4`; still present in both `r44` and `r43`); `trigger under Qubes defaults: low` (callers pass `evtchn->port < d->valid_evtchns <= 131072` or `q->tail`, and `libxl` defaults `max_evtchn_port = 1023`, keeping `port / 1024 == 0` under Qubes defaults).
2. **`X44-0104-02` — `xen/common/event_fifo.c:685` (`add_page_to_event_array`, with `setup_ports:565` and `evtchn_fifo_clear_pending:326`)**
   - Summary: `evtchn->pending` is never cleared to `false` anywhere in Xen, `setup_ports()` copies guest-writable `shared_info->evtchn_pending` bits without checking `evtchn_usable()`, and `add_page_to_event_array()` calls `evtchn_fifo_set_pending()` directly without checking `evtchn_usable()`, queuing `ECS_FREE` or `xen_consumer != 0` ports onto the guest's FIFO control block and re-triggering stale pending flags across `EVTCHNOP_close` / `EVTCHNOP_reset` cycles.
   - Ratings: `defect: medium` (unfixed in `r44`, `r43`, and upstream HEAD `119f9b8f47`; guest-local state corruption / spurious events only, no host crash or isolation break); `trigger under Qubes defaults: high` (directly triggerable by any unprivileged PVH, HVM, PV64 stubdom, or driver domain).

## `scope.tsv` Reachability Check

- Class `G` is accurate for both `xen/common/event_channel.h` and `xen/common/event_fifo.c`: every qube type under Qubes OS defaults (PVH AppVM, HVM qube, PV64 stub domain, driver domain) can enable and exercise the FIFO event channel ABI via `do_event_channel_op()`.
- Minor precision notes on `scope.tsv`'s reachability text (`event channel hypercalls and the 2-level and FIFO ABIs, used by every qube`):
  - `xen/common/event_fifo.c` implements only the FIFO ABI (not the 2-level ABI, which is in `xen/common/event_2l.c`, nor the hypercall dispatcher in `xen/common/event_channel.c`).
  - `evtchn_port_print_state()` (`event_channel.h:39-43`) and `evtchn_fifo_print_state()` (`event_fifo.c:395-408`) are reachable only via Xen debug key `'e'` (dom0 / serial console, not directly guest-triggerable, though they read guest event words when dom0 invokes `'e'`).
  - The three `!CONFIG_EVTCHN_FIFO` inline stubs in `xen/common/event_channel.h:59-70` are not built because `CONFIG_EVTCHN_FIFO` defaults to `y` (`xen/common/Kconfig:46-48`).

## Deliverables

- `LEDGER.tsv` (33 functions, verified with `ledger_check.py`)
- `LEDGER.times` (sequential UTC timestamps per function as reviewed)
- `CHECKLIST.md` (bug classes a-l)
- `FINDINGS.md` (2 leads: `X44-0104-01`, `X44-0104-02`)
- `SUMMARY.md`
- `STATUS`

## Model Record (from session transcript)

- Source audit, XSA history check, bug-class pass, duplicate/variant checks, and lane notes (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No submitted patches or user-facing prose were written.
