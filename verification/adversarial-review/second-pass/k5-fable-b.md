# k5-fable-b: GUI daemon clipboard request/reply state machine (QSB05-CLIPBOARD, QSB05-LEAK)

Scope, all read on the lab host:
- gui-daemon/xside.c at origin/main 9d1dc9648e7f (2026-11-13) and at tag v4.3.18 1fec627cf125, the version installed in dom0 (inventory/dom0-rpm-qa.txt: qubes-gui-daemon-4.3.18-1.fc41).
- Only the xside.c/xside.h diff hunks and gui-daemon/tests/ of tracker/patches/qubes-gui-daemon.patch.

Evidence I produced (scratch/k5-fable-b/, rerun from clean with ./run.sh; output in run-output.txt and logs/):
- Built the patch's own tests (gui-daemon/tests/test-xside.c, -Wall -Wextra -Werror, ASan+UBSan). Unpatched origin/main: 14/15 fail. Patched: 0/15 fail.
- Wrote my own harness, k5-harness.c, with 17 scenarios. It compiles the real xside.c and fakes only the vchan, the dom0 policy socket and the clock. It built warning-free against all trees. Failing scenarios: origin/main K04 K05 K07 K09 K10 K11 K16; v4.3.18 the same; patched K15 K16.

| Claim | Defect at HEAD (Y/N/PARTIAL, file:line@sha) | Installed tag affected | Who can supply the input (default Qubes 4.3) | Common install? | Published evidence level | Patch verdict | Verdict | Severity | One-line reason |
|---|---|---|---|---|---|---|---|---|---|
| QSB05-CLIPBOARD | Y: gui-daemon/xside.c:1767 sets the pending flag; it is cleared only at :705 (guid start) and :1409/:1525 (after a stored reply). The early returns at :1361/:1368/:1380 keep it set. No timeout exists. A paste writes the paster's last copy time over the guard timestamp (:1032 then :1090) @9d1dc96 | Yes, v4.3.18: xside.c:1558 set, :705 and :1324 clear, :1280/:1287/:1299 keep it set, :1018 paste timestamp (same code, harness results identical) | Any qube in whose window the user pressed the copy shortcut at least once. Inside that qube, any program that can own the X clipboard can hold its answer back, because the agent asks the clipboard owner and forwards its answer whenever it comes (no root needed) | Yes. Default vchan clipboard; the default qubes.ClipboardPaste policy is ask, which the GUI daemon's query treats as allow | HARNESS (patch tests F2 and my K05/K07/K09/K10/K11 fail before the patch, pass after); no live dom0 run | NEEDS-FIX: correct and minimal for this defect, but it adds a regression. The new 32-bit compare drops every copy and paste once the last clipboard use is more than 2^31 ms (24.9 days) old (K15 passes on HEAD and v4.3.18, fails patched; restoring HEAD's compare fixes K15). It also does not apply to v4.3.18 (10 hunks fail) | DOWNGRADE | MEDIUM | Real: after a paste into a qube that has not copied since, a qube the user once copied from can refill the global clipboard with its own text for the next paste that has no fresh copy before it (K07). It cannot replace a newer copy that is still waiting to be pasted (K03), only wipe it (K09); two pending qubes together can (K10). The paste policy and the source label still apply (K12) |
| QSB05-LEAK | PARTIAL: with no pending request the buffer IS freed (xside.c:1352 free, then :1355 return). The real leak is the discard after another clipboard operation: :1374 then :1380 returns without free and leaves the request pending @9d1dc96 | Yes, v4.3.18: :1271 frees on the no-request path; :1293 then :1299 leaks (LSan: 101000 bytes in 101 allocations at xside.c:1264) | The same qube, after one copy keypress in its window. It sends one empty reply, then repeats data replies of up to 64000 bytes each | Yes (default configuration) | HARNESS (patch test F1: 100000 bytes leaked before the patch, 0 after; my K04 plus LSan) | CORRECT: frees on every exit and the first reply ends the request; minimal; no regression found (F1 and K04 pass, LSan clean) | MOVE-OUT-OF-QSB | LOW | The path the claim names does not leak. The real leak needs one copy keypress and only grows dom0 guid memory (availability only) |

## Notes: QSB05-CLIPBOARD

    origin/main: 705: g->clipboard_requested = 0;  (start)   1761: g->clipboard_xevent_time = ev->time;   1767: g->clipboard_requested = 1;
    origin/main handle_clipboard_data: 1357 oversized -> 1360 clear_clipboard -> 1361 return;  1363 sent_size == 0 -> 1367 clear_clipboard -> 1368 return
    origin/main: 1374: if (clipboard_file_xevent_time - g->clipboard_xevent_time < (1UL<<31)) { ... 1380: return;   1409: g->clipboard_requested = 0;  (only after a store)
    origin/main paste: 1787: if (clipboard_file_xevent_time - ev->time < (1UL<<31))  1798: if (!evaluate_clipboard_policy(g, is_image))  1834: get_qubes_clipboard(g, &data, &len);
    origin/main get_qubes_clipboard: 1032: metadata.xevent_timestamp = g->clipboard_xevent_time;  (the paster's LAST COPY time, 0 if it never copied)  1090: clear_clipboard(&metadata);
    v4.3.18: 705 start, 1552/1558 set, 1276-1280 / 1282-1287 / 1293-1299 the same three returns with no clear, 1324 the only clear, 1578/1586/1598 paste, 1018 + 1076 paste timestamp
    No timeout anywhere. A later copy from another qube does not reset the flag. It only blocks the late reply while that copy's timestamp is the newest one stored. A paste does not reset the flag either; it lowers the stored timestamp.
    harness K07, origin/main: copy work@1000 (no answer), copy personal@2000 + reply, paste untrusted@3000 -> metadata timestamp now=0
      late reply from work after that paste: clipboard='planted-by-work' source='work'
      paste #2 (vault, t=4000, no new copy) delivers 'planted-by-work'; policy query '...qubes.ClipboardPaste+text...|work|vault'
    K05: reply 3600 s late is stored and pasted. K09: one empty reply from work wipes personal's unpasted copy (2 truncates without the lock).
    K10: two pending qubes (one empty reply, then one data reply) replace an unpasted copy. K11: a request made before the 32-bit X time wraps beats a newer copy.
    Limits: a fresh copy replaces the planted text (K08). A paste into a qube whose own last copy is newer than the request does not reopen the window.
    Policy: qubes.ClipboardPaste is evaluated on every paste with source = the qube that sent the data (EvalSimple, dom0 asks with assume_yes_for_ask=True). A deny rule blocks it (K12).
    The qrexec-only copy path (fetch_qubes_clipboard_using_qrexec, Windows/stubdom) does not use this flag. It is not covered here.

## Notes: QSB05-LEAK

    origin/main: 1345: untrusted_data = malloc(untrusted_data_sz);   1350: read_data(...)
    origin/main: 1351: if (!g->clipboard_requested) {   1352: free(untrusted_data);   1355: return;   -> no leak on the path the claim names
    origin/main: 1374: if (clipboard_file_xevent_time - g->clipboard_xevent_time < (1UL<<31)) {   1377: inter_appviewer_lock(g, 0);   1380: return;   -> no free, flag stays 1
    v4.3.18: 1270/1271/1274 same free on the no-request path; 1293/1296/1299 the same leaking return (allocation at 1264)
    image handler (origin/main only): 1493: free(untrusted_data); on its discard path, so only the text handler leaks
    harness K02 (no pending request, 100 x 1000-byte replies): live heap growth 0 bytes, on both trees
    harness K04 (copy, newer copy, 101 x 1000-byte replies): growth 100000 bytes; LSan "101000 byte(s) leaked in 101 allocation(s)" at xside.c:1345 (v4.3.18: :1264)
    Self-arming: one empty reply right after the copy keypress stores the request's own timestamp. Every later reply then takes the :1380 return. Each reply can be up to 64000 bytes (default limit).

## Notes: the patch's xside.c/xside.h hunks

    New accept_clipboard_reply(): every reply clears the pending flag first (patched:1334). It enforces a 30 s request timeout (patched:1339), then takes the lock before the freshness check.
    The oversized, empty and stale paths now share one exit that unlocks and frees (goto unlock / goto out). clear_clipboard now runs under the lock.
    The three paste paths now record the paste keypress time (paste_time), not the paster's last copy time (patched:1035/1125/1275).
    Regression: clipboard_changed_since() at patched:1311-1312 replaces HEAD's 64-bit "< (1UL<<31)" with "(int32_t)(uint32_t)(file_time - t) >= 0".
      So a stored stamp more than 2^31 ms (24.9 days) OLD is read as newer. Copy replies and pastes are then dropped silently until about 49.7 days pass or dom0 reboots.
      K15 (gap 2^31+5000 ms, no X time wrap): main and v4.3.18 store and paste 'after-the-gap'; patched keeps 'old' and pastes nothing.
      Variant patched-m (the patch with HEAD's compare kept): K15 passes; only patch test F2 "reply across X timer wrap" and my K11 fail again.
      K16 (46.6-day gap across the wrap) fails on all trees; the patch did not cause it.
    Suggested fix: keep HEAD's 64-bit compare, because the new 30 s timeout already bounds the wrap case K11. Or widen X times to 64 bits on receipt. Re-export, then rerun run.sh.
    Not reviewed: the patch's non-clipboard hunks (pulse, icon-receiver, double-buffer, force_on_screen, propertynotify, transient_for, cardinal props).
VERDICT_FILE_COMPLETE
