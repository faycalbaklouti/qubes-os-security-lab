You are a strict, independent reviewer for QubesOS/openqa-tests-qubesos. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 5. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U46-FABLE-PR/round-5/inputs/pr-body.md
- artifact: /srv/lanes/council/EXP-U46-FABLE-PR/round-5/inputs/pr-title.txt
- context: /srv/lanes/council/EXP-U46-FABLE-PR/round-5/inputs/proof-README.md
- context: /srv/lanes/council/EXP-U46-FABLE-PR/round-5/inputs/0001-api-refuse-unexpected-symlinks-in-a-repo-artifact.patch
- context: /srv/lanes/council/EXP-U46-FABLE-PR/round-5/inputs/shape-round-TREE.txt
- context: /srv/lanes/council/EXP-U46-FABLE-PR/round-5/inputs/archive-origin.log
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U46-FABLE-PR/round-5/inputs/openqa-tests-qubesos.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U46-FABLE-PR/round-5/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U46-FABLE-PR/round-5/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U46-FABLE-PR/round-5/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U46-FABLE-PR/round-5/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: PR text for a [sec:low] fix, written after the shape round said ship. Two decisions to judge. (1) Title: 'api: stop a PR's repo artifact from moving or exposing server files [sec:low]' (says where the attacker comes from, as the earlier independent review asked) or the commit subject 'api: refuse unexpected symlinks in a repo artifact [sec:low]'. (2) The visible text has about 435 words with the table and the two trailer lines; name any sentence that carries no fact a maintainer needs. <PROOF_URL> is replaced by the judge with the permalink of proof-README.md once that folder is published; nothing else changes. Check every claim against proof-README.md and the logs inside the folds.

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
