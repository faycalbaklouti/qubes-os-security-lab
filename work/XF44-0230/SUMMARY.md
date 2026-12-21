# Summary — XF44-0230 (Chunk X44-0230)

- **Chunk:** `X44-0230` | tree `r44` | class `G` | `tools/libs/light/libxl_event.c:1485-2468` (984 lines)
- **Model:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **r43 comparison:** `tools/libs/light/libxl_event.c` is byte-identical in `r43` and `r44`.

## Counts
- Total functions: **45**
- `clean`: **38**
- `lead`: **3**
- `unreachable`: **4** (`libxl_osevent_register_hooks`, `libxl_event_register_callbacks`, `libxl__ao_aborting`, `dummy_asyncprogress_callback_ignore`)
- `not-built`: **0**

## Leads by confidence
1. **High defect / Medium Qubes trigger — `LEAD X44-0230-01` (`tools/libs/light/libxl_event.c:1536`, `libxl_osevent_occurred_timeout`):** Omits `libxl__ao_abortable_deregister(&ev->abrt)` before `time_occurs` clears `ev->func = 0`, leaving `ev->abrt` linked on `root->abortables`. Re-registering the same timer (e.g. `prs->retry_timer` during PCI detach or `cis->retry_timer` during CD-ROM insert) forms a cycle/self-loop in `root->abortables`; aborting the AO (`libxl_ao_abort`) or freeing the timer's container triggers crash/infinite loop/recycled-nexus corruption/UAF.
2. **Medium defect / Low Qubes trigger — `LEAD X44-0230-02` (`tools/libs/light/libxl_event.c:1589`, `egc_run_callbacks`):** Drains `egc->occurred_for_callback` before `egc->aops_for_callback`, dropping and leaking `OPERATION_COMPLETE` events queued by `libxl__ao_complete_check_progress_reports` when `event_occurs_mask` covers `OPERATION_COMPLETE`.
3. **Medium defect / Low Qubes trigger — `LEAD X44-0230-03` (`tools/libs/light/libxl_event.c:1925`, `libxl_event_wait`):** Never inserts its `poller` into `CTX->pollers_event`, breaking cross-thread wakeups from `libxl__event_occurred` in multi-threaded callers.

## `scope.tsv` Reachability Check
`scope.tsv` marks `tools/libs/light/libxl_event.c` class `G` with note *"libxl reads xenstore nodes a guest (...), a stub domain (...) or a driver-domain backend (...) can write, or QMP replies"*. Class `G` holds for the file and for the event/timeout/AO dispatchers in this chunk (`libxl_osevent_occurred_fd`, `libxl_osevent_occurred_timeout`, `eventloop_iteration`, `libxl__event_occurred`, `libxl__ao_inprogress`), since guest/stubdom/driver-domain xenstore/QMP activity and stalls trigger them in dom0 (`libvirtd`) and driver domains (`xl devd`). However, lines 1485-2468 do not directly parse xenstore or QMP data (that occurs in callbacks elsewhere), and 4 of the 45 functions are unreachable by untrusted domains under Qubes defaults (2 one-time dom0 setup hooks, 1 uncalled helper `libxl__ao_aborting`, 1 never-invoked sentinel).

## Steps & Model Record
- Source review (all 45 functions in order), incremental ledger, bug-class pass, upstream/tracker duplicate check, variant queries (`xenidx.py`), `ledger_check.py`: `ai-gateway/gemini/gemini-4-neon` (`xhigh`).
