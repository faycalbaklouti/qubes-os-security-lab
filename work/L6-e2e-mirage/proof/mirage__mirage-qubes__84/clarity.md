# Clarity judgement: mirage/mirage-qubes#84

**Does the point come first?** No. Line 1 is a parenthetical list of seven internal fixes (`65536 + 1024` cap, `Lwt.async` `MSG_HELLO`, and so on) that only makes sense once you've read #83. The new opening states the user-visible effect in plain words, as the proof README already does: bad lengths crash the agent or make it wait forever, `read_line` gets stuck, and dom0 clipboard data is rejected. It then points to #83 for the full list. `Fixes #83` stays.

**Are the decisive lines visible?** Mostly. The four-row block is good. Two changes:
- The "lengths" row showed only the qrexec case. It now says the same fix applies to QubesDB, GUI and qrexec, which matches the README results table.
- It needs one sentence a maintainer will otherwise ask about. With the PR, a bad QubesDB length still ends the agent (`unikernel_alive=NO_CRASHED` in the head `db neg` run). The PR rejects the frame at header parse with a clear `Failure`; it doesn't keep the connection alive. That sentence is now in the Tested text.

**Folds:** At 52 KB, these bury the point. The before and after folds each hold 10 cases, and every case repeats the full 13-line Solo5 boot banner (ASCII logo plus memory map). That's about 260 lines of identical noise. Apply these changes:
- Keep three folds: Before, After, Regression.
- In every case, cut the console at the marker. Drop everything from `Logfile Opened` through `heap >= ... < stack`, keep the `[qubes.*]`/`[MQ84-*]` lines and the final `Fatal error`/`exn`/`EOF` line, and add `[Solo5 boot banner trimmed]` once at the top of each fold.
- In the base `db nonul64` case, shorten the Python traceback to its last line (`TimeoutError: timeout reading 0/72 bytes`).
- `gui neg` and `gui oversize` stay as one-line results; their console tails show nothing distinct.
- This should bring the body to roughly 15–20 KB with every result kept. The "Full file:" links stay.

**Regression fold is lopsided:** The prose says the firewall behaved "identically on both builds", but the fold shows only the PR head. `fw-regression-base/run.txt` exists in the proof repo. Add its roughly 10 lines to the same fold, base first, so the claim is backed where it's made.

**Stale or confusing details:**
- `e2e-l6-mqfw-head` appears in the regression fold and its `vm-kernels` path, despite "lab host names removed". Replace it with a role name, or drop the claim.
- The bare URL is now a Markdown link.
- There are double blank lines after line 1 and before "Full traces".

**Unanswered question:** The intro lists the `Lwt.async` `MSG_HELLO` fix, but nothing in Tested says whether it was exercised live or only by the harness. The author should add a few words to the "weren't reached over live vchan" sentence if it applies. I didn't assert anything I couldn't verify.
