TASK: Independently review the refined style skills and the mechanical checker before they become mandatory for everything we write, and propose exact fixes. You are a different model family from the authors, which is the point. This is executable work, not a context handoff.

CONTEXT
- Built today from the Qubes OS project's own data at the user's request ("ensure then that this guide is used for everything"). On the lab host (`ssh aws`), /srv/qubes-lab/runs/completion-20261212/STYLE-SYNTH/: skills/qubes-code-quality/ (with references/repos/<repo>.md per repository), skills/qubes-description-quality/, tools/style_check.py and its tests, WIRING.md, CHANGES.md. The lane outputs it was built from are the STYLE-* lane dirs beside it, and the raw data is in STYLE-DATA-20261214/. The currently installed versions are on this host under /root/.omo/agent/skills/.
- Given, never reverse (user decisions, 14 Dec): PR bodies keep the full traces folded with only the visible text budgeted; every issue and PR title ends with [kind:priority]; no Co-authored-by tool trailer; "Written with AI assistance." last on QubesOS, Whonix and Kicksecure posts.

WORK
1. Accuracy: spot-check at least 25 rules across at least 10 per-repository guides against the code at the cited commit, the repository's CI file, or the cited PR and comment in the dataset. Report every rule whose evidence doesn't say what the rule claims.
2. Usefulness and safety: could an agent follow the skills and produce a change and a text this repository's maintainers accept? Flag contradictions between the general skills and the per-repository guides, rules that make texts worse, budgets that would block every real PR, and anything that conflicts with AGENTS.md or the user's decisions.
3. The checker: run its tests; try it on five real merged human PRs from the dataset (they should pass or nearly) and on five of our own long posts listed in the tracker's docs/submissions.md (they should fail on the right rules). Report false positives and misses.
4. Wiring: check that WIRING.md covers everything we write (patches and commit messages, PRs, issues, comments and review replies, mailing-list mail, tracker advisories and proof READMEs, status-room notes) without duplicating the skills' text.

DELIVERABLE: lane dir /srv/qubes-lab/runs/completion-20261212/STYLE-REVIEW/ on aws with REVIEW.md whose first line reads `VERDICT: install as is`, `VERDICT: install with the fixes below` or `VERDICT: rework`, then findings by severity; fixes.patch (unified diffs against STYLE-SYNTH/skills and STYLE-SYNTH/tools, only fixes you are sure of, checked with `patch --dry-run`); SUMMARY.md; and a one-line STATUS written last.
CONSTRAINTS: don't edit STYLE-SYNTH's files or the installed skills; never post, comment, push or mail; don't start subagents; never post on Matrix.
VERIFY: `ssh aws 'head -3 /srv/qubes-lab/runs/completion-20261212/STYLE-REVIEW/REVIEW.md; cat /srv/qubes-lab/runs/completion-20261212/STYLE-REVIEW/STATUS'`.
STOP WHEN: REVIEW.md, SUMMARY.md and STATUS exist and your final message (verdict, top findings) is sent. Print `WORKING: STYLE-REVIEW - <phase>` before long passes.
