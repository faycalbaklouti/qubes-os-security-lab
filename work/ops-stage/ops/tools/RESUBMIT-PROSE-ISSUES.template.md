TASK: Write the new bodies (and titles, only where the kind tag changed) of our open issues {ISSUES} to the rules adopted on 14 Dec 2026, as their author. Since 14 Dec user-facing prose is written by Claude Fable 5.2, which is you; the user asked to "apply those new rules to all existing submissions" and to "always disclose fully which models used for all steps in all issue/PRs". A judge applies them in place. This is executable work, not a context handoff.

INPUTS (lab host `ssh aws`, R = /srv/qubes-lab/runs/completion-20261212)
- Each issue as it is now (title, body, labels, every comment, linked PRs), read anonymously.
- The proof folders and lane folders the issue links or that R/RESUBMIT-20261214/ACTIONS.md names for it; the tracker clone at /srv/qubes-lab/tracker.
- R/RESUBMIT-ATTRIB/attribution.json (which models did each earlier step); R/SEC-KIND-XFAM/final/ (confirmed kind changes; an issue and its fix PRs share a tag).
- Skills: qubes-description-quality (D0 checks calibrated on the project's own texts, D3 issues, D4 grounds, D6), the prose references installed with the skills, clear-human-communication; run the style checker that ships with the skills on each text.

RULES FOR THESE TEXTS
- QubesOS/qubes-issues: keep the six template headings (### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information).
- When our PR for the issue is open, the issue stays short and points to it: the PR carries the explanation (maintainers' steer, 12 Dec).
- A security issue states its four grounds first (who the attacker is and what they control, which boundary is crossed, the precondition and how common it is, what was shown).
- Never change a sentence a person has quoted in a comment (marmarek quoted #11414's expected behavior, for example); keep such sentences word for word.
- Skip any issue whose finding maintainers dispute with no decision yet (for example #11414 and our PR #1033): write nothing and say so.
- The model line before the closing line, `Models used: finding by <model>, verification by <model>, review by <models>, text by <model>.` (earlier steps from attribution.json, `unknown` where it says so; text by you), then `Written with AI assistance.` where the project asks for disclosure.

WORK, for each issue: ISSUE-<repo>-<number>/body.md (and title.txt if the tag changes), the style checker's output, council prose rounds until clean (`ssh -n -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws2 python3 /srv/lanes/council.py --item {LANE}-<number> --round <n> --kind prose --repo <owner/repo> --author anthropic/claude-fable-5-2 <body.md>`), then a queue item R/JUDGE-QUEUE/items/{LANE}-<repo>-<number>.json (kind body-edit, target URL, planned files, council record path, model line sources).

DELIVERABLE: lane dir R/{LANE}/ with one folder per issue, SUMMARY.md (table: issue | written or skipped and why | council result) and a one-line STATUS written last.
CONSTRAINTS: no credentials: never post, edit or comment; don't start subagents (council.py is allowed); never post on Matrix. If you decline a text, say which.
STOP WHEN: every listed issue has a council-clean text in a queue item or a recorded reason, and your final message (the table) is sent. Print `WORKING: {LANE} - <phase>` before long passes.
