# Summary — XF44-0227 (`X44-0227`)

- **Chunk:** `X44-0227` | tree `r44` | class `G` | `tools/libs/light/libxl_domain.c:1-1461` (1,461 lines)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0227 LEDGER.tsv` -> `OK X44-0227 rows=52`

## Function Verdict Counts

| Category | Count |
|---|---:|
| Total functions | 52 |
| `clean` | 50 |
| `lead` | 2 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **Medium defect / Low trigger under Qubes defaults (2 leads):**
  1. `LEAD X44-0227-01` — `tools/libs/light/libxl_domain.c:792` (`libxl__domain_pvcontrol`): Qubes patches `0613`+`0614` (also r43 `0615`+`0616` and `dev-qubes` HEAD) wrap guest-writable `control/feature-<cmd>` read and `control/shutdown` write+`xs_set_permissions` inside an unbounded `EAGAIN` retry loop while holding `CTX_LOCK` and allocating 4 GC-tracked heap buffers per retry (`O(k^2)` linear scan in `libxl__ptr_add`). Triggerability of a sustained hang under Qubes defaults is rated `low` because C `xenstored` WRL (`WRL_DBURST=10`, `WRL_RATE=200/ndoms`) throttles guest writes once credit is depleted; needs a lab measurement. Variant found in upstream `tools/libs/light/libxl_dom_suspend.c:335-356` (`domain_suspend_common_pvcontrol_suspending`).
  2. `LEAD X44-0227-02` — `tools/libs/light/libxl_domain.c:1332` (`dm_destroy_cb`): Linux stubdom teardown kills dom0 `vchan-socket-proxy` solely by stored xenstore PID (`/local/domain/<dm_domid>/image/qmp-proxy-pid`) via `libxl__kill_xs_path` (`kill(pid, SIGHUP)`) with no process-identity or UID check, even though a compromised Linux stubdom can cause `vchan-socket-proxy` to exit early (`vchan-socket-proxy.c:108-111,287-289,371-374,555-559`). Triggerability under Qubes defaults is rated `low` because exploiting PID reuse requires dom0 PID wraparound (default `pid_max` is typically 4,194,304). Also notes the parallel-destroy race where guest `devices_destroy_cb` deleting `/libxl/<target_domid>` before stubdom `dm_destroy_cb` runs skips `qmp-proxy` teardown and QMP socket cleanup.

## Scope & Reachability Note Assessment (`scope.tsv`)

- `scope.tsv` describes `libxl_domain.c` as reading xenstore nodes writable by guests, stub domains, or driver-domain backends, or QMP replies.
- In lines 1–1461 specifically: guest-writable xenstore nodes are accessed in the `pvcontrol` functions (`756-890`), guest-influenced `xc_domaininfo_t` fields are processed in `libxl__xcinfo2xlinfo` / `libxl_list_domain` / `libxl_domain_info` / `domain_death_xswatch_callback`, and Linux stubdom teardown kills `qmp-proxy` in `dm_destroy_cb` (`1316-1342`). No driver-domain backend xenstore reads or QMP JSON parsing occur in lines 1–1461 (those are in lines >1461 and other `libxl_*.c` files).

## Non-Security / Dom0-Only Defects Noted in Ledger (Not Queued as Leads)

- `libxl__domain_rename:48`: passes `old_name` (which may be `NULL` per line 87) to `libxl__stub_dm_name(gc, old_name)`, yielding `"(null)-dm"` if a dom0 caller renames a domain with a stubdom while passing `old_name == NULL`.
- `libxl_domain_preserve:260-269`: leaks xenstore transaction `t` if `libxl__domain_rename` fails, and ignores non-`EAGAIN` errors from `xs_transaction_end` (returning 0).
- `libxl_domain_remus_start:468`: `assert(info)` placed after `info` was already dereferenced at line 421.
- `destroy_domid_pci_done:1277`: `rc = ERROR_FAIL` from failed `xc_domain_pause` is overwritten/discarded when falling through to `libxl__destroy_device_model` or `dm_destroy_cb(..., 0)`.
- `libxl__read_recent:1444`: `fscanf(ctxt->f, "%lu %u", sec, domid)` loops infinitely if dom0-owned `/var/run/xen/domid-history` ever contains malformed non-numeric text (`r == 0` never consumes input).

## Model Record (from Session Transcript)

- **Source review, caller/input tracing, bug-class audit, duplicate/variant checks, and deliverable authoring:** `ai-gateway/gemini/gemini-4-neon` (100% of assistant turns; no refusal fallback triggered; no submitted prose or fix code written).
