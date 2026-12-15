# MV2-mirage-qubes-84: done (judge JQ-MV2, 2026-12-13T15:27Z)

## Posted
- New issue https://github.com/mirage/mirage-qubes/issues/85, title "Which checks do you want for malformed messages (size caps, start_connection errors, dom0 messages)? [feat:low]". Opened first; its number replaced `<ISSUE>` in the #84 texts.
- https://github.com/mirage/mirage-qubes/pull/84: force-pushed to `faycalbaklouti/mirage-qubes` branch `fix/frame-bounds-and-raw-clipboard` (lease on the old head 96213ff1). New head `2660400de061a60fc5b48a66445b8c0799fc86f6`, four commits, each GitHub-verified ("valid"), signed with C639016166787AC6, author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`:
  - `4e02c042944aae599ba869231c0e2644c832b0fd` RExec.Flow.read_line: drop the newline from the buffer (verified=true, valid)
  - `469cea0384a00faab7cbd210106485690c5ff1d5` GUI: decode MSG_CLIPBOARD_DATA as raw bytes (verified=true, valid)
  - `7b5290ac703ddddfd75315a04dfb81155155b1fd` DB.recv: accept a 64-byte path without NUL (verified=true, valid)
  - `2660400de061a60fc5b48a66445b8c0799fc86f6` Msg_chan.recv: reject a negative body size (verified=true, valid)
  Trees, messages and author dates are identical to MV2's tested chain a113f5b, 7c62389, 3ebc2b1, bd97c03 (checked per commit; `git diff bd97c03 HEAD` is empty).
- Title edited: "Bound qrexec/DB/GUI frames and decode raw clipboard bytes [bug:low]" -> "Fix read_line, clipboard decoding, 64-byte QubesDB paths and negative body sizes [bug:low]". The old title claimed frame bounds, which this revision no longer has.
- Body edited in place: 35498 characters, last line "Written with AI assistance.", details folds balanced.
- Reply (posted once): https://github.com/mirage/mirage-qubes/pull/84#issuecomment-7674964247

## Gates
1. Live state: no comment, review or maintainer commit on #84 or #83 since 11 Dec; `main` still 9196ab92 (3 Nov); no maintainer PR or issue on this code (mirage-qubes issue/PR lists checked); no palainp forum post after 44428/101 and no ITL Matrix steer about it. Pass.
2. Maintainer view (whole repo read: msg_chan.ml, rExec.ml, dB.ml, gUI.ml, formats.ml, CHANGES/release habits, #45): the four commits are minimal and idiomatic. read_line fix is the one-line root cause. The clipboard decoder matches gui-daemon's real wire format, checked in QubesOS/qubes-gui-daemon `gui-daemon/xside.c` (header with `untrusted_len = len`, then raw data; no inner struct). The 64-byte-path case can only come from a malformed message (qubesdb-daemon `db-cmds.c` NUL-terminates and `verify_path` rejects >= 64), now said in the body. The Msg_chan check only turns `Invalid_argument` into a clear `Failure` at one place; given #45 (reynir/hannesm prefer closing the connection over raising), the body now offers to return `Eof` instead, so the maintainer decides. Pass.
3. Proof: live bare-metal Qubes OS 4.3.2 (second bare-metal host, Xen 4.19.6-7, KSM off), `main` vs branch built reproducibly (main build reproduces the earlier record's hash c4aedfa5, which is the pre-patch arm); the baseline failures were first reproduced by a different lane (earlier record proofs/mirage__mirage-qubes__84/README.md) before MV2 wrote this revision; must-keep-working behaviour checked (qubes-mirage-firewall ProxyVM: rules sync, qubes.SetDateTime through read_line, ping/DNS/UDP/HTTP). Permalink https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c3e82c0e8fc3087f0211b5ea65fa0f8423a4489e/proofs/mirage__mirage-qubes__84-mv2/README.md resolves. Pass.
4. Titles: issue ends `[feat:low]` (design questions); PR `[bug:low]` kept (no security impact: DB/GUI peers are dom0, the qrexec negative length only changes the exception). Pass.

## What I changed in MV2's drafts and why
- Restored "Written with AI assistance." as the last line of the PR body (the drafts dropped it; the live bodies had it).
- Folded six trace blocks into three a reviewer would open: Before (main), After (branch), Regression (firewall ProxyVM on both). Traces stay verbatim.
- Added one sentence on the test peer's follow-up ping (`libvchan_write returned -1`) that fails after a bad qrexec length on both builds, so the folded traces don't raise an unanswered question (the record has both runs of the flaky 100,000-byte case).
- Clipboard paragraph: split a 40-word sentence and pointed to the gui-daemon code that defines the format.
- DB paragraph: added that only a malformed message hits it (verified in qubesdb-daemon).
- Msg_chan paragraph: added the #45-based offer to return `Eof` instead of raising.
- Scope paragraph rewritten to current state and "so this closes #83": #85 now holds #83's remaining items, so the tracker doesn't keep two open issues on them.
- Issue: question 2 now cites #45; first paragraph says it holds the remaining items of #83; title wording "Which checks do you want for malformed messages ..." (clearer than "robustness checks").
- Reply: "I split this PR" -> "I cut this PR down to four small commits" (it isn't split into several PRs); "a real clipboard message" -> "a clipboard message in gui-daemon's format" (the test peer sends that format, not the real daemon).

## Reply text (verbatim)
I cut this PR down to four small commits: the `read_line` fix, raw clipboard decoding, 64-byte QubesDB paths, and one `size < 0` check in `Msg_chan.recv` instead of a check in each of the three framings. The size caps, `start_connection` error handling and dom0-message checks are out; I asked about them in #85.

Retested over real vchan on bare-metal Qubes OS 4.3.2, `main` against this branch: `read_line` returns every line instead of `""` after the first, a clipboard message in gui-daemon's format decodes, a 64-byte QubesDB path no longer raises `Not_found`, and a length of -1 gives a clear `Failure` instead of `Invalid_argument`. `qubes-mirage-firewall` built against the branch works as a ProxyVM as before. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c3e82c0e8fc3087f0211b5ea65fa0f8423a4489e/proofs/mirage__mirage-qubes__84-mv2/README.md

Written with AI assistance.

## Follow-up
- When #84 merges, #83 closes; #85 is where the size-cap, start_connection and exit-code questions get answered. Wait at least a day after any maintainer reply before pushing again (rule 7e).
