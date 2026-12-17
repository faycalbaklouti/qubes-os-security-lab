# NOTES: RESUBMIT-V3-app-linux-usb-proxy-2

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T07:05Z
guide read: qubes-app-linux-usb-proxy 2026-12-16T07:00Z (references/repos/qubes-app-linux-usb-proxy.md)
model of this session: Claude Opus 5.5 (PI_MODEL claude-opus-5-5; lane.conf anthropic/claude-opus-5-5)

## PR #66 state read (snapshot taken_at 2026-12-16T06:16:18Z, plus git fetch of refs/pull/66/head)
- head 2fcea6ecbe568531b8976d9fceede6b59defd54e, base main at 4591e95, tree 8de59312baa00ec552cee5e1c11feaf36f6b8895
- one commit (fix + test together), no reviews, no comments, no labels, MERGEABLE
- main moved since: 9d4e53d Revert "Query attachments from cache" (marmarek, 15 Dec), does not touch the interfaces loader or its tests
- issue QubesOS/qubes-issues#11339 was filed by librootorg (a user), labels P: default, C: usb proxy, affects-4.3

## Owner note (C1.2)
1. Owner: `USBDevice._load_interfaces_from_qubesdb()` in qubesusbproxy/core3ext.py, where the untrusted `interfaces` bytes from the USB qube's QubesDB enter dom0.
2. Existing helpers: the module-level untrusted-input regexes (`usb_device_re`, `usb_connected_to_re`, `usb_device_hw_ident_re`), `DeviceInterface.unknown()` (core-admin), the `untrusted_` naming. `_sanitize()` replaces bad characters with `_`, which `DeviceInterface` then rejects, so reusing it is the bug, not the fix.
3. Siblings: `_load_desc_from_qubesdb()` checks the desc with `usb_device_hw_ident_re` and falls back to "unknown" values; the fix uses the same pattern (regex, then fallback).
4. Places this patch changes: one regex constant, one list comprehension in `_load_interfaces_from_qubesdb()`, one test in TC_30.

## Duplication counts (C3.7)
- `_sanitize(..., safe_chars=string.hexdigits)`: 1 place on base, 0 on head
- interface-format check (`usb_interface_re`): 0 on base, 1 use on head (plus its definition; it replaces the sanitize call, no second place)
- `DeviceInterface.unknown()` in core3ext.py: 1 on base (whole-list fallback), 2 on head (plus the per-interface fallback; a different case: one bad interface among good ones, see test_090's last assertion)

## Size (C3.1)
- `git diff --shortstat 4591e95` before (PR head 2fcea6e): 2 files changed, 24 insertions(+), 4 deletions(-)
- after (split branch 9fb3ceb): 2 files changed, 24 insertions(+), 4 deletions(-); tree identical (8de59312)
- 12 changed non-test code lines (style-check shape), 16 test lines

## Commit split (C4.7), each commit tested on aws2
core-admin main fb2b66d, core-qrexec main af10573 on PYTHONPATH, Python 3.12.3:
`PYTHONPATH=core-admin:core-qrexec:. python3 -m unittest -v qubesusbproxy.tests.TC_30_USBProxy_core3`
| arm | commit | result |
|---|---|---|
| base | 4591e95 | Ran 15, OK |
| fix commit | 3f1786d | Ran 15, OK |
| fix + test | 9fb3ceb | Ran 16, OK |
| test with fix reverted | 9fb3ceb + base core3ext.py | FAILED (failures=5), ProtocolError on `:zz0101:`, list mismatches for `:0301:`, `:03010100:`, `:E00101:` |
| on current main | 9d4e53d + both commits (cherry-pick, no conflict) | Ran 16, OK |
Logs: unit-{base,fix,fixtest,reverted}.log in this lane dir.
mypy (CI command, mypy 2.4.1): "Success: no issues found in 4 source files" on base and branch.
black 26.12.0 -l80 --diff: the same 12 lines proposed on base and branch (version drift in black, none from our hunks).
style-check commit-msg: both 0 failures 0 warnings. style-check shape: 0 failures 0 warnings, tree 8de59312baa00ec552cee5e1c11feaf36f6b8895.

## Proof reuse
The proof folder (tracker 9692873ac8) tested patch/qubes-app-linux-usb-proxy-main.patch: its +/- lines equal final.diff exactly; the v4.3.6 variant built into the RPM has the same 12 code lines. The tree is unchanged, so no new end-to-end run (brief step 3).

## Resume 17 Dec 14:21 UTC: ben-grande's review of 17 Dec on #65 (Claude Opus 5.5)
model of this session: Claude Opus 5.5 (lane.conf anthropic/claude-opus-5-5; family.note: Fable unavailable at start)
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-17T14:37:25Z
guide read: qubes-app-linux-usb-proxy 2026-12-17T14:37:25Z (references/repos/qubes-app-linux-usb-proxy.md)
- #66: pushed by the judge on 16 Dec 09:06 UTC (done/RESUBMIT-V3-app-linux-usb-proxy-2-PR-66.md): head 3a15981, tree 8de59312 = shape round 2 ship tree. Snapshot 17 Dec 10:10 UTC: no reviews or comments since. Nothing more to do.
- #65: was handled by lane RESUBMIT-V3-app-linux-usb-proxy (ended 16 Dec 19:32 UTC); the orchestrator gave ben's 17 Dec review to this lane.
- #65 read live (anonymous API, 2026-12-17T14:37:25Z): open, head 227e4ad (tree 30078581), base main 9d4e53d, CI pipeline success, maintainer-tag pending. Reviews: ben 16 Dec 17:16 and 17:20, ours 18:42, ben 17 Dec 09:30 (6388377284). Nothing posted after 09:30 UTC.
- ben 17 Dec: r4959885534 (core3ext.py:717, attach): "Invalidate the cache in any exception that happens. QubesVM.run_service can raise QubesVMNotRunningError if domain is paused."; r4959889468 (:756, detach): same; r4959935515 (:698): "I don't like that the cache changed before the attach/detach is really made. Can you avoid the duplicated events?"; review body: fine to squash the first and second commits.
- core-admin fb2b66d checked: run_service raises QubesVMNotRunningError("Domain ... is paused") before qrexec (qubes/vm/qubesvm.py); DeviceCollection.attach/detach fire device-attach/device-detach after the pre-event handler (qubes/devices.py); utils.device_list_change fires device-attach/detach for changes it sees and then replaces devices_cache[backend] with what QubesDB says.
- The cache update before the call comes from a505ce71 (marmarek, 2019, "Send events even when device is attached/detached by alternative method"); it keeps the QubesDB watch from sending a second event during the call.


## Work log 17 Dec (Claude Opus 5.5)
- Design per ben's review: cache set only after a successful call; on_qdb_change holds a busy port's cached value (flag if QubesDB differed); _release_port re-runs the comparison when something was held; _hold_port refuses a second call on the port. Commit order: timing fix first (stands on main), then fbe494a + backend fix squashed (ben allowed), then tests.
- Council: plan r1 blocking 5 (answered), patch r2 blocking 1 (uncached port, answered), shape r3 shrink on 39411d8b (2 removals applied -> 642897d8, the pre-r2 tree). Held for shape r4 (GRANT-ROUND-4).
- Unit arms (aws2, core-admin fb2b66d, core-qrexec af10573): 15/15/22 per commit; 227e4ad fails 4 new tests; without hold 034+036, without re-run 035+036, without refusal 037.
- Live perf3bm 15:20-15:32 UTC (boot_id 7824a2b8, KSM 0), packages stock 4.3.6, v4.pr65head (227e4ad), v4.head (tree 642897d8), v4.nohold: see SUMMARY.md table; G without hold 10 attach events vs 5.
- Duplication counts (C3.7): cache write per handler 1 on base, 1 on head (moved after the call); hold/release/refusal 1 place each.
- Queue: items -PR-65, -PR-65-reply-attach/-detach/-events (priority maintainer), held notes for all four.

