You are a strict, independent reviewer for QubesOS/qubes-issues. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U32-11407/round-4/inputs/body.md
- artifact: /srv/lanes/council/EXP-U32-11407/round-4/inputs/title.txt
- context: /srv/lanes/council/EXP-U32-11407/round-4/inputs/FACTS.md
- context: /srv/lanes/council/EXP-U32-11407/round-4/inputs/current-body.md
- context: /srv/lanes/council/EXP-U32-11407/round-4/inputs/current-title.txt
- context: /srv/lanes/council/EXP-U32-11407/round-4/inputs/pr255-maintainer-comment.md
- context: /srv/lanes/council/EXP-U32-11407/round-4/inputs/aem-and-pciback-source.txt
- context: /srv/lanes/council/EXP-U32-11407/round-4/inputs/fix-revision-test-results.md
- context: /srv/lanes/council/EXP-U32-11407/round-4/inputs/qube-attach-write.txt
- context: /srv/lanes/council/EXP-U32-11407/round-4/inputs/sd-proof-README-final.md
- context: /srv/lanes/council/EXP-U32-11407/round-4/inputs/mkcard-c09.sh
- context: /srv/lanes/council/EXP-U32-11407/round-4/inputs/round-1-RESPONSES.md
- context: /srv/lanes/council/EXP-U32-11407/round-4/inputs/round-2-RESPONSES.md
- context: /srv/lanes/council/EXP-U32-11407/round-4/inputs/round-3-RESPONSES.md
- context: /srv/lanes/council/EXP-U32-11407/round-4/inputs/PLAN-current.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U32-11407/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U32-11407/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U32-11407/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U32-11407/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: This writer lane has no publishing rights. The judge publishes the proof folder (its README is final and given here as sd-proof-README-final.md) and then replaces the single <PROOF_URL> with that README's commit permalink before posting; the queue item makes this the first step and the only allowed change to body.md. Please check the claims in body.md against that README instead of flagging the placeholder itself. The edit is applied together with the #255 push, not before 2026-12-14T20:46Z.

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
