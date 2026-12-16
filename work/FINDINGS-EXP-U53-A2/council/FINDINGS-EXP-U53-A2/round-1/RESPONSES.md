# Round 1 responses (author: Claude Opus 5.5)

Round 1 judged PLAN.md (kind plan). GPT 6.3 Astra answered in 98 s with 4 blocking and 9 non-blocking points. No other critic ran, because the first one answered.

## Blocking

1. "No code ran, nothing left the disposable" overclaims. Fixed in PLAN.md and on both pages: "The persistent qube saved the planted bookmarks, but the script probes produced neither their title change nor their test file, and the tested `chrome://` pages didn't open." Kind stays `bug:low`; opt-in status is named only as a limit, not as the reason for the kind.
2. Decision 4B leaned on the tab dumps. Changed to 4A: the first run's driver survives, so the four Marionette scripts were extracted with Python's `ast` (only the four string constants, nothing else from the driver) and published unchanged in `harness/marionette-snippets.md`. Each snippet says which run used it and which log or tab dump records its result.
3. Corrections checked against their own sources. The medium rating: the only record is in this project's lane notes (`work/EXP-U8-ver/SUMMARY.md`, split-browser row, `[sec:mid]`, and `work/EXP-U8/finding-05/report.md`), and links to those paths fail the style check because their paths are lane IDs. So the page states the rating in words and links only the coverage page for the hold; the source is named in this lane's SUMMARY.md. Mode switching: checked in the code (`split-browser` line 107 sanitizes only the request stream; `split-browser-bookmark get` shows the file as stored), now "ASCII mode filters new requests ... Switching back to ASCII doesn't rewrite them." Process comparison: "no mail program appeared in the process comparison".
4. Final check of the assembled pages. Done on a clean clone at the base commit: `git apply --3way` of docs.patch (exit 0), `check_index.py` PASS, `test_index.py` 10 passed, `secret_scan.py` PASS; then the media step (six PNGs staged as LFS pointers, embed patch exit 0), `render_md.py --check` 0 errors on the final README, style check 0 FAIL, desktop and phone renders in light and dark looked at. The README no longer promises a later screenshot commit; the embed patch adds the section. The source check is dated 16 December and published with its script.

## Non-blocking

1. Keep 1A. Kept.
2. Keep the six captures with all disposable names covered. Done: the browser title bars of all six and the Source field of the copy prompt; each image was viewed after the change.
3. 3C with a role key. Done: each first-run disposable is named after the log where it first appears (`disp-stock-ascii-1`, `disp-stock-ascii-2`, ...), `-1` sent the requests and `-2` is the fresh disposable after the restart; second-run disposables are named after its arms (`disp-arm1a` to `disp-arm3`). The README's Files section states the rule; no `disp<digits>` name is left (checked with a regex over every file).
4. Fresh source check dated 16 December. Done; both heads are still `3bf9c08`.
5. Corrections reach every summary and table. Done: the first run's chooser picks, the second run's direct `newtab` sends and its same-disposable UTF-8 picks, the HTTP control, https saved but not loaded, the 23-request write with five marked requests, the notification as requested.
6. Prototype stated as experimental. Done: "It was written to test the finding, it is not a finished fix, and it wasn't sent upstream", the compatibility cost of commit 2 and the open wide-space case stay, and commit 1 now reads "changing `sb.js` alone left the tested privileged and local addresses blank".
7. Per-step model record. Kept on both pages in the tracker's current form, with timed-out critics left out.
8. Reading order. The README links "Checking your own bookmarks" from its opening; the audit page now puts the findings and earlier claims before "What was audited" and "How".
9. Wording. Applied: "save bookmarks for privileged browser pages and local files", "A compromised disposable can write any request line", "The tested `chrome://` pages didn't open", "The proof folder has the published logs and tab dumps". Rejected: renaming "Checked and found clean", because the brief asks for a section of that name and the section says what "clean" covers in its first sentence.

## Open points of FINDINGS-EXP-U53 round 2 (the stranded lane's last critique)

Blocking: (1) HTTP control in the browser-only check: fixed, "the http control page loaded" (tab 29 and 28 of the two engine-null dumps). (2) https: fixed, "The live runs saved https bookmarks but loaded pages only over http, and the script test checked that the chooser passes an https address to the browser" (`gap-patched-utf8.log` lines 28-33, harness U3). (3) Request count: fixed everywhere, 23 requests in one write, five for the concurrency check, 22 saved, the 400 KB one failed (`stock-ascii.log` 39-62, `stock-ascii-open.log` 5-27 and 357). (4) Cross-disposable result: fixed, only the first run picked stored bookmarks in a later disposable; the second sent addresses with `newtab` (`live-run.log` 53-81, 212-240, 372) and picked UTF-8 entries while the sending disposable ran (120-163). (5) Notification: fixed, "requests a notification"; `notify()` ends in `|| true` (`split-browser-bookmark` line 29) and no run recorded a notification. (6) Disposable names: fixed as in non-blocking point 3 above.

Non-blocking: all applied as listed in point 9 above and in the PLAN; the ASCII store example now names both titles and links the store dump lines 13 and 25; the 0001 commit message's "without the user noticing" and "http and https bookmarks load as before" are quoted and corrected beside the patch.

`git diff --shortstat` of the two pages against the recovered drafts: README 457 lines (draft 455), audit page 127 lines (draft 127); the proof folder gained `source-checks.log`, `source-checks.sh` and `harness/marionette-snippets.md`, each needed by a sentence that the drafts already had.
