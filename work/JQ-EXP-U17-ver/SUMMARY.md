# JQ-EXP-U17-ver: judge results for lane EXP-U17-ver

Independent maintainer-view, clarity and priority judge for the four EXP-U17-ver judge-queue items. I wrote none of the planned texts. Model: anthropic/claude-opus-5-5. Finished 2026-12-13T01:59:59Z. No subagents were started and nothing was posted on Matrix.

| Item | Decision | URL or reason |
|---|---|---|
| EXP-U17-ver-01-qubes-mgmt-salt | held, awaiting patch revision and second-family code review | Security claim not confirmed on Fable 5.2 (the second review ran on Gemini 4 Neon after Fable declined, so it's incomplete), and the patch needs revision: the retry catches only QubesValueError, and the property writes come before the try:. |
| EXP-U17-ver-02-qubes-core-qrexec | held, awaiting patch revision and second-family code review | The second review downgraded it to no security impact; the patch would break qubes-global-config and the policy editor for admins who use !include-dir or an external !include; there's no user report (rule 7g). |
| EXP-U17-ver-03-sys-gui-gpu | held, awaiting patch revision and second-family code review | The patch is ready, but the security impact isn't confirmed on Fable 5.2. As a non-security bug it has no open user report (#9980 is closed), so rule 7g keeps it in the tracker. |
| EXP-U17-ver-04-qubes-mgmt-salt-dom0-qvm-9279 | posted | https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm/pull/43, signed 35d4876ae5dff75d068c728179f7174fc5d16093, [bug:mid]. It says "Related to" #9279 rather than "Fixes", because the issue's direct-call command stays outside Salt's documented test mode. |

## Orchestrator decision
After I had finished, the orchestrator decided to hold 01, 02 and 03. EXP-U17-sec2 ran on Gemini again after Fable declined, so it is incomplete, and it found patch defects in 01 and 02. A revision lane plus a Fable code review will re-queue all three, and the three held/ records now say so and cite EXP-U17-sec2. For 04 the orchestrator asked for a normal judgement with the spacing rule. #43 was already open (01:56:27 UTC), and a re-check at 02:01 UTC shows it's our only PR in QubesOS/qubes-mgmt-salt-dom0-qvm, so spacing holds and nothing changed.

## Checks
- Matrix inbox (/tmp/opencode/completion-20261212/matrix/matrix-inbox.jsonl), read twice, right before forking and right before opening #43: 10 rows, 4 from invisiblethingslab.com accounts (ben, 2026-12-12 15:29 and 17:58 UTC), all before 2026-12-13 00:25 UTC. Nothing after the cutoff, so no stop, pause or slow-down request.
- Spacing (GitHub API): we had no PRs in qubes-mgmt-salt-dom0-qvm or qubes-mgmt-salt, and none opened in the last 24 hours in qubes-core-qrexec (5 open) or qubes-mgmt-salt-dom0-virtual-machines (#101, 2026-12-11 20:40 UTC). We have 108 open PRs across QubesOS. No item was held for spacing, so no copy was re-queued with not_before.
- PR #43 after opening: the title ends with [bug:mid]; the live body equals the submitted one, and its last line is "Written with AI assistance."; the single commit 35d4876 has the tested tree ab09c9f; GitHub verification is valid; policy/qubesos/code-signing is success (C639016166787AC6); maintainer-tag is pending (normal); GitLab CI pipeline 3191117017 was running. The rendered body has 2 folds, 1 table, the issue link and the proof link.
- Temporary clone /tmp/opencode/JQ-EXP-U17-ver: 556 KB, removed after the push, and confirmed absent.

## Files
- JUDGE-QUEUE/done/EXP-U17-ver-04-qubes-mgmt-salt-dom0-qvm-9279.md
- JUDGE-QUEUE/held/EXP-U17-ver-01-qubes-mgmt-salt.md, EXP-U17-ver-02-qubes-core-qrexec.md, EXP-U17-ver-03-sys-gui-gpu.md
- JQ-EXP-U17-ver/judgements/QubesOS__qubes-mgmt-salt-dom0-qvm__43.md, posted-pr43-body.md, posted-pr43-commit-message.txt

## For the orchestrator
- Items 01-03 wait for the revision lane and a Fable code review, as decided. Item 01 also needs a fresh end-to-end run after its revision. EXP-U17-sec2 rated item 03's patch ready, so its revision may change nothing. If item 02 comes back without a security rating, it still needs a user report under rule 7g.
- #9279 is labelled eol-4.2-candidate. Decide whether a one-line "Affects 4.3" comment is worth posting so the EOL bot keeps it open; #43 shows 4.3.2 is affected.
- The qvm.devices detach TypeError (line 1178 on main) is a separate bug; it stays in the tracker unless a user reports it.
