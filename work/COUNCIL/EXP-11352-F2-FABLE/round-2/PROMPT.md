You are a strict, independent reviewer for QubesOS/qubes-core-admin. Judge a plan for a change or a text, with its options and trade-offs, written before any code or prose the way that repository's maintainers would before it reaches them. Round 2. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-11352-F2-FABLE/round-2/inputs/PLAN.md
- context: /srv/lanes/council/EXP-11352-F2-FABLE/round-2/inputs/plan-evidence.md
- context: /srv/lanes/council/EXP-11352-F2-FABLE/round-2/inputs/RESPONSES.md
- context: /srv/lanes/council/EXP-11352-F2-FABLE/round-2/inputs/wipB1.diff
- context: /srv/lanes/council/EXP-11352-F2-FABLE/round-2/inputs/TRACKER-NOTES.md
- context: /srv/lanes/council/EXP-11352-F2-FABLE/round-2/inputs/agent-linux-guide.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-11352-F2-FABLE/round-2/inputs/qubes-core-admin.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-11352-F2-FABLE/round-2/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-11352-F2-FABLE/round-2/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-11352-F2-FABLE/round-2/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-11352-F2-FABLE/round-2/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 1 had one valid critique; the other three critics failed in a host-wide outage, so judge the plan again. The plan was revised after round 1 (RESPONSES.md for round 1 is in the context: a condition for a second running qube with the same address, the corrected serialization claim, how a net qube that is shutting down is handled, the commit subject, the Mirage sentence). The current diff is in the context. Three decisions need your judgement. (1) Is option B (qubes-core-admin only: qubesd publishes a drop-all rule set for a qube's address when it stops or leaves its net qube) the design the maintainers would prefer over A (agent flushes before resolving), C (removal in both repositories), D (reorder only) and E (vif hotplug script)? Check the claims against plan-evidence.md and the code. (2) Are property-pre-set:netvm, the address condition for a second running qube, and the reproduce-first handling of a net qube that is shutting down right? (3) Should the report be a comment on the closed QubesOS/qubes-issues#6733 with a 'Related to' line in the PR (option 2), or a new qubes-issues ticket with 'Fixes' (option 1)?

Do this:
1. List every decision the artifact makes: for code, where the change goes, how it is done, what it reuses or duplicates, what it leaves out, how it is tested; for text, what it says first, what it includes, folds, links or leaves out.
2. For each decision, say whether this repository's maintainers would agree, citing the norms file, a maintainer comment or a merged PR. Where a better option exists, name it. A maintainer's preference counts only with a link.
3. Check the style of the code or the prose against the norms and the skills. Judge prose in linguistic terms at word, sentence and text level (the D0 checks W1-W10, S1-S11 and T1-T7 of qubes-description-quality), never by counting words; quote each construction you object to with its check code and the rewrite.
4. Name each trade-off and which side the maintainers would choose.
5. If the artifact offers options, choose the one the maintainers would prefer, and say why.

Answer with exactly these sections and nothing else:
BLOCKING:
- <point> | <why, with the evidence> | <the change that resolves it>
(write "BLOCKING: none" if nothing blocks submission)
NON-BLOCKING:
- <point> | <change>
CHOICE: <the option you choose and why, or n/a>
VERDICT: <blocks submission | ready after the non-blocking changes | ready>

Be concrete. Don't praise, don't restate the artifact, and don't rewrite it beyond short replacement lines.
