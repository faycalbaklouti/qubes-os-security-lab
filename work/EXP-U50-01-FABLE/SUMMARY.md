# EXP-U50-01-FABLE, 16 December 2026

Held for the orchestrator. The comment for QubesOS/qubes-issues#6768 and its proof folder are ready, but the last council round wasn't clean. Round 5 was the final round the orchestrator granted (GRANT-ROUND-5, 15 Dec 23:28Z). Its one critic, GPT 6.3 Astra, chose the comment (option C) again and found three blocking points, all about how exact the text is. Every point is accepted and fixed in `texts/comment.md` and the proof README, with the nine non-blocking points as well. `COUNCIL/EXP-U50-01-FABLE/round-5/RESPONSES.md` answers each one. No council round has checked the revision, and as the grant says, no further round was run. Nothing is in the judge queue: the prepared item is `queue-item.json` in this lane dir, marked HELD.

## Open points (round 5, fixed but not re-reviewed)

1. The opening said "I reproduced it on stock R4.3" before the shipped sys-usb rule, although both desktop tests used a custom Filecopy rule. It now reads "I reproduced it on R4.3 with stock packages and a test rule that preselects a target." The sys-usb sentence adds "I didn't test that call".
2. The workaround sentence covered both desktops. It's now limited to Xfce ("On Xfce, the prompt stayed uncovered in all 10 trials after ...") and adds "I didn't try this workaround on KDE."
3. The fold's full package versions weren't on any page the critic saw. They come from run 2's `run.log` (lines 3, 4 and 7), and the proof README now gives them too.

What the orchestrator needs to decide is one of two things. It can allow a round 6 on the revision: write `/srv/lanes/council/EXP-U50-01-FABLE/GRANT-ROUND-6` on aws2, then run `bash /srv/lanes/EXP-U50-01-FABLE/work/r11/council-r6.sh` there (a copy is in this lane dir's `harness/`). Or it can release the revision as it is; a judge would then have to run that round first (JUDGE-QUEUE README, processing step on the council record).

## What goes where

One new comment on QubesOS/qubes-issues#6768: `texts/comment.md`, sha256 `69a16617199aa6f6cc793c2eaaf1b8e8e1b94b524c9d6fbf52a7a180cf64c6cb`, the revision that answers round 5. The text round 5 judged is kept as `texts/comment.round5.md` (sha256 `4d93dc24f8493910068f6161c31015f9f9f1e4837e20afc59356b955804986f0`), and the round-4 text as `texts/comment.prev-r10.md`. No new issue and no PR. A comment has no title, so the kind and priority `[sec:mid]` stay in the queue item. The comment links the proof README through the placeholder `TRACKER_SHA`, which the judge replaces after publishing `proof-for-publish/QubesOS__qubes-issues__6768-prompt-under-qube-popup/` (README sha256 `c12fa025fc1c8a038c103b16237450056d886316bfc00d4b9ba009fd53822c7f`).

Why a comment and not a PR: a qubes-gui-daemon fix (G) would have to restack when the prompt appears, because the existing screen locker check runs only when a qube maps a popup, and a qube with root can probably stall its own qubes-guid with half a message (source read, not tested). A qrexec-policy-agent fix (P) adds X11 stacking code to the agent and still leaves the prompt hidden. marmarek asks on #881 for a design question first. KWin: the comment gives the KDE result (Enter approved the covered prompt whenever KWin focused it) and says plainly that neither design was tested, on Xfce or on KDE. The earlier guess that neither design would depend on the window manager is gone, as round 5 asked, because nothing tested it.

## Proof results

Run 2, cited in the comment: stock Qubes OS 4.3.2 with Xfce (qubes-gui-daemon-4.3.20-1.fc41, qubes-core-qrexec-dom0-4.3.15-1.fc41, xfwm4-4.18.0-4.fc41) on the shared nested lab e2e1-lab2-dom0 (boot_id c9003412-a75d-4e74-b4a9-3f31cef0422d, dom0 KSM 0, host KSM 1), 15 Dec 23:09:51 to 23:18:19 UTC, RUN_EXIT=0, under that lab's LOCK and LOCK.display. Both bare-metal hosts were held by other jobs then.

| Setting | Popup shown | Prompt fully covered at Enter | Prompt focused at Enter | Copy approved |
|---|---|---|---|---|
| stock | before the call | 5 of 5 | 5 of 5 | 5 of 5 |
| stock | after the prompt took focus | 5 of 5 | 5 of 5 | 5 of 5 |
| gui-override-redirect disabled | before the call | 0 of 5 | 5 of 5 | 5 of 5 |
| gui-override-redirect disabled | after the prompt took focus | 0 of 5 | 0 of 5 | 0 of 5 |

With the workaround and the popup shown after the prompt, the popup took the focus as a normal window, so Enter went to the qube and the prompt stayed open until the cleanup closed it with Escape. Run 2's log reads the shipped rules with a preselected target from the test system, including `qubes.InputMouse * sys-usb dom0 ask default_target=dom0` in `/etc/qubes/policy.d/50-config-input.policy` and three Whonix `@dispvm` rules.

Run 1 (bare metal perf2bm, KSM off, 15 Dec 13:02 UTC): stock 10 of 10 approved, 8 measured fully covered and focused, 2 checker crashes before the checker fix. Workaround one trial per mode with the same outcomes as run 2, before the harness hung on the open prompt. The README's two full-screen captures come from run 1.

KDE (EXP-U65 by Claude Opus 5.5, nested lab with dom0 KSM off, KDE Plasma 6.4.4, kwin_x11): 10 of 10 covered prompts approved when KWin focused them (f01 to f03, and f07, f08 after a click on the qube window: the first prompt after the policy agent started; c01 to c05: a second prompt right after the user approved the first in view), 0 of 5 when KWin only marked the prompt as demanding attention (n01 to n05), three controls as expected (f04 to f06). Widened trigger (EXP-U65-ver, Gemini 4 Carbon, plain GTK dialogs, not the real prompt): closing a first dialog with Escape, Cancel or the title-bar close button focuses the next one at focus stealing prevention Low (the default) and Medium, not at High and not after a click on another window. The README says denying a first prompt "probably" hands the focus on, since that wasn't run with the real prompt. A qube override-redirect window stayed above a dom0 keep-above window in both map orders (stacking check).

Not tested: either design; the qubes-guid stall (source only); the real prompt with KWin focus stealing prevention High; denying a first real prompt on KDE; the device-attach prompt; the qubes.InputMouse call itself (only its rule, read from the policy files).

## Style check

`style-check --kind comment --repo QubesOS/qubes-issues --sec texts/comment.md` on the revision: 0 failures, 1 warning, 513 visible words. The warning is S6 (long sentence) on the closing `Written with AI assistance (...)` line. It stays one sentence because that is the prescribed form for a comment's disclosure, and it has to name every step and model. The INFO notes are three passives or states whose subject is the topic ("was fully covered", "stayed uncovered", "is already shown") and one six-word subject, "The keep-above part of DemiMarie's plan", which names the referent round 5 asked for; all kept. The round-5 text had the same result (0 failures, the same warning).

`style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab --sec README.md` on the proof README: 0 failures, 1 warning, the same S6 note on its `Models used:` line, kept for the same reason. INFO notes only otherwise (passives with the topic as subject, pronoun links, a heavy subject in the KDE workaround sentence, and "make the call", which is the usual qrexec wording).

## Earlier items and duplicates

Re-checked 15 Dec about 23:41 UTC: no item for EXP-U50, EXP-U65 or #6768 in JUDGE-QUEUE items, claimed, done, held, held-archive, held-released, prejudge or verdicts, so nothing is superseded. Tracker docs/submissions.md (tracker HEAD 32b422b2, 23:30 UTC) and GITHUB-SNAPSHOT (taken 22:47:31Z) have no entry for #6768; our related items there are QubesOS/qubes-gui-daemon#193 and QubesOS/qubes-issues#11351, which are about other cases and aren't mentioned. Live #6768 record (anonymous API, about 23:41 UTC): open, not locked, 10 comments, updated_at 2026-02-06T14:04:35Z, labels C: gui-virtualization, ux, P: default, x11-specific. This lane changes no code, so it doesn't conflict with RESUBMIT-CODE-gui-daemon. EXP-U50-02 (screensaver redraw after an xfwm4 restart) is non-security and stays in our tracker.

## Lab state

This lane removed everything it created. Checked again at the start of attempt 11 (15 Dec about 23:30 UTC): no test qube, no `/etc/qubes/policy.d/29-e2e-prompt-check.policy` or `29-e2e-popup-check.policy`, no `/var/tmp/e2e-prompt-check` and no process of this lane on e2e1-lab2-dom0, e2e1-lab3-dom0, perf2bm or perf3bm; lab2's SWAP.log ends this lane's entries with END "left on the host: nothing" (23:18:19Z). No package was changed by this lane; `rpm -V qubes-gui-daemon qubes-core-qrexec-dom0` showed only the `.......T.` timestamp on `/etc/qubes-rpc/policy.RegisterArgument`, before and after, on every host, which predates this lane. The host problems of other jobs found in attempt 10 (perf2bm locks kept by an inherited file descriptor of RESUBMIT-CODE-core-admin-client-w2a's `qvm-start-daemon --all --watch`, lab2's desktop session without a GUI launcher, stale widget crash dialogs) are in NOTES.md and weren't touched again.

## Council record

| Round | Artifact | Author | Critics with a valid critique | Result |
| --- | --- | --- | --- | --- |
| 1 | plan | Claude Opus 5.5 | none | incomplete |
| 2 | plan with prototype | Claude Opus 5.5 | GPT 6.3 Astra, Gemini 4 Neon | no SUMMARY.md |
| 3 | plan G | Claude Fable 5.2 | Claude Opus 5.5 (chose C), Gemini 4 Carbon (kept G) | blocking, 5; answered in round-3/RESPONSES.md, choice C |
| 4 | plan C | Claude Opus 5.5 | GPT 6.3 Astra, Gemini 4 Neon (both chose C; Gemini 4 Carbon timed out) | blocking, 8; answered in round-4/RESPONSES.md |
| 5 | the comment (sha256 4d93dc24...) | Claude Opus 5.5 | GPT 6.3 Astra (chose C) | blocking, 3; answered in round-5/RESPONSES.md, fixed in the revision (sha256 69a16617...) |

Files: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/EXP-U50-01-FABLE/round-1` to `round-5` and aws2 `/srv/lanes/council/EXP-U50-01-FABLE/`. Round 5's inputs were the comment, PLAN.md, round-4/RESPONSES.md, the proof README, `ctx-r5/` (maintainer statements, run-2 trials, the model record, the qubes-gui-daemon source excerpt on the screen locker check) and the three KDE trial files. Before round 5, attempt 11 brought the round-4 responses and PLAN.md in line with the final wording. It added a section on the five text changes since round 4 and corrected the screen locker sentence after reading `handle_map()` and `restack_windows()` in qubes-gui-daemon 4d8c2519.

## Model record

Counted from the assistant `message_end` entries, without error stops, of `/srv/lanes/EXP-U50-01-FABLE/attempt-1/out.jsonl` to `attempt-10/out.jsonl` and `out.jsonl` (attempt 11, this run), and from the finder and verifier summaries.

| Step | Models |
| --- | --- |
| Finding, Xfce (EXP-U50) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), 368 of 368 assistant messages |
| Finding, KDE (EXP-U65) | Claude Opus 5.5, 240 of 240 |
| Verification (EXP-U50-ver, EXP-U65-ver) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) and Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`, the refusal fallback that ran the live checks); one `ai-gateway-anthropic/claude-opus-5-5` retry turn in EXP-U65-ver declined with no tool call |
| Design analysis and plans | round 3 plan and the first read of the blocking read path in qubes-guid: Claude Fable 5.2 (`anthropic/claude-fable-5-2`, attempt 2); plans of rounds 1, 2, 4 and 5 and the later source reads: Claude Opus 5.5 (attempts 1, 2, 8, 10, 11) |
| Prototype G and its trials (not submitted, not cited) | Claude Opus 5.5 (attempt 1), Claude Fable 5.2 (attempt 2) |
| Run 1 harness and launch (bare metal) | Claude Opus 5.5, direct and `ai-gateway-anthropic/claude-opus-5-5` routes (attempt 8) |
| Run 1 recovery and cleanup | GPT 6.3 Astra (`openai/gpt-6.3-astra`, attempt 9) |
| Run 2 harness fixes, the lab runs and the summaries | Claude Opus 5.5 (attempt 10) |
| Text: the comment, the proof README, PLAN.md, RESPONSES of rounds 4 and 5, this summary | Claude Opus 5.5 (attempt 10 on the direct route, attempt 11 on `ai-gateway-anthropic/claude-opus-5-5`); the writer gate found no Fable model (family.note, 22:06:23Z and 23:28:19Z) |
| Council critics | round 2: GPT 6.3 Astra and Gemini 4 Neon; round 3: Claude Opus 5.5 and Gemini 4 Carbon (GPT 6.3 Astra and Gemini 4 Neon failed); round 4: GPT 6.3 Astra and Gemini 4 Neon (Gemini 4 Carbon timed out); round 5: GPT 6.3 Astra |
| Records and recovery in earlier attempts | GPT 6.3 Astra (attempts 2 and 9); Claude Fable 5.1 (`anthropic/claude-fable-5-1`, attempt 5) only read files and isn't credited |

Assistant messages per attempt (error stops left out): 1: fable-5-2 29, opus-5-5 96. 2: fable-5-2 125, opus-5-5 34, gpt-6.3-astra 54. 3: fable-5-2 5. 4: fable-5-2 2. 5: fable-5-1 15, opus-5-5 49, ai-gateway opus-5-5 18. 6: none. 7: opus-5-5 5. 8: opus-5-5 44, ai-gateway opus-5-5 2. 9: opus-5-5 11, gpt-6.3-astra 38. 10: opus-5-5 131, ai-gateway opus-5-5 38. 11 (this run): ai-gateway opus-5-5 only, about 50 up to 23:50 UTC. No step is credited to the short Fable 5.2 messages of attempts 3 and 4.

The comment's closing line follows this record: "finding by Claude Opus 5.5, verification by Gemini 4 Neon and Gemini 4 Carbon, design analysis by Claude Fable 5.2 and Claude Opus 5.5, tests by Claude Opus 5.5 and GPT 6.3 Astra, text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5". Round 5 checked it against `ctx-r5/model-record-r5.md` and found it matched. A round 6 by a critic not yet named there would have to be added.
