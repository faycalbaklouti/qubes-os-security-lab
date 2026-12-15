You are a strict, independent reviewer for QubesOS/qubes-manager. Judge a plan for a change or a text, with its options and trade-offs, written before any code or prose the way that repository's maintainers would before it reaches them. Round 1. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U38-FABLE-BODY/round-1/inputs/PLAN.md
- context: /srv/lanes/council/EXP-U38-FABLE-BODY/round-1/inputs/facts-for-pr-text.md
- context: /srv/lanes/council/EXP-U38-FABLE-BODY/round-1/inputs/0001-Show-text-from-other-qubes-as-plain-text.patch
- context: /srv/lanes/council/EXP-U38-FABLE-BODY/round-1/inputs/proof-README.md
- context: /srv/lanes/council/EXP-U38-FABLE-BODY/round-1/inputs/qt-advisory-CVE-2026-6210.txt
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U38-FABLE-BODY/round-1/inputs/qubes-manager.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U38-FABLE-BODY/round-1/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U38-FABLE-BODY/round-1/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U38-FABLE-BODY/round-1/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U38-FABLE-BODY/round-1/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: This round judges the plan for the title and the description of a new security pull request. The code is settled: the patch file is the one commit that ships, so don't review the code. Check the three options, the title choice and each numbered decision against what this repository's maintainers would prefer, and say for each fact whether it belongs in the visible text, in a fold or only on the proof page. For decision 2, say whether [sec:mid] is the right tag under the Qubes threat model for what was shown. For decision 3, say whether the sentence about Qt's advisory helps a maintainer or should go.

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
