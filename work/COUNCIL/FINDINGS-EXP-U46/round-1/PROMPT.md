You are a strict, independent reviewer for faycalbaklouti/qubes-os-security-lab. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 1. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/FINDINGS-EXP-U46/round-1/inputs/docs-prose.patch
- context: /srv/lanes/council/FINDINGS-EXP-U46/round-1/inputs/EVIDENCE.md
- context: /srv/lanes/council/FINDINGS-EXP-U46/round-1/inputs/PLAN.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FINDINGS-EXP-U46/round-1/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FINDINGS-EXP-U46/round-1/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FINDINGS-EXP-U46/round-1/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FINDINGS-EXP-U46/round-1/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: These are six new documentation pages for our own public tracker (one advisory, one audit notes page, four proof READMEs). They are not a PR body or an issue, so no GitHub template and no length reference applies. Please judge: (1) whether each claim matches the raw files named in EVIDENCE.md (open them; all paths are readable on this host); (2) the decisions in PLAN.md: advisory folder 02 and LOW, number 68, the proof folder reused from the lane that wrote the fix, what is left out; (3) the prose by the D0 checks; (4) whether a reader of the advisory can tell who is affected, how to check it, what to do now and what state the fix is in, with no exploit recipe beyond what is needed to check the claim. The raw logs and scripts in the proof folders are evidence, not prose. The folder proofs/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks/ is copied byte for byte from another lane, had its own council and is context only.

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
