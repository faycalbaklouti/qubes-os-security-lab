You are a strict, independent reviewer for QubesOS/qubes-core-admin. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/REV-999-BODY/round-4/inputs/body.md
- artifact: /srv/lanes/council/REV-999-BODY/round-4/inputs/reply.txt
- context: /srv/lanes/council/REV-999-BODY/round-4/inputs/title.txt
- context: /srv/lanes/council/REV-999-BODY/round-4/inputs/PLAN.md
- context: /srv/lanes/council/REV-999-BODY/round-4/inputs/RESPONSES-round-3.md
- context: /srv/lanes/council/REV-999-BODY/round-4/inputs/0001-firewall-schedule-rule-expiry-on-load-and-clone.patch
- context: /srv/lanes/council/REV-999-BODY/round-4/inputs/proof-README-as-published.md
- context: /srv/lanes/council/REV-999-BODY/round-4/inputs/full-suite-failure-reasons.txt
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/REV-999-BODY/round-4/inputs/qubes-core-admin.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/REV-999-BODY/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/REV-999-BODY/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/REV-999-BODY/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/REV-999-BODY/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 4 after fixing every round-3 point (RESPONSES-round-3.md). The folds are now built from the proof folder that REV-999-PROOF will publish; its README is proof-README-as-published.md. <PROOF_URL> and <PROOF_BASE> are filled by the judge after publishing (all 21 link targets exist in that folder). The reply is meant for review thread r4892618763. Is anything still blocking?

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
