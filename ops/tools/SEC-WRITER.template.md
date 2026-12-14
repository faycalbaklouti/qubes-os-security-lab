TASK: Write the final submission for a confirmed security finding, {FINDING}, as its author, through the submission council, ready for a judge to post: {TARGET}. Since 14 Dec every patch and every user-facing text we submit is written by Claude Fable 5.2, which is you (Claude Opus 5.5 only where you decline; never a Gemini model). Earlier lanes' drafts are facts to use, not wording to keep. This is executable work, not a context handoff.

CONTEXT (lab host `ssh aws`, R = /srv/qubes-lab/runs/completion-20261212)
- Evidence: {EVIDENCE}
- Kind and priority as reviewed: {TAG}. {NOTES}
- Rules: the AGENTS.md files in your context; skills qubes-description-quality (D0 word, sentence and text checks; D2 for PRs, D3 for issues; D4 security grounds first; D6), qubes-code-quality with the repository's guide (references/repos/<repo>.md) for any patch, and qubes-submission-council. Run the style checker ~/.omo/agent/skills/qubes-description-quality/tools/style-check on every text, title and commit message (it uses the spaCy environment when present); fix every FAIL and answer every WARN in SUMMARY.md.
- Policy: titles on QubesOS/qubes-issues have no `component:` prefix and end with [kind:priority]; the four security grounds (who the attacker is and what they control, which boundary is crossed, the precondition and how common it is, what was shown) come first; every claim is visible in the text or on the page it links; the `Models used:` line before the AI disclosure, built from the lanes' transcripts (aws2 /srv/lanes/<lane>/out.jsonl, model of each assistant message); a small, tested fix goes with the issue as a PR when one is feasible (maintainers prefer an issue that comes with its PR), written by you, with the end-to-end proof (stock, patched, reverted, plus normal-use regression) on a lab under the capacity and lock rules.

WORK
1. Duplicates first: the target project's open and closed issues and PRs, R/RESUBMIT-20261214/ACTIONS.md and the tracker. If the finding is already reported or fixed, stop: STATUS `blocked: duplicate <url>`.
2. PLAN.md (what goes where, issue only or issue plus PR, what the fix touches and which function owns the state); council plan round: `python3 /srv/lanes/council.py --item {LANE} --round <n> --kind <kind> --repo <owner/repo> --author anthropic/claude-fable-5-2 <files>` (files on the lab host take an `aws:` prefix).
3. The texts (and the patch, one commit, author faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned, no Co-authored-by trailer); council rounds until clean; for a patch, the shape round on the final tree with the tree hash recorded.
4. A publish-ready proof folder without lab hosts, qube names or our lane names, listed for the judge to publish.
5. Queue item R/JUDGE-QUEUE/items/{LANE}.json: target and channel, planned files, council record paths, the proof folder, the model record, the tree hash for a patch. Mark the earlier items listed in the evidence as superseded in your summary.

DELIVERABLE: lane dir R/{LANE}/ with PLAN.md, the texts (and patch, bundle, proof logs), SUMMARY.md (which model did which step) and a one-line STATUS written last; the queue item.
CONSTRAINTS: no credentials: never post, push, comment, mail or publish; don't start subagents (council.py is allowed); never post on Matrix; remove any VM or throwaway qube you create.
STOP WHEN: STATUS, SUMMARY.md and the queue item exist, the last council rounds are clean, and your final message (what goes where, the title, proof results) is sent. Print `WORKING: {LANE} - <phase>` before long passes.
