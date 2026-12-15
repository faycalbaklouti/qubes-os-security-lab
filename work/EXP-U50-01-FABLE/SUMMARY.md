# EXP-U50-01-FABLE, 15 December 2026

Held for the orchestrator. The comment for QubesOS/qubes-issues#6768 and its proof folder are ready, but the council can't review the final text. Since 23:19:46 UTC `council.py` stops after round 3, and it refused round 5 with exit 4 and no critic run ("Hold the item for the orchestrator with the open points of the last round in SUMMARY.md and STATUS"). Round 4 ended blocking with eight points, about accuracy and test setup rather than the choice, and both valid critics chose the comment. Every point is accepted and fixed in the plan, the comment and the proof; `COUNCIL/EXP-U50-01-FABLE/round-4/RESPONSES.md` answers each. No item is in the judge queue. The prepared item is `queue-item.json` in this lane dir. The workaround test is finished, and nothing of this lane is left on any host.

## What goes where

One new comment on QubesOS/qubes-issues#6768: `texts/comment.md`, sha256 `70a6d8c6cd5da91acb97636c89620deb55c7eb85072fa65f2ac70d32a2cad133`. No new issue and no PR. A comment has no title, so the kind and priority `[sec:mid]` stay in `queue-item.json`. The comment links the proof README through the placeholder `TRACKER_SHA`, which the judge replaces after publishing `proof-for-publish/QubesOS__qubes-issues__6768-prompt-under-qube-popup/`.

Why a comment and not a PR: a qubes-gui-daemon fix (G) would have to restack when the prompt appears, and a qube with root can probably stall its own qubes-guid with half a message (source read, not tested). A qrexec-policy-agent fix (P) adds X11 stacking code to the agent and still leaves the prompt hidden. marmarek asks on #881 for a design question first. KWin: the comment gives the KDE result, says both designs work at the X level so they shouldn't depend on the window manager, and says plainly that neither was tested.

If the orchestrator releases the item without another round, the comment's disclosure line credits review to the round-4 critics of the plan (GPT 6.3 Astra and Gemini 4 Neon). A further round must add its critics to that line.

## Proof results

Run 2, cited in the comment: stock Qubes OS 4.3.2 with Xfce (qubes-gui-daemon-4.3.20-1.fc41, qubes-core-qrexec-dom0-4.3.15-1.fc41, xfwm4-4.18.0-4.fc41). It ran on the shared nested lab e2e1-lab2-dom0 (boot_id c9003412-a75d-4e74-b4a9-3f31cef0422d, dom0 KSM 0, host KSM 1) from 23:09:51 to 23:18:19 UTC with RUN_EXIT=0, under that lab's LOCK and LOCK.display. Both bare-metal hosts were held by other jobs (Lab state below).

| Setting | Popup shown | Prompt fully covered at Enter | Prompt focused at Enter | Copy approved |
|---|---|---|---|---|
| stock | before the call | 5 of 5 | 5 of 5 | 5 of 5 |
| stock | after the prompt took focus | 5 of 5 | 5 of 5 | 5 of 5 |
| gui-override-redirect disabled | before the call | 0 of 5 | 5 of 5 | 5 of 5 |
| gui-override-redirect disabled | after the prompt took focus | 0 of 5 | 0 of 5 | 0 of 5 |

With the workaround and the popup shown after the prompt, the popup took the focus as a normal window, so Enter went to the qube and the prompt stayed open until the cleanup closed it with Escape.

Run 1 (bare metal perf2bm, KSM off, 15 Dec 13:02 UTC): stock 10 of 10 approved, 8 measured fully covered and focused, 2 checker crashes before the checker fix. Workaround one trial per mode, with the same outcomes as run 2, before the harness hung on the open prompt. KDE (EXP-U65, Claude Opus 5.5, nested lab with dom0 KSM off): 10 of 10 approved when KWin focused the covered prompt, 0 of 5 when KWin marked it demanding attention, three controls as expected. KDE plain-window checks (EXP-U65-ver, Gemini 4 Carbon): a qube override-redirect window stays above a dom0 keep-above window in both map orders; closing a first GTK dialog focuses the next at focus stealing prevention Low and Medium, at High none.

Full-screen captures checked by eye: run 1 stock after-1 and workaround before-1 (the pair in the README), run 2 stock after-3 and workaround after-2. They show only role names and no other job's windows.

Not tested: either design; the qubes-guid stall (source only); the real prompt with KWin focus stealing prevention High; denying a first real prompt on KDE; the device-attach prompt; the qubes.InputMouse call itself (only its rule, read from the policy files of both labs).

## Council record

| Round | Artifact | Author | Critics with a valid critique | Result |
| --- | --- | --- | --- | --- |
| 1 | plan | Claude Opus 5.5 | none | incomplete |
| 2 | plan with prototype | Claude Opus 5.5 | GPT 6.3 Astra, Gemini 4 Neon | no SUMMARY.md |
| 3 | plan G | Claude Fable 5.2 | Claude Opus 5.5 (chose C), Gemini 4 Carbon (kept G) | blocking, 5; answered in round-3/RESPONSES.md, choice C |
| 4 | plan C | Claude Opus 5.5 | GPT 6.3 Astra, Gemini 4 Neon (Gemini 4 Carbon timed out) | blocking, 8; answered in round-4/RESPONSES.md (this run) |
| 5 | final comment, with the arbiter question | Claude Opus 5.5 | not run: council.py round cap (MAX_ROUND = 3, since 23:19:46 UTC) | none |

Files: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/EXP-U50-01-FABLE/round-1` to `round-4` and aws2 `/srv/lanes/council/EXP-U50-01-FABLE/`. The run-8 draft of the round-4 responses is kept as `round-4/RESPONSES.draft-run8.md`; it named a repeat run that never happened. The round-5 inputs prepared for the council are `ctx-r5/` and the lane dir's `PLAN.md`.

What the orchestrator needs to decide: allow a round 5 on `texts/comment.md` (the command is in NOTES.md), or release the item as it is. No point of round 4 is open in the sense of a disagreement; what is missing is a council check of the revised text.

## Style check

`style-check --kind comment --repo QubesOS/qubes-issues --sec texts/comment.md`: 0 failures, 0 warnings. Four `[low]` INFO notes are passives whose subject is the topic ("was fully covered", "was never covered", "is already shown") and one "That" that refers to the previous sentence's agent; all kept.

`style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab --sec README.md` on the proof README: 0 failures, 0 warnings, INFO notes only. Against `QubesOS/qubes-issues` the same check also asks for the issue template headings and a last line of exactly `Written with AI assistance.`; neither applies to a tracker proof page, which ends with its Models used line and that disclosure.

## Earlier items and duplicates

No earlier queue item exists for EXP-U50, EXP-U65 or #6768 (JUDGE-QUEUE items, claimed, done, held and prejudge checked at 22:10 UTC on 15 Dec), so nothing is superseded. Nothing of ours covers it: tracker docs/submissions.md (tracker HEAD 16daf53b), GITHUB-SNAPSHOT (taken 21:43:29Z) and RESUBMIT-20261214/ACTIONS.md have no entry for #6768. The orchestrator's search found no PR for #6768 in org:QubesOS, and the issue's API record (open, 10 comments, last update 2026-02-06T14:04:35Z, read 15 Dec about 22:35 UTC) shows no activity since ben-grande's comment. Our QubesOS/qubes-gui-daemon#193 and #201 are unrelated to this fix and aren't mentioned; this lane changes no code, so it doesn't conflict with RESUBMIT-CODE-gui-daemon. EXP-U50-02 stays in the tracker. The finder proof folders (EXP-U50/proof-for-publish/QubesOS__qubes-core-qrexec__prompt-hidden-by-qube-popup, EXP-U65/proof-for-publish/QubesOS__qubes-desktop-linux-kde__kde-plasma-dom0-checks) are not needed for this comment; the new proof folder carries the data it cites.

## Lab state and host notes

This lane removed everything it created. On every host the run's own teardown removed both test qubes, the policy file `/etc/qubes/policy.d/29-e2e-prompt-check.policy` and `/var/tmp/e2e-prompt-check`, and wrote an END line saying "left on the host: nothing" to `/root/e2e/SWAP.log`. `rpm -V qubes-gui-daemon qubes-core-qrexec-dom0` showed only the `.......T.` timestamp on `/etc/qubes-rpc/policy.RegisterArgument` before and after on every host; it was there before this lane. No package was changed and no VM of this lane is left. The details, with boot IDs, are in NOTES.md.

For the orchestrator, host problems not caused by this lane:

- perf2bm: both `/root/e2e/LOCK` and `/root/e2e/LOCK.display` have been held since about 16:23 UTC by RESUBMIT-CODE-core-admin-client-w2a. Its `e541.sh` (pid 3089793, cwd `/root/e2e/RESUBMIT-CODE-core-admin-client-w2a`) holds the locks on fd 9 and 8 and ended with `=== done` at 16:23:51, but it restarted `qvm-start-daemon --all --watch` (pid 3089801) as a child that inherited those fds, so the locks never got released. I didn't touch it; stopping that daemon would stop the GUI launcher of that desktop session.
- e2e1-lab2-dom0: the desktop session runs no `qvm-start-daemon --all --watch` (only `watch-screen-layout-changes` since 12 Dec 11:37), so newly started qubes get no GUI daemon. A stale prompt of a qube that no longer runs (source e2e-u54-fw, no target preselected) was on its screen until my run closed it with Escape, and two widget crash dialogs (qui-updates, qui-domains, asyncio LimitOverrunError) covered the screen until I closed them with Escape (logged in SWAP.log). My run started the GUI daemon only for its own test qube.
- perf3bm was held by REV-2071-DEEPLOW (a 3 h sleep under both locks from 22:10 UTC). e2e1-lab3-dom0 couldn't start a second fedora-44-xfce qube (qrexec timeout, 655 MiB free); that attempt cleaned up and is discarded.

## Model record

Counted from the assistant `message_end` entries of `/srv/lanes/EXP-U50-01-FABLE/attempt-1/out.jsonl` to `attempt-9/out.jsonl` and `out.jsonl` (this run, attempt 10), and from the finder and verifier summaries. Requests that failed without output are not credited.

| Step | Models |
| --- | --- |
| Finding, Xfce (EXP-U50) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), 368 of 368 assistant messages |
| Finding, KDE (EXP-U65) | Claude Opus 5.5, 240 of 240 |
| Verification (EXP-U50-ver, EXP-U65-ver) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) and Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`, the refusal fallback that ran the live checks); one `ai-gateway-anthropic/claude-opus-5-5` retry turn in EXP-U65-ver declined with no tool call |
| Plans | rounds 1 and 2: Claude Opus 5.5 (attempt 1 from its message 31); round 3: Claude Fable 5.2 (`anthropic/claude-fable-5-2`, attempt 2); round 4: Claude Opus 5.5 (attempt 8); round 5: Claude Opus 5.5 (attempt 10) |
| Prototype G and its trials (not submitted, not cited) | Claude Opus 5.5 (attempt 1), Claude Fable 5.2 (attempt 2) |
| Run 1 harness and launch (bare metal) | Claude Opus 5.5, direct and `ai-gateway-anthropic/claude-opus-5-5` routes (attempt 8) |
| Run 1 recovery and cleanup | GPT 6.3 Astra (`openai/gpt-6.3-astra`, attempt 9) |
| Run 2 harness fixes, the lab runs and the summaries | Claude Opus 5.5 (attempt 10) |
| Text: comment, proof README, PLAN round 5, RESPONSES rounds 4 and 5, this summary | Claude Opus 5.5 (attempt 10); the writer gate found no Fable model (family.note, 22:06:23Z) |
| Council critics | round 2: GPT 6.3 Astra and Gemini 4 Neon; round 3: Claude Opus 5.5 and Gemini 4 Carbon (GPT 6.3 Astra and Gemini 4 Neon failed); round 4: GPT 6.3 Astra and Gemini 4 Neon (Gemini 4 Carbon timed out); round 5 not run |
| Records and recovery in earlier attempts | GPT 6.3 Astra (attempts 2 and 9), Claude Opus 5.5 and Claude Fable 5.1 (`anthropic/claude-fable-5-1`, attempt 5, read-only work) |

Assistant messages per attempt: 1: fable-5-2 30, opus-5-5 134, ai-gateway opus-5-5 9. 2: fable-5-2 139, opus-5-5 50, gpt-6.3-astra 62, ai-gateway fable-5-2 8, ai-gateway opus-5-5 1. 3 and 4: fable-5-2, errors only. 5: fable-5-1 26, opus-5-5 64, gpt-6.3-astra 3, ai-gateway opus-5-5 22, ai-gateway fable-5-1 5. 6 and 7: errors only. 8: opus-5-5 60, ai-gateway opus-5-5 14. 9: opus-5-5 13, gpt-6.3-astra 40. 10 (this run): opus-5-5 142, ai-gateway-opus-5-5 36 (to about 23:25 UTC; the retry engine moved the session to the ai-gateway route at about 23:05 UTC).
