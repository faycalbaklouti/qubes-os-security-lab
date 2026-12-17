# EXP-U50-01-FIX, 17 December 2026

Held for the orchestrator. The fix marmarek preferred on [QubesOS/qubes-issues#6768](https://github.com/QubesOS/qubes-issues/issues/6768#issuecomment-7802721912) is written, tested and proven on bare metal, and the PR and the reply on #6768 are prepared. But the code's council used its three rounds: round 3, the shape review, said "shrink" with two blocking points. Both are fixed in the final tree 7e7af6c7 with a test each, and that tree needs a shape round 4 before the PR can be queued. Nothing is in JUDGE-QUEUE; both items are in this lane dir, marked HELD.

## What the orchestrator decides

1. Grant round 4: write `/srv/lanes/council/EXP-U50-01-FIX/GRANT-ROUND-4` on aws2 and run `bash /srv/lanes/EXP-U50-01-FIX/work/council-r4.sh` there (copy in this lane dir). The script checks that the branch tree is still 7e7af6c7 and runs `council.py --kind shape` on the two patches with `shape-context-r4.md`.
2. If round 4 says ship: publish `proof-for-publish/QubesOS__qubes-core-qrexec__prompt-wait-while-covered/`, fill PROOF_URL in `texts/pr-body.md`, and copy `queue-item-pr.json` and `queue-item-reply.json` to JUDGE-QUEUE/items as `EXP-U50-01-FIX-pr.json` and `EXP-U50-01-FIX-reply.json`. Both carry `"priority": "maintainer"`; the reply `depends_on` the PR item and has the PR_URL placeholder. The bundle (sha256 fccb109b...) holds exactly the reviewed tree.
3. If round 4 asks for changes: the code goes back to a Claude implementation lane; the PR text then needs a new round too.
4. The PR body's closing sentence and the proof README's model line say GPT 6.3 Astra reviewed the final tree. That becomes true only when round 4 runs with GPT 6.3 Astra (council.py picks it first). If another model answers round 4, both lines need that model's name, and the body change needs its own text round.

## The change

- Branch `fix/prompt-wait-while-covered` on QubesOS/qubes-core-qrexec main af105736: e03df8f (fix), a9b0d8e (tests), tree 7e7af6c7a0b40073c296b864dd6ac28127184c67. Bundle `bundle/prompt-wait-while-covered.bundle` (needs af105736). Author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned.
- Title: `Restart the prompt's wait when a qube window covers it [sec:mid]`, the kind and priority judged for the finding.
- What it does: OK and Enter stay disabled while a qube window outside a window manager frame, such as a popup, covers any part of the prompt, and the one-second wait starts again once it's gone, also when it came and went between two checks. Cancel and Escape keep only the focus wait. The agent follows the top-level windows with xcffib (new runtime dependency python3-xcffib, in the RPM spec, Debian python3-qrexec, Arch depends and CI).
- Security grounds, in the PR's first lines: a compromised qube can cover the dom0 confirmation prompt for its own call with an override-redirect popup while the prompt keeps the focus, and the user's next Enter approves the call to the preselected target (needs an `ask` rule with `default_target=`, such as sys-usb's `qubes.InputMouse` rule or Whonix's `@dispvm` rules). Shown: 10 of 10 covered prompts approved with the official package, none with the change.

## Results

Final bare-metal run on perf3bm (Qubes OS 4.3.2, Xfce, real Xorg :0, KSM off: ksm=0 in every log line, boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd), 17 Dec 16:33 to 16:40 UTC, on the final tree's fix commit (agent module sha256 e80b5051..., byte for byte the fix commit's), against the official signed qubes-core-qrexec-4.3.15-1.fc41 (module 2b923f28..., the same prompt code as main):

| trial (count) | official 4.3.15 | patched 4.3.15 |
|---|---|---|
| popup before the call, Enter 1.5 s after focus (5) | 100% covered and focused; approved 5 of 5 | Enter did nothing 5 of 5; Escape refused 5 of 5 |
| popup right after focus, Enter at 1.5 s (5) | approved 5 of 5 | Enter did nothing 5 of 5; Escape refused 5 of 5 |
| popup gone, Enter 0.4 s after, again at 1.5 s (5) | first Enter approved 5 of 5 | first Enter ignored, second approved, 5 of 5 |
| no popup, Enter (3) | approved 3 of 3 | approved 3 of 3 |
| no popup, Escape (3) | refused 3 of 3 | refused 3 of 3 |

"Approved" is the policy daemon's `allowed to vault-test` plus the file in vault-test; "refused" is `denied` and nothing arrived. The policy agent had 14 open descriptors before and after each arm's 21 trials, none on the lab locks. Whole-screen captures checked by eye: OK enabled 0.4 s after the popup went away with the official package, greyed out with the change, enabled again at 1.5 s; the covered prompt shows only in the taskbar. Video: none, since the captures and per-trial records show the sequence and the keys come from XTEST, with each key press recorded in the trial's check.json.

A scratch test on the final tree (not in the PR) kept a qube window over the prompt and moved the prompt clear of it: OK stayed disabled right after the move and came back after a fresh wait (logs/scratch-move-prompt.log, copied to the proof page). It backs the PR sentence about moving the prompt.

Unit tests (Fedora 41 container, the .gitlab-ci.yml packages plus python3-xcffib): main 404 passed, fix commit 404, head 411; lint (black 26.5.1, pylint) clean on all three; vim and fuzz jobs pass. The seven new tests fail on main and with the fix reverted (six on behaviour, one on the missing `can_confirm()`). With only `_clicked_ok()` reverted, the confirmation-window test fails; with round 3's agent, the lowered-popup test fails.

## Council record

| Round | Kind | Critic | Result | Answers |
|---|---|---|---|---|
| 1 | plan | GPT 6.3 Astra | blocking, 4 points (chose option A, scope S1) | round-1/RESPONSES.md: 3 fixed, 1 answered with evidence |
| 2 | patch | GPT 6.3 Astra | blocking, 5 points | round-2/RESPONSES.md: 4 fixed in the owner, 1 is the live proof |
| 3 | shape on tree ceb0e83b | GPT 6.3 Astra | shrink, 2 points | round-3/RESPONSES.md: both fixed in tree 7e7af6c7 |
| 4 | shape on tree 7e7af6c7 | - | needs GRANT-ROUND-4 | - |
| reply round 1 | reply | GPT 6.3 Astra (cut and reader) | clean | 4 cuts taken; `texts/reply.md` is the cut text |
| body round 1 | prose (body and title) | GPT 6.3 Astra (cut and reader) | clean | 13 cuts; the cut text taken with three restorations (security grounds twice, accuracy once) and one deletion the reader asked for; round-1/RESPONSES.md |
| body round 2 | prose on the exact text after round 1 (with the issue line changed to `Related to`) | GPT 6.3 Astra (cut and reader) | clean | 6 cuts; the cut text taken with one restoration (the security grounds' "what was shown", which the style check needs); round-2/RESPONSES.md. `texts/pr-body.md` is that text. |

Files: aws2 `/srv/lanes/council/EXP-U50-01-FIX*`, lab host `COUNCIL/EXP-U50-01-FIX*`.

## Model record

| Step | Model | Source |
|---|---|---|
| Finding (Xfce and KDE) | Claude Opus 5.5 | EXP-U50-01-FABLE model record |
| Verification of the finding | Gemini 4 Neon, Gemini 4 Carbon | EXP-U50-01-FABLE model record |
| This lane: plan, code, tests, harness changes, builds, runs, proof README, notes | Claude Opus 5.5 (`anthropic/claude-opus-5-5`): all 288 assistant messages of this session's transcript, no refusal fallback | /srv/lanes/EXP-U50-01-FIX/out.jsonl |
| PR body and reply | Claude Opus 5.5, through prose_writer.py (the writer gate found no Fable model) | prose_writer output lines |
| Reviews | GPT 6.3 Astra: rounds 1 to 3 of the code, the reply round, the body round | council SUMMARY.md files |

## Style checks

- PR body (`--kind pr-body` with the title, final text after body round 2): 0 failures, 1 warning. S6 long sentence: the closing `Written with AI assistance: ...` sentence, which must be one sentence naming the writing and reviewing models; kept.
- PR title: 54 characters before the tag (checked with the body).
- Reply on #6768 (`--kind comment`): 0 failures, 0 warnings.
- Commit messages e03df8f and a9b0d8e (`--kind commit-msg`): 0 failures, 0 warnings each.
- Branch (`--kind shape`): 0 failures, 2 warnings. Size, 182 non-test lines: each part answers a case that failed without it (the X connection and events, the window model, the second wait, the synchronous check on OK and Enter), reasons in NOTES.md and round-2/round-3 RESPONSES.md; round 4 judges it. Private names in 9 added test lines: `_simulate_focus`, `_rpc_window`, `_rpc_ok_button`, `_rpc_combo_box`, `_confirmed` and `_rpc_cancel_button` are the existing fixtures' members that main's tests already use (12, 2, 9, 3, 7 and 2 times).
- Proof README (`--kind issue --sec`): 0 failures, 1 warning. S6 long sentence: the per-step `Models used:` line, one line by the proof-page convention; kept.
- Outputs in checks/.

## Duplicate search

Not a duplicate (17 Dec about 14:35 UTC, #6768 and qubes-core-qrexec checked again at about 16:50 UTC): #6768 had no comment after marmarek's 10:18 UTC one and no linked PR; no qubes-core-qrexec PR by anyone mentions the prompt's focus wait or #6768; our 8 qrexec PRs are about other code; no JUDGE-QUEUE item or docs/submissions.md row covers it.

## Hosts

- perf3bm: SWAP.log START 16:33:00Z, END 16:40:32Z: the official qubes-core-qrexec-4.3.15-1.fc41 is back (`rpm -V` clean), the policy agent runs on the official module (pid 2833902, no lock descriptors); untrusted-test, vault-test and the test policy file are removed; screensaver, do-not-disturb and the other qubes' windows restored. An earlier version of run.sh let two restarted agents inherit the lock descriptors (15:44Z to 15:56Z and 16:03Z to 16:09Z); fixed in run.sh, logged as a NOTE in SWAP.log at 16:20:20Z, details in NOTES.md. Lane files stay in /root/e2e/u50fix (scripts, both RPMs, earlier runs, 18M) for a re-run if round 4 changes the code.
- aws2: the checkout /srv/lanes/EXP-U50-01-FIX/tmp/qrexec and the build dir /var/tmp/u50fix-build (11 MB) stay for the same reason.
- No private nested lab was booted; no VM of this lane is running anywhere.

## Not done

- KDE Plasma, other window managers, the device attachment prompt and a GUI domain weren't tested with the change.
- Round 4 of the code council (needs the grant).
