TASK: Independent cross-family review of the security findings from audit lane {LANE} before any of them goes to a judge. The finder and its verifier ran mostly on {FAMILY} models (the configured model declined and the refusal fallback answered), so their agreement is one model family checking itself. You are the independent family. Defensive review only. This is executable work, not a context handoff.

CONTEXT
- Read on the lab host (`ssh aws`), under /srv/qubes-lab/runs/completion-20261212/: {LANE}/ (SUMMARY.md, findings, evidence, proof folders) and {LANE}-ver/ (SUMMARY.md, its verdicts and raw logs), and any JUDGE-QUEUE/items/{LANE}*.json. Model mix measured from the transcripts: {MIX}.
- Rules: the AGENTS.md files in your context (claim bar, Qubes threat model, kind and priority with security grounds, no inflated and no suppressed security issues).

WORK
1. For every finding either lane proposed as security, or that a careful reviewer could see as security: state the four grounds (who the attacker is and what they control, which boundary is crossed, the precondition and how common it is, what was shown), check that the evidence really shows it (re-read the logs and the code at the cited commit), and give your verdict: confirmed [sec:<priority>], downgraded [bug:<priority>] with the reason, refuted, or duplicate (search the project's open and closed issues and PRs).
2. Check every downgrade the verifier made from security to bug: a real reason (a maintainer ruling, a duplicate, outside the threat model, no realistic attacker), or a security issue put down without one?
3. Only where the evidence can't settle a verdict, rerun the decisive check yourself: the smallest run that settles it, on bare metal or a nested lab after the lab-capacity check, under the hosts' lock rules.
4. For each confirmed security finding: where it should go under that project's own policy (issue tracker, PR, private report) and whether a tested fix exists.

DELIVERABLE: lane dir /srv/qubes-lab/runs/completion-20261212/{LANE}-XFAM/ on the lab host with VERDICTS.md (first line `XFAM: <n> confirmed, <n> downgraded, <n> refuted, <n> duplicate`, then one row per finding: finding | verdict | kind:priority | reason | evidence), SUMMARY.md (which model did which part), and a one-line STATUS written last.
CONSTRAINTS: no credentials: never post, push, comment or mail; don't start subagents; never post on Matrix. If you decline and a fallback of the finder's family would do the review instead, write STATUS `blocked: no independent family` and stop rather than give verdicts.
STOP WHEN: VERDICTS.md, SUMMARY.md and STATUS exist and your final message (the verdict line per finding) is sent.
