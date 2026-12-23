# Batch 9: what the saved tests establish

Two narrow lifecycle findings hold up in source. None of the seven saved runs demonstrates its claimed impact on a live Qubes installation. In particular, do not publish the process or XenStore counts as measurements of stock Qubes.

This is a partial review. I checked the evidence for seven entries (eight IDs) and excluded the already marked duplicate, batch row 6. I did not validate cross-qube attack paths, assess exploitability or establish which releases are vulnerable. A `code-note` here records an evidence limitation, not a verified defect. `ungraded` means no product impact was established for grading. The provisional bug tags below apply only to ordinary reliability behavior. No row establishes a security impact.

| lead_id | verdict | tag | r44_verified | r43_verified | harness_valid | precondition | duplicate_of | downgrade_or_correction |
|---|---|---|---|---|---|---|---|---|
| Q44-G-0139-01 | code-note | ungraded | log only | log only | offline only | RemoteVM fixture | unresolved; ADV:20 and #263 related | Local test programs, not a deployed relay |
| Q43-D-0018-03 | code-note | ungraded | log only | log only | partial, dispatch replaced | RemoteVM fixture | prior material in ADV:20 and ADV:41 | Five r43 case lines are paraphrases |
| Q43-D-0016-01 | code-note | ungraded | log only | log only | synthetic service | test service sleeps for 30 s | no exact match established | Count belongs to the test service |
| Q44-G-0136-04 | confirmed-source | [bug:low] | yes, task bookkeeping | different, task retained | partial, A only | start handles shutdown before the queued task | none identified; #1005 differs | No live domain or disk collision shown |
| Q43-D-0003-01 | needs-live-verification | [bug:low] | open flags only | open flags only | partial, replacement client | RPC clipboard copy in fixture | Dec 17 GUI note overlaps | No packaged client or second window in this test |
| Q44-G-0137-02 + Q43-D-0056-02 | confirmed-source | [bug:low] | yes, exception path | yes, exception path | partial, A only for product logic | qrexec enabled but local socket absent | none identified; #1036 differs | Client lifetime and host sleep not established |
| Q43-D-0012-03 | code-note | ungraded | log only | log only | model only | file-backed store and simulated clock | no exact match established; #257 differs | Fixture supplies the count and client failure |

## Evidence and release labels

I compared `QUBES-HARNESS-BATCH9/RESULTS.md` with the seven corresponding `work/hNN_*.log` files, without executing them. The h03, h04, h05, h07 and h08 blocks match the saved text exactly. The h01 block is an ordered selection of 51 of 92 lines. The h02 block has 31 lines against 42 in the log. Its r44 section matches. In the r43 section, lines 26–30 of the block are not verbatim log lines. Cite `h02_connect_daemon_socket.log:23–42` instead.

All ten reported Git prefixes match. `git --no-optional-locks status --porcelain` was empty at review time. That cannot establish past cleanliness, binary provenance or installed package versions. The Python helper `work/_qubes_distinfo.py` creates metadata labelled 4.3.0 for both trees. That label cannot distinguish them.

| Checkout under `qubeswave/trees/` | r44 HEAD | r43 HEAD |
|---|---|---|
| qubes-core-admin | `f4313e562f` | `d092db8bd9` |
| qubes-core-qrexec | `b36b25193b` | `205db68abd` |
| qubes-gui-daemon | `cd07eadd03` | `89e98a401e` |
| qubes-core-vchan-xen | `866285adb8` | `a1337c282f` |
| qubes-linux-utils | `fc2391371f` | `252cbdb345` |

I searched the local `qubeswave/history.tsv` and `qubeswave/ref/tracker/` by ID and topic, including the seven phase-one Markdown files, advisories, docs and proof pages. A related record is not an exact duplicate. A missed keyword or an absent ID cannot establish novelty. This was not an upstream search. Source checks below concern the VM lifecycle and GUI fixture, not a full source audit of the four log-only entries.

## Per-entry corrections

### Q44-G-0139-01: RemoteVM property

`h01_remotevm_transport_rpc.py:50,68,112` uses temporary storage and an offline application on creation and reload. The log shows local programs under temporary directories. Its “end-to-end” label does not describe a request across deployed services. `history.tsv:161,330` and `proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target/` contain related material. The title of #263 concerns the resolved target. That alone neither duplicates nor clears this report.

### Q43-D-0018-03: policy fallback

`h02_connect_daemon_socket.c:29,46,66` wraps the connection and both execution destinations. The recorded output describes what reached the wrappers, not what ran on a destination. Keep the cases separate and label the shortened r43 text as a summary. `history.tsv:161,182` indexes advisories 20 and 41. There is also `proofs/advisory-20-remotevm-dispvm-live-verdicts/README.md`. Do not count the whole entry as a new finding or treat an earlier proof as evidence for this run.

### Q43-D-0016-01: service lifetime

`h03_prehandshake_dom0_rpc.py:62–72` creates `test.Dom0SlowSvc`, which records its PID and sleeps for 30 seconds. The log lists policy entries separately. Those services did not supply the measured lifetimes. The test counts children adopted by its subreaper, not a sustained workload under the host's service manager. Both compile summaries count 15 stderr lines without showing their contents. `audit/phase1/qrexec.md` sections 3 and 7 concern slot accounting and logging, not that lifetime measurement.

### Q44-G-0136-04: pending domain stop

The r44 callback sets `Halted` and schedules a task without saving it (`qubes/vm/qubesvm.py:1921–1938`). `start()` calls `_ensure_shutdown_handled()` at 1558. The latter can cancel only a saved task and can mark the stop handled itself (1483–1515). If it runs first, the queued task encounters the assertion at 1941. The r43 callback saves the task at 1624 and the helper cancels it at 1369–1374. `templates/libvirt/xen.xml:114` says `preserve` on r44 and `destroy` on r43. The #1005 proof concerns a disposable waiting on its own shutdown, a different problem.

Test A forces offline mode, which itself returns `Halted` (r44:3026–3028, r43:2458–2459). It injects the ID and callback, stops at `domain-pre-start`, and counts retrieved task exceptions as “unhandled.” It confirms the ordering problem, not a failed Xen start. Test B replaces `remove_from_disk()` at `h04_domain_stopped_future.py:190–193`, skipping the real pending-shutdown check at r44:2702–2707. Undefinition clears the cached domain (2805–2816), and offline lookup returns `None` (1173–1183). The logged `AttributeError` has no traceback. It is not proof of disk loss. Test C sets `allowed_reboots=1` and replaces `save_mem()` with an exception. The application default is zero (`qubes/app.py:1291–1299`); the test did not exercise real memory management or show a later failed restart. Only A ran on r43.

### Q43-D-0003-01: clipboard lock

Both `gui-daemon/xside.c:747–748` opens use `O_RDWR | O_CREAT`. The RPC and copy helpers are r44:1184–1255 and 1258–1285, r43:1103–1174 and 1177–1204. The reported r44:1129–1172 is image handling. The test uses a temporary lock, Xvfb, a redirected executable and a Python client waiting on a FIFO (`h05_appviewer_lock_cloexec.py:90–140`). It measures real descriptor inheritance in that setup. The control sets `FD_CLOEXEC` after printing the flags (`.c:116–129`), not `O_CLOEXEC` at open. It tests copy, not paste. The earlier live observation in `docs/audits/entry-points-2026-12-17.md:81–110` concerns a wait while the GUI daemon is alive. It does not establish what happens after the daemon exits. `audit/phase1/gui-daemon.md:19–40` addresses other clipboard bookkeeping.

### Q44-G-0137-02 + Q43-D-0056-02: suspend and resume

Both snapshots check for the local socket, not the agent's health (`qubesvm.py` r44:3095–3105, r43:2549–2559). When it is missing, `run_service()` raises `QubesVMError` (2310 / 1895). The per-VM hooks catch process errors and timeouts instead (r44:2142–2187,2200–2236; r43:1732–1775,1787–1822). The pre-hook aggregates failures; the post-hook waits without retrieving resume results (`qubes/api/internal.py` r44:373–382,418; r43:349–358,389). This does not mean no warning was logged. The driver omits successful runs' stderr. Part A manually sets suspended state twice, so it does not show one failed sleep/wake cycle. Phase one `core-admin.md:95` concerns an invalid preload setting; #1036 concerns firewall expiry.

Part B replaces the client with a FIFO reader, forces readiness, changes 60 seconds to 0.08 seconds, retains process objects, then releases or terminates and waits for them (`h07_suspend_qrexec_and_leak.py:190–240,282–297`; `config.py` r44:106, r43:109). The eight PIDs are helpers alive at a checkpoint. Neither the packaged client's lifetime nor a count per real wake-up follows. The row's source verdict applies only to Part A's error handling.

### Q43-D-0012-03: XenStore accounting

`h08_handle_data_client_leak.c:180–204` creates exactly three file-backed entries and always returns failure from its client initializer. Lines 224–232 supply synthetic time. The close wrapper calls through, but the store and client remain substitutes. `h08_handle_data_client_leak.py:61–74` searches two whole files for a string and a fixed-length slice of a third. It does not compare the three timeout paths. Drop the claims of persistent live entries, quota consumption and failed reuse. `history.tsv:377` and `proofs/QubesOS__qubes-core-qrexec__257/traces.md:47,70` concern buffer fallback. `audit/phase1/gui-daemon.md:92` concerns audio reconnects.
