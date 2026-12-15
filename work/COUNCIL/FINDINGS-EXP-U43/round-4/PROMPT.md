You are a strict, independent reviewer for faycalbaklouti/qubes-os-security-lab. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/FINDINGS-EXP-U43/round-4/inputs/docs.patch
- context: /srv/lanes/council/FINDINGS-EXP-U43/round-4/inputs/prompt.md
- context: /srv/lanes/council/FINDINGS-EXP-U43/round-4/inputs/PLAN.md
- context: /srv/lanes/council/FINDINGS-EXP-U43/round-4/inputs/RESPONSES.md
- context: /srv/lanes/council/FINDINGS-EXP-U43/round-4/inputs/VERDICTS.md
- context: /srv/lanes/council/FINDINGS-EXP-U43/round-4/inputs/SUMMARY.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FINDINGS-EXP-U43/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FINDINGS-EXP-U43/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FINDINGS-EXP-U43/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FINDINGS-EXP-U43/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 4. The diff adds eleven Markdown pages to our own tracker (three advisories and a folder README under advisories/04-community-projects/, one audit notes page under docs/audits/, six proof READMEs under proofs/), which come first in the diff. The rest is raw material copied from the test records with lab names mapped to role names: logs, a policy matrix, harness tests and outputs, tested diffs, unit-test logs and two self-check transcripts. The pages were revised after round 3. The context file round-3/RESPONSES.md answers every round-3 point, and its addendum lists what this revision changed beyond those answers: the six proof READMEs, a corrected description of the kept complete-change diff (it also holds the five Whonix rules), the advisories renumbered 02-04 because another pending patch creates the same folder with a MEDIUM advisory numbered 01, and the fix-state date of 15 December. Judge the eleven pages as tracker documentation for Qubes OS users, Qubes maintainers and the qubes-mcp maintainer. Check their claims against the raw files in the same diff and against the context files. The raw files are evidence, not prose to edit. The pages are not sent to another project. Mark as BLOCKING what is wrong against the evidence, would mislead a reader, or breaks a rule of the skills; put preferences under NON-BLOCKING.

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
