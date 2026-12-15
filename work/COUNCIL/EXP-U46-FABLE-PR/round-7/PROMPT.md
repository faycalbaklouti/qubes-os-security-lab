You are a strict, independent reviewer for QubesOS/openqa-tests-qubesos. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 7. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U46-FABLE-PR/round-7/inputs/pr-body.md
- artifact: /srv/lanes/council/EXP-U46-FABLE-PR/round-7/inputs/pr-title.txt
- context: /srv/lanes/council/EXP-U46-FABLE-PR/round-7/inputs/proof-README.md
- context: /srv/lanes/council/EXP-U46-FABLE-PR/round-7/inputs/round-5-RESPONSES.md
- context: /srv/lanes/council/EXP-U46-FABLE-PR/round-7/inputs/0001-api-refuse-unexpected-symlinks-in-a-repo-artifact.patch
- context: /srv/lanes/council/EXP-U46-FABLE-PR/round-7/inputs/shape-round-TREE.txt
- context: /srv/lanes/council/EXP-U46-FABLE-PR/round-7/inputs/who-controls-the-archive.log
- context: /srv/lanes/council/EXP-U46-FABLE-PR/round-7/inputs/openqa.qubes-os.org-public-head.log
- context: /srv/lanes/council/EXP-U46-FABLE-PR/round-7/inputs/check-after-unzip.log
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U46-FABLE-PR/round-7/inputs/openqa-tests-qubesos.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U46-FABLE-PR/round-7/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U46-FABLE-PR/round-7/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U46-FABLE-PR/round-7/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U46-FABLE-PR/round-7/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Second prose round on the PR text for a [sec:low] fix. The visible text was written again after round 5; round-5-RESPONSES.md lists what changed and why. The code is unchanged (shape-round-TREE.txt). Check every visible claim against proof-README.md and the logs in the folds, and name any that is not on the page it links. Two decisions to judge: (1) the last paragraph keeps one limitation sentence (local stand-ins, no PR opened, nothing sent to the production trigger API) and one untested item (no worker ran the scheduled jobs), as check 5 of D6 allows; (2) the cause paragraph states one public observation of openqa.qubes-os.org (its web server follows the Arch database symlink of an existing build; openqa.qubes-os.org-public-head.log). <PROOF_URL> is replaced by the judge with the permalink of proof-README.md once the folder is published; nothing else changes.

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
