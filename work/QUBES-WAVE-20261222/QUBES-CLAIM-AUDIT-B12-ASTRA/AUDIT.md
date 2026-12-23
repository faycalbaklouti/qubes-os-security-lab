# Batch 12: local evidence audit

Four rows support a narrower source result, two need lifecycle verification, one is a code note and one repeats earlier work. None of the eight rows establishes live impact. The paired IDs in rows 8 and 10 each count as one row.

| lead_id | verdict | tag | r44_verified | r43_verified | harness_valid | precondition | duplicate_of | downgrade_or_correction |
|---|---|---|---|---|---|---|---|---|
| Q43-D-0053-06 | confirmed-source | [bug:low] | yes | yes | partial | Offline store; pool option not serializable as XML | 1C only: EXP-U49, existing dataset | In-memory insertion and one failed retry. No disk persistence or real ZFS result. |
| Q43-D-0004-02 | needs-live-verification | ungraded | yes | yes | partial | Seeded clipboard; forced interruption during copy | none found | Inconsistent files and a local buffer read, not a delivered paste. |
| Q43-D-0013-03 | code-note | ungraded | yes | yes | partial | Artificially full connection table | none found | Out-of-range data ports. Only the internal full-table branch was tested. |
| Q44-G-0083-01 | duplicate | ungraded | yes | unknown | partial | QEMU 11.1.3 with 0003; synthetic mappings | phase2/stubdom-virt:158; QSTUB-03 / 11326b | New comparison for known defects. No 9.0.2 control. |
| Q44-G-0107-03 | confirmed-source | [bug:low] | yes | yes | yes | Inherited GUI default; warm cache; reset rather than set | none found | Stale cache and tag in the same process, not permanent state. |
| Q44-G-0121-01 + Q44-G-0122-02 | needs-live-verification | ungraded | yes | yes | partial | Older synthetic LVM report completes last | none found | Cache reversal and command intent only. No snapshot was deleted. |
| Q44-G-0050-02 | confirmed-source | [bug:low] | yes | yes | partial | Simulated service failures or missing source record | 9C only: prior GuiVM ask review | Empty socket replies are measured. Retry, rendered logs and notification delivery are not. |
| Q44-G-0052-02 + Q44-G-0052-03 | confirmed-source | [bug:low] | yes | yes | partial | Temporary policy; imposed file-size limit during append | 10A parts: h02:178; EXP-U44:16 | Partial write and fresh parse failure only. The script environment was built by hand. |

## Reading the evidence

`yes` in a release column means the **limited local observation** matches that checkout, not that an installed release exhibits the full claim. The TSV uses the same meaning for `affected`. `partial` means the fixture tests only part of the reported result. A duplicate is the same underlying defect, not necessarily the same test. Partial overlaps do not decide a whole row.

The inputs were `../QUBES-HARNESS-BATCH12/RESULTS.md` and `work/` beside it. Source paths below are relative to the named repository in `../qubeswave/trees/`, with r44 first and r43 second. The local heads match the report: core-admin `f4313e562fcf` / `d092db8bd99f`, gui-daemon `cd07eadd039f` / `89e98a401e7d`, core-qrexec `b36b25193bf1` / `205db68abd6d`, stubdom-linux `33cfacfd50a1` / `45b6b8687b08`. These are checkout references, not proof of the original build environment.

Of 83 nonblank lines in the eight fenced excerpts, 81 match raw lines exactly. The other two abbreviate paths in 9A and 10B. The paired runs agree on the reported values, not all PIDs or paths. The C logs show no sanitizer diagnostics; they do not record the full build commands. No harness was rerun.

Duplicate checks used `../qubeswave/history.tsv` and local text in `../qubeswave/ref/tracker/`, including `advisories`, `audit/{phase1,phase2,tcb}`, `docs`, `proofs`, `work`, `patches`, `verification` and `traces`. Searches covered IDs, symbols and descriptions of the failure. Tracker references below are relative to that root. “None found” is limited to those local searches.

## Findings by batch row

### 1. Q43-D-0053-06

`h01_pool_add.log:7–21,28–42` matches the excerpt. The offline fixture substitutes entry points, lists seeded filenames and creates temporary directories (`h01_pool_add.py:73–149`). It bypasses the ZFS availability check and logs joined arguments from a shell shim, not a ZFS result. `work/EXP-U49/raw/source-review.md:51–54` already describes the existing-dataset branch. The empty-name assertion is in `qubes/app.py:1849/1525` (`Qubes._get_pool`), not `Pool.__init__`. `add_pool` inserts at `1803/1479` before `qubes/api/admin.py:1056/802` saves. Lines 163–175 of the fixture retry once before closing. No reload was tested. `remove_pool` fires deletion events without a direct `destroy()` call (`app.py:1807–1834/1483–1510`).

### 2. Q43-D-0004-02

`h02_clipboard_rpc.log:4–8,12–16` matches. In `gui-daemon/xside.c:1221/1140` the child opens the output before the parent updates metadata at `1271–1284/1190–1203`. The installed signal handler uses `_exit` (`4398–4402/4140–4144`). The fixture seeds state, shares a lock descriptor across `fork`, signals both processes and supplies a policy responder (`h02_clipboard_rpc.c:43–72,84–208`). The fake client's implementation is absent from `work/`. Direct helper calls skip the paste lock, timestamp check and actual send (`xside.c:1842–1914/1615–1660`). `work/ENTRY-GUI-AUDIO-20261217/FINDINGS.md:25–26` concerns waiting on the lock, not the interrupted file pair.

### 3. Q43-D-0013-03

`h03_agent_maxfds.log:9–17,26–34` matches apart from paths and PID. Both builds warn about the renamed `main` at log lines 4 and 21. `agent/qrexec-agent.c:527–542` logs and returns on a full table. The fixture inserts invented PIDs and calls the worker directly with mocked vchan, fork selection and child handling (`h03_agent_maxfds.c:25–118,133–226`). Both allocators use 513–768 (`libqrexec/qrexec.h:34,48`; `daemon/qrexec-daemon.c:89–104,500–515`), excluding 512 and all three overflow values. Two branches show open descriptors; the third reports only a counter after a timed reap attempt. Neither daemon allocation nor permanent loss was measured. `work/EXP-U21/coverage/targeted-functions.txt:43–45` records coverage, not this result.

### 5. Q44-G-0083-01

`h05_xen_mapcache.log:9–15,24–30` matches. Both builds warn about signedness at lines 4 and 19. The saved C blobs hash to `85cf0cf359…` and `ca6065c832…`, matching `qemu/patches/0003-xen-mapcache-Keep-released-DMA-mappings-cached.patch:20,44`. `audit/phase2/stubdom-virt.md:158` already notes retained chains despite `audit/tcb/linux-xen-vchan-qemu-tcb.md:244`. `patches/verified/xen-qemu/11326b-qemu-902-xen-mapcache-invalidation.patch:7–20` describes both missed chains and the wrong counter. The wrap value is additional evidence. `h05_xen_mapcache.c:13–60,94–119` uses anonymous memory, one-page `mincore`, no-op draining and a synthetic page error. It does not measure lifetime or growth. Both builds are 11.1.3. The r43 series lacks 0003, but that does not clear 9.0.2.

### 7. Q44-G-0107-03

`h07_sysinfo_guivm.log:3–6,9–12` matches. The offline store loads only the GUI extension. The first stale read precedes the manual cache flush, and explicit assignment is a separate control (`h07_sysinfo_guivm.py:47–49,83–90,104–142`). Reset deletes the property (`qubes/api/admin.py:443–450/364–371`). `qubes/api/internal.py:41–66,103–121` watches VM events, while `qubes/ext/gui.py:132–143/181–192` propagates setting the global default. The load hook at `170–176/61–65` can reconcile a missing tag. `proofs/QubesOS__qubes-core-admin__1014-r2/README.md:1–3` covers cloning, and `work/EXP-U36/NOTES.md:65–66` covers a template change, not this reset.

### 8. Q44-G-0121-01 + Q44-G-0122-02

`h08_lvm_size_cache.log:3–7,10–14` matches. The real subprocess runs a gated shell script, not `lvs`. `qubes/storage/lvm.py:318–335` reads its output; `reset_cache_coro` replaces the cache at `1002–1004/1019–1021`, not `1002` on both. `h08_lvm_size_cache.py:70–90,110–175` compares timestamps with `>=`, calls `_commit` directly instead of `stop`, forces path checks true and records commands without executing them. The removal flag tests list membership, bypassing even the real wrapper's device check (`lvm.py:968–994/985–1011`). The guard is called in isolation. The cache and decision changes are credible; neither disk effects nor ordinary completion order were tested.

### 9. Q44-G-0050-02

`h09_policy_ask.log:3–8,11–16` supports the values. The 9A quote shortens the client path and drops a quote. `qrexec/tools/qrexec_policy_exec.py:105–124,397–417` and `qrexec_policy_daemon.py:129–139` match both trees. The wrapper catches exceptions outside the handler on a real local socket. It substitutes system information, policy cache, client and missing socket path (`h09_policy_ask.py:22–46,77–139`). Lines 142–165 capture log messages and `notify` arguments, not displayed output. The expected recipient is the fixture author's assertion. The C fallback is source only (`daemon/qrexec-daemon.c:896–900,1088–1135`). `verification/verified-patches/frontiers/08-gemini-hostile-review-repaired4.md:87` already covers the missing listener, not the full set.

### 10. Q44-G-0052-02 + Q44-G-0052-03

`h10_register_argument.log:3–6,9–12` shortens no paths itself; the 10B excerpt does, and omits stderr at 14–18. `h10_register_argument.py:47–104,107–163` redirects policy and logging, builds the environment from the request, and reads `notify` without executing the resolution. The daemon strips the keyword prefix (`daemon/qrexec-daemon.c:1237–1242/1239–1244`); the fixture retains it but omits the same name variable read at `qubes-rpc-dom0/policy.RegisterArgument:98`. `verification/adversarial-review/third-pass/h02-qrexec-policy-result.json:178` and `work/EXP-U44/covered-clean.md:16` already note the missing variable and duplicate refusal. The locked append at `130–147` leaves a partial line under `RLIMIT_FSIZE`. A fresh parser rejects it; one unrelated request returns deny. This is not the invalid service name in `work/RESUBMIT-V3-core-qrexec-2/PR-262/body.md:1`, a real full disk, or an observed daemon reload.
