You are a strict, independent reviewer for QubesOS/qubes-manager. Judge the final tree of a patch that would ship, reviewed as this repository's maintainer who may only remove the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U38-FABLE-PATCH/round-4/inputs/0001-Show-text-from-other-qubes-as-plain-text.patch
- context: /srv/lanes/council/EXP-U38-FABLE-PATCH/round-4/inputs/PLAN.md
- context: /srv/lanes/council/EXP-U38-FABLE-PATCH/round-4/inputs/CONTEXT.md
- context: /srv/lanes/council/EXP-U38-FABLE-PATCH/round-4/inputs/RESPONSES-round-1.md
- context: /srv/lanes/council/EXP-U38-FABLE-PATCH/round-4/inputs/RESPONSES-round-2.md
- context: /srv/lanes/council/EXP-U38-FABLE-PATCH/round-4/inputs/RESPONSES-round-3.md
- context: /srv/lanes/council/EXP-U38-FABLE-PATCH/round-4/inputs/qt-revision.log
- context: /srv/lanes/council/EXP-U38-FABLE-PATCH/round-4/inputs/place2-append.log
- context: /srv/lanes/council/EXP-U38-FABLE-PATCH/round-4/inputs/qt-facts.log
- context: /srv/lanes/council/EXP-U38-FABLE-PATCH/round-4/inputs/sinks-on-main.txt
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U38-FABLE-PATCH/round-4/inputs/qubes-manager.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U38-FABLE-PATCH/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U38-FABLE-PATCH/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U38-FABLE-PATCH/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U38-FABLE-PATCH/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Shape review of the exact tree that will ship: d9ac6b060d33fa877824d5f762662afb4c1da910 (commit f0808070 on main 55a87fe7; the checkout named in CONTEXT.md is at it). Round 3 on the previous tree ended clean; RESPONSES-round-3.md says what changed since (commit message, two test lines). What, if anything, should be removed before it ships?

You may only remove: add no code and propose no new branch. A maintainer's preference counts only with a link to their comment or merged code. Answer in writing:
1. In one sentence, the smallest change that fixes the reported symptom. Does the diff do only that?
2. Which function owns the state? List every place in the diff that computes, filters or schedules the same thing, with file and line.
3. Which existing helper, constant or test fixture in the repository already does part of this? Name what you searched.
4. Which hunks, branches and tests would you delete? Which tests exercise a guard instead of a behaviour?
5. What changes beyond the bug: operators, defaults, public behaviour, existing tests?

Then answer with exactly these sections:
BLOCKING:
- <hunk, branch or test to delete or shrink, with file and line> | <why, with the evidence> | <what remains>
(write "BLOCKING: none" if nothing should go)
NON-BLOCKING:
- <point> | <change>
CHOICE: n/a
VERDICT: <ship | shrink>

Be concrete. Don't praise, don't restate the artifact, and don't rewrite it beyond short replacement lines.
