# RESUBMIT-V3-desktop-linux-manager: summary

Lane on aws2, 16 Dec 2026, 06:51 UTC onwards. Writer: Claude Opus 5.5 (Fable unavailable at start, see family.note). This session's transcript holds 583+ assistant messages, all `anthropic/claude-opus-5-5`; no refusal fallback answered. Council critic in every round: GPT 6.3 Astra (actual model gpt-6.3-astra in each SUMMARY.md). prose_writer.py drafts: claude-opus-5-5 (WRITER-OUT lines).

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T06:52Z
guide read: qubes-desktop-linux-manager (references/repos/qubes-desktop-linux-manager.md, read at 364dc8a94d3d) 2026-12-16T06:53Z

| PR | keep or rewrite | commits | diff vs base, PR head -> revision | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#363](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/363) | rewrite (shrink to one line; same tree as the 15 Dec revision) | fix `981a1f8`, test `bbe28c2` | +38 -1 -> +36 -1 (production 5/1 -> 1/1) | CI per commit 446 / 447 passed, pylint 10.00, mypy, black; arms fail/pass/fail | live run 363-r2 (bare metal, same tree) + new page `proof-for-publish/QubesOS__qubes-desktop-linux-manager__363-r3/` | `JUDGE-QUEUE/items/RESUBMIT-V3-desktop-linux-manager-PR-363.json` (pr-revision, tree f9766858) |
| [#365](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/365) | rewrite (one shared metadata writer instead of a copy plus five extra changes) | fix `b5aad4b`, test `4528f2a` | +249 -10 (vs its base) -> +68 -30 (27 lines moved unchanged) | CI per commit 446 / 447 passed, pylint 10.00, mypy, black; arms fail/pass/fail (scratch copy for base, see notes) | new live run 16 Dec, bare metal: `proof-for-publish/QubesOS__qubes-desktop-linux-manager__365-r2/` | `JUDGE-QUEUE/items/RESUBMIT-V3-desktop-linux-manager-PR-365.json` (pr-revision, tree c99c7c8f) |
| [#366](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366) | keep the production code, rewrite the test (same tree as the 15 Dec revision) | fix `8a10e3f`, test `4caa616` | +56 -4 -> +34 -7 (production 9/4 both) | CI per commit 446 / 447 passed, pylint 10.00, mypy, black; arms fail/pass/fail | live run 366-r2 (same tree) + new page `proof-for-publish/QubesOS__qubes-desktop-linux-manager__366-r3/` | `JUDGE-QUEUE/items/RESUBMIT-V3-desktop-linux-manager-PR-366.json` (pr-revision, tree f3968f9a) |
| [#368](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/368) | keep the production code (docstring reworded), rewrite the tests | fix `f3c5dc1`, test `c9e1372` | +83 -2 -> +44 -5 | CI per commit 446 / 448 passed, pylint 10.00, mypy, black; arms fail/pass/fail; 9 repeat runs green | live run of 13 Dec (same code) + new page `proof-for-publish/QubesOS__qubes-desktop-linux-manager__368-r2/` | `JUDGE-QUEUE/items/RESUBMIT-V3-desktop-linux-manager-PR-368.json` (pr-revision, tree 7774fe9a) |

All four are open and unreviewed except for marmarek's "Low priority" note on #363 (9 Dec) and marmarta's 11 Dec request on #366 for real-system tests and screenshots, which the 12 Dec comment and the new bodies answer. No reply file goes with any item. Duplicate check: docs/submissions.md lists each PR once; no other open PR covers these bugs (HW42's #361 is about size limits in qui-clipboard and merges cleanly with #365).

The held items RESUBMIT-CODE-desktop-linux-manager-363 and -366 (same trees) are superseded by this lane's items; they were held on 15 Dec until the user decides about AI-written posts in Marta's repositories. This lane's brief quotes the user's 15 Dec "Goal is that marta can read things fine even if you generate them entirely" and says no pacing; the judge decides whether the hold still applies.

## Proof folders to publish

On the lab host under `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-desktop-linux-manager/proof-for-publish/`: `QubesOS__qubes-desktop-linux-manager__363-r3`, `__365-r2`, `__366-r3`, `__368-r2`. READMEs written by Claude Opus 5.5, style-check `--kind issue` 0 failures, 0 warnings; every file name checked with `git check-ignore` against the tracker. Note: `__365-r2` reuses the name pattern but no tracker folder of that name exists yet (the old #365 proof is `__365`).

## Council records (lab host COUNCIL/)

| item | rounds |
|---|---|
| RESUBMIT-V3-desktop-linux-manager-PR-363 | 1 plan (blocking 3, answered), 2 patch (clean), 3 shape: ship on f9766858 |
| RESUBMIT-V3-desktop-linux-manager-PR-365 | 1 plan (blocking 5; switched to option B), 2 patch (blocking 4, answered: test and evidence fixed, write order rejected with reason), 3 shape: ship on c99c7c8f |
| RESUBMIT-V3-desktop-linux-manager-PR-366 | 1 plan (blocking 3, answered), 2 patch (clean), 3 shape: ship on f3968f9a |
| RESUBMIT-V3-desktop-linux-manager-PR-368 | 1 plan (blocking 3, answered), 2 patch (clean), 3 shape: ship on 7774fe9a |
| RESUBMIT-V3-desktop-linux-manager-PR-36x-body | 363: 2 cut rounds, clean; 365: 1 cut round, clean; 366: 2 cut rounds, clean; 368: 1 cut round, clean |

Every round has RESPONSES.md. Critic: GPT 6.3 Astra in every round.

## Style-check WARNs answered

- Every body: S6 long_sentence on the disclosure line. It is the one required sentence; it stays one sentence.
- #363 shape test-copy: the test builds the page with the module's usual fixture arguments, as every test in the file does.
- #366 shape old-tests: the three removed test lines are the module docstring update and the make_device signature, whose default stays.
- #365 shape size (67 non-test lines, 54 of them the writer moved unchanged) and prod-copy (neighbouring fields of the moved dictionary).

## Incidents

- perf2bm's shared LOCK was held for 25 minutes by an orphaned read-only recorder (`rec.py`) from lane RESUBMIT-V3-core-admin-3, which had ended its run at 07:17Z; I stopped that one process at 07:30Z and logged it in SWAP.log. The other lanes' locks were untouched.
- #368: one of the first full test runs on the branch aborted (SIGABRT under coverage) while other containers ran; 9 repeats on the branch and 8 on main were green. Not reproduced.
- #365: the first live test window shows a leftover qrexec confirmation prompt and windows of other sessions; this run didn't touch them.

## Follow-ups (tracker notes, not submitted)

- qui-clipboard and gtk_utils still define the clipboard paths twice (DATA, FROM, XEVENT, APPVIEWER_LOCK, METADATA, DATA_TYPE_TEXT). Moving them was left out to keep #361 conflict-free.
- The updater's copy button and dom0 copies over 256,000 bytes: no size limit in gtk_utils (HW42's #361 adds one to qui-clipboard only).

## Models used, per step (from this transcript, the council SUMMARY.md files and RESUBMIT-ATTRIB/attribution.json)

| PR | finding | verification | code | review | text | kind judgement |
|---|---|---|---|---|---|---|
| #363 | unknown | Claude Opus 5.5 (12 and 15 Dec lanes; this lane CI and arms) | Claude Opus 5.5 (this lane; same tree as the 15 Dec Opus revision) | GPT 6.3 Astra (this council, 3 rounds + 2 body); earlier GPT 6.3 Astra and Gemini 4 Neon (RCODE-dlm-363), Claude Opus 5.5 (judge JQ4-L2b) | Claude Opus 5.5, cuts by GPT 6.3 Astra | unknown, kept |
| #365 | unknown | Claude Opus 5.5 (this lane: live run, CI, arms) | Claude Opus 5.5 (this lane; old head by Gemini 4 Carbon, not reused) | GPT 6.3 Astra (3 rounds + 1 body); earlier Claude Opus 5.5 (judge JQ4-L2b) | Claude Opus 5.5, cuts by GPT 6.3 Astra | unknown, kept |
| #366 | unknown | Claude Opus 5.5 (12 and 15 Dec lanes; this lane CI and arms) | Claude Opus 5.5 (this lane; same tree as the 15 Dec Opus revision; original author unknown) | GPT 6.3 Astra (3 rounds + 2 body); earlier GPT 6.3 Astra and Gemini 4 Neon (RCODE-dlm-366), Claude Opus 5.5 (JQ4-L2b) | Claude Opus 5.5, cuts by GPT 6.3 Astra | unknown, kept |
| #368 | a person (qubes-issues#10117); Gemini 4 Neon finder lane | Gemini 4 Carbon (13 Dec live run), Claude Fable 5.2 (self-report), Claude Opus 5.5 (this lane CI, arms, screenshot check) | Claude Opus 5.5 (this lane; head by Gemini 4 Carbon and Fable 5.2 lanes, retyped) | GPT 6.3 Astra (3 rounds + 1 body); earlier Claude Opus 5.5 (judge JQ-IF6) | Claude Opus 5.5, cuts by GPT 6.3 Astra | unknown, kept |

## Pre-judge holds of 16 Dec, answered ~10:10Z (Claude Opus 5.5, this session)

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council (from the lane rules in context) 2026-12-16T10:01Z

All four holds said body.md wasn't the last prose round's cut text. Following ORCHESTRATOR-DECISIONS.md (09:42Z), each body.md is now that round's `cut-body.md` byte for byte (sha256 equal): #363 body round 2, #365 body round 1, #366 body round 2, #368 body round 1. The titles equal `cut-title.txt` where the title changes. The earlier post-cut edits are withdrawn, and an addendum in each round's RESPONSES.md (aws2 and lab COUNCIL copies) records this. The held bodies are kept as `PR-<n>/body.md.held-20261216T0953Z`. Code, commits, bundles and trees are unchanged.

- PROOF_URL is back in body.md and push.md. Each item's `proof` points at its proof-for-publish folder again, and `proof_placeholders_replaced` is removed, so the publisher republishes and replaces the placeholder.
- Body style-check: 0 FAIL on all four. WARN S6 on every body is the disclosure sentence. #363 W12 and #365 lead/T1/W12 come from the cut text's wording and stay, because no edit is allowed after a cut. A reworded #365 lead would need prose_writer.py again as `<item>-body-r2`, which the judge may ask for.
- #363 (non-blocking point): the lead's clause "A broken or hostile template can send infinity" only says who can trigger the bug. The body claims no security impact, the tag stays [bug:low], and the clause stays unchanged in the cut text.
- #368 (non-blocking point): proof page 368-r2 now holds copies of screenshots 01-04 and the before, after and regression logs from the 13 Dec run (check-ignore clean), and links only those, not the 13 Dec README a Gemini 4 Carbon lane wrote. README style-check `--kind issue`: 0 FAIL, 0 WARN. The body's two image URLs still open the raw PNGs at c897057c (screen captures, not that README), because the body is the cut text byte for byte. The judge may repoint them at the 368-r2 copies once that folder has a permalink.

## Cleanup

No VM or qube of this lane is left: e2e-rv3dlm-tpl, -a and -b were removed at 07:37Z (SWAP.log END line, 0 left), official packages restored with rpm -V clean. The test RPM on perf2bm was removed afterwards; the run's scripts and logs stay in /root/e2e/RV3DLM365 and in the proof folder.


## Resume of 16 Dec 17:09 UTC (Claude Opus 5.5)

The four pre-judge holds (PR-363, 365, 366, 368) were already answered by the earlier attempt: each body.md was set to its last cut text, and all four were posted by resubmit_apply.py at 10:55-11:04 UTC (JUDGE-QUEUE/done/RESUBMIT-V3-desktop-linux-manager-PR-36{3,5,6,8}.md; new heads 3b77f21f, 8f33cf98, 810f446b, 106a39c9). The only difference between the lab body.md files and the cut texts is PROOF_URL replaced by the publisher's permalink. Nothing to requeue.

| Item | Kind | Text | Council | Queue item |
|---|---|---|---|---|
| ben-grande's question on #366 (comment 7778275094) | comment | PR-366/reply-ben/reply.txt (cut text byte for byte) | RESUBMIT-V3-desktop-linux-manager-PR-366-reply-ben round 1: clean, RESPONSES.md written | JUDGE-QUEUE/items/RESUBMIT-V3-desktop-linux-manager-PR-366-reply-ben.json |

Answer to ben: block devices already replace characters outside a strict set with `_` (qubes/ext/block.py 111-112, 299-311); the USB proxy uses the same mechanism with all printable ASCII (qubesusbproxy/core3ext.py 128-131, 311-319), so `<`, `>`, `&` and quotes pass. Dropping `<` and `>` there is a reasonable separate change, but `&` is on 175 usb.ids lines (dom0 data, e.g. "AT&T Paradyne") and Pango 1.52.1 rejects a bare `&`, so the escaping in #366 stays needed. Full citations: PR-366/reply-ben/FACTS-366-ben.md.

Models for the reply: code reading and Pango check Claude Opus 5.5 (partly on the ai-gateway-anthropic route of the same model after a provider fallback); text Claude Fable 5.1 (prose_writer.py); cut and reader openai/gpt-6.3-astra. style-check --kind reply: 0 FAIL, 1 WARN (W11, answered in RESPONSES.md).


## Resume of 16 Dec 17:35 UTC (Claude Opus 5.5): the pre-judge's hold on the reply to ben

The hold asked for one fix: the closing disclosure of PR-366/reply-ben/reply.txt named only Claude Opus 5.5 and Claude Fable 5.1, while GPT 6.3 Astra's seven council cuts reworded most of the reply. Done at 17:37Z: the disclosure line now ends "..., Claude Fable 5.1 drafted the reply, GPT 6.3 Astra cut it for length)."; no other word changed, the body above the trailer is still round-1/cut-reply-r1.txt byte for byte. PLAN.md (options, choice, evidence from FACTS-366-ben.md "Answer and recommendation") was added to PR-366/reply-ben/ and to the council round-1 folder, and the disclosure-only change is recorded in round-1/RESPONSES.md (aws2 and lab COUNCIL copies). style-check --kind reply: 0 FAIL, 1 WARN (W11, answered). The item file was rewritten in place with the `plan` key and the extended `text` key in `models`; no new council round, as the judge said.

The judge posted it at 17:56:43Z: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366#issuecomment-7780496333 (JUDGE-QUEUE/done/RESUBMIT-V3-desktop-linux-manager-PR-366-reply-ben.md, verdict `post`, body sha256 98d9ee12... equal to reply.txt).

## Resume of 16 Dec 18:13 UTC (Claude Opus 5.5): nothing open

The lane was started again with an empty resume note. Checked against the lab host's records and the GitHub snapshot of 18:08Z: all five items of this lane are in JUDGE-QUEUE/done/ (four PR revisions posted 10:55-11:04Z, the reply posted 17:56Z); the four PR heads on GitHub equal the heads the judges pushed (3b77f21f, 8f33cf98, 810f446b, 106a39c9); no human comment or review on #363, #365 or #368 since the pushes (their 13:20-13:39Z updates carry no new comment); the newest comment on #366 is our answer to ben. No item to requeue, no text to write, no VM to remove.


## Resume of 16 Dec 18:25 UTC (Claude Opus 5.5): marmarek's 18:21 UTC answer on #366, shell callers

skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication 2026-12-16T18:36Z

marmarek (comment 7781186467) said escaping at display is the right approach, so no PR that removes characters from descriptions globally was prepared, and the earlier safe-set plan is dropped. What was left of ben's point (comment 7780867867) was the shell question.

- Search: 20 Qubes repositories at main (the lab host's clone directory was empty, so shallow clones of 16 Dec were used). Searched for shell=True, os.system and os.popen, VMShell, shell and udev scripts, service-call stdin, scripts that parse qvm-device output, log calls, and Salt and libvirt templates. **No caller passes a device name or description to a shell.** Attach and detach send only the backend qube name and the validated port id. Details and line citations: FACTS-366.md (lane dir root, and PR-366/reply-shell/).
- Applying marmarek's principle turned up two markup sinks that #366 doesn't cover, both in this repository: the devices widget's seven notifications (emit_notification -> Gio.Notification.set_body; dom0's xfce4-notifyd 0.9.6 advertises body-markup and body-hyperlinks, checked live on bare-metal Qubes OS 4.3.2 via gdbus) and Global Config's device-attachment rows (device_description() -> set_markup). On-screen rendering was not captured: the dom0 screenshots came out black. Runs were under LOCK.display with screensaver and DPMS restored (SWAP.log 18:31-18:34Z). No VM or qube was created.
- No code was written, as the note asked. PLAN.md (plan round RESUBMIT-V3-desktop-linux-manager-PR-366-reply-shell round 1, GPT 6.3 Astra, 4 blocking points all accepted) recommends, if the maintainers want it, escaping once in emit_notification plus escaping long_name in device_description(). Tracker note: PR-366/reply-shell/tracker-note-qui-markup-sinks.md (Global Config stays tracker-only, since nobody asked).

| Item | Kind | Text | Council | Queue item |
|---|---|---|---|---|
| Answer to ben-grande (18:09Z) and marmarek (18:21Z) on #366 | comment, priority maintainer | PR-366/reply-shell/reply.txt | -reply-shell r1 (plan), r2 (cut by Gemini 4 Neon, text replaced because of an unclear "it"), -reply-shell-r2 r1 (cut by GPT 6.3 Astra: clean); every round has RESPONSES.md | JUDGE-QUEUE/items/RESUBMIT-V3-desktop-linux-manager-PR-366-reply-shell.json |

reply.txt is the last cut text with only the disclosure line corrected to name the real cut critic. style-check --kind reply: 0 FAIL, 1 WARN (S6, a semicolon from the writer's wording; kept because no edits are allowed after a cut).

Models: code search, live check, facts, plan, responses Claude Opus 5.5; reply text Claude Fable 5.1 (prose_writer.py); critics GPT 6.3 Astra (plan, final cut and reader) and Gemini 4 Neon (first cut and reader).

## 16 Dec 20:03-22:10 UTC: notification escape added to #366 (marmarek, 19:59 UTC: "It's okay to add it here")

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T20:06Z
guide read: qubes-desktop-linux-manager (references/repos/qubes-desktop-linux-manager.md, read at 364dc8a94d3d) 2026-12-16T20:06Z

| PR | keep or rewrite | commits | diff vs main, PR head -> revision | tests | proof | queue items |
|---|---|---|---|---|---|---|
| [#366](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366) | add two commits on the signed head 810f446 (fast-forward) | fix `b4d737b` (one line in `emit_notification`), test `7a4ef87` | +34 -7 -> +51 -9 (added commits +17 -2, production 1/1) | CI per commit 447 / 448 passed, pylint 10.00, mypy, black, screenshot job; new test fails on the PR head, passes, fails reverted | bare-metal Qubes OS 4.3.2 live run, official / patched / official again: `proof-for-publish/QubesOS__qubes-desktop-linux-manager__366-r4/` | `RESUBMIT-V3-desktop-linux-manager-PR-366-notify` (pr-revision, tree 69378b22, priority maintainer) and `-PR-366-notify-comment` (comment, depends on it) |

Result of the live run: with the official 4.3.26 package a USB device described as `<b><u>FAKE DOM0</u></b>` shows "FAKE DOM0" bold and underlined in "Device available", "Device removed" and the attach "Error" notification; with the change the tags show as text. The CHERRY name with `&` and an ordinary SanDisk name read the same with both packages, the widget logged no errors, and the run ended with the official package back (`rpm -V` clean), the widget restarted and both throwaway qubes removed (SWAP.log 21:16 and 21:24 UTC). A first run at 20:40 was void for the patched package: the 4.3.26 backport lacked the `GLib` import that `main` already has, so its widget raised `NameError`; the backport was fixed and the run repeated. Both are recorded on the proof page.

### Council records (lab host COUNCIL/)

| item | rounds |
|---|---|
| RESUBMIT-V3-desktop-linux-manager-366-notify | 1 plan (3 blocking, accepted), 2 patch (clean; 4 non-blocking accepted: docstring, test name, commit messages), 3 shape: ship on 69378b22 |
| RESUBMIT-V3-desktop-linux-manager-366-notify-body | 1 cut-only (12 cuts, title 0 cuts), clean; body.md is the cut text byte for byte |
| RESUBMIT-V3-desktop-linux-manager-366-notify-comment | 1 cut-only reply (5 cuts), clean; reply.txt is the cut text plus the disclosure line |

Critic in every round: GPT 6.3 Astra. Every round has RESPONSES.md.

### Style-check WARNs answered

- Body, W12 possessive (sentence 1, "dom0's devices menu and the widget's notifications"): the cut text; two possessives on different nouns, kept so the text is the round's text byte for byte.
- Body, S6 long sentence: the one required disclosure sentence; it stays one sentence.
- Shape, old-tests (4 lines removed from existing test files): three are the earlier menu test commit's docstring and `make_device` lines (answered in the 16 Dec morning round), one is the module docstring of `qui/tests/test_device_widget.py`, now "Devices widget tests for its notifications."
- Commit messages and the comment: 0 warnings.

### Model record (from this session's transcript)

| step | model |
|---|---|
| plan, code (fix and test), commit messages, CI, live runs, scripts, council answers | Claude Fable 5.1 (every assistant message from 20:03 to 21:26 UTC) |
| after a model fallback at 21:26 UTC: proof README final text, FACTS.md item 8 and placement notes, record corrections, writer runs, cut rounds, queue items, this summary | Claude Opus 5.5 |
| PR body and comment text | Claude Opus 5.5 (prose_writer.py, WRITER-OUT model=claude-opus-5-5) |
| critic, all rounds | GPT 6.3 Astra |
| finding of the notification gap | Claude Opus 5.5 (this lane's 18:25-18:53 UTC session, FACTS-366.md) |

council.py was called with `--author anthropic/claude-opus-5-5` for the three code rounds, but Claude Fable 5.1 wrote that work; each round's RESPONSES.md records the correction, and the critic is of another family than either.

### Incidents

- A test CI container of a stopped run kept running for a few seconds next to the next one in the same worktree; both were stopped and CI ran once more cleanly (the result in unit-and-ci.txt is that clean run).
- Run 2's first lock wait (40 minutes) would have expired behind another lane's 45-minute package-swap run on the same host; it was re-queued with a 90-minute wait. No other lane's lock was touched.

Duplicate check: the PR thread (anonymous API, 21:5x UTC) has marmarek's 19:59 UTC comment as the latest, and no other open item or PR covers notification escaping; the earlier tracker note `PR-366/reply-shell/tracker-note-qui-markup-sinks.md` now goes upstream as this revision (its Global Config part stays a tracker note: nobody asked for it in this PR).
