You are a strict, independent reviewer for faycalbaklouti/qubes-os-security-lab. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 12. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/FINDINGS-EXP-U33/round-12/inputs/docs-pages-r12.patch
- context: /srv/lanes/council/FINDINGS-EXP-U33/round-12/inputs/docs-r12.patch
- context: /srv/lanes/council/FINDINGS-EXP-U33/round-12/inputs/VERDICTS.md
- context: /srv/lanes/council/FINDINGS-EXP-U33/round-12/inputs/RESPONSES.md
- context: /srv/lanes/council/FINDINGS-EXP-U33/round-12/inputs/r11-to-r12.diff
- context: /srv/lanes/council/FINDINGS-EXP-U33/round-12/inputs/facts-r10.txt
- context: /srv/lanes/council/FINDINGS-EXP-U33/round-12/inputs/facts-r12.txt
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FINDINGS-EXP-U33/round-12/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FINDINGS-EXP-U33/round-12/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FINDINGS-EXP-U33/round-12/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FINDINGS-EXP-U33/round-12/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Confirmation round on the exact text that will be published. Round 11 had one blocking point from GPT 6.3 Astra: the audit page made guest_run_ps the subject of an account change that commit 3407b7c9 makes in the request dom0 sends for the command in Windows. Gemini 4 Neon and Gemini 4 Carbon had no blocking points. The attached round-11 RESPONSES.md answers every point of all three critics. Its section D adds one change the author found: since 15:11 UTC on 15 December the public tracker carries the lanes' working files under work/, including the Gemini-written prototype patches. So three sentences that said the prototypes "aren't published" became false, and the pages now say the prototypes aren't proposed and that the proof folders don't include them (facts-r12.txt has the evidence). r11-to-r12.diff shows each line changed since round 11's text. Check that each change resolves its point and adds no new error. Check each changed sentence against facts-r10.txt, facts-r12.txt, the combined patch with its raw logs, and the cross-family verdicts in VERDICTS.md. Block only on a factual error, a mixed-up evidence tier, a claim beyond what was shown, or text that would mislead a Qubes OS user or a maintainer reading this tracker. Give wording preferences as non-blocking points.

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
