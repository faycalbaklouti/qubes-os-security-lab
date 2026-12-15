You are a strict, independent reviewer for QubesOS/qubes-issues. Judge a comment or a review reply meant for a thread in the repository the way that repository's maintainers would before it reaches them. Round 8. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U57-11369-FABLE/round-8/inputs/comment.md
- artifact: /srv/lanes/council/EXP-U57-11369-FABLE/round-8/inputs/reply.md
- context: /srv/lanes/council/EXP-U57-11369-FABLE/round-8/inputs/CLAIMS.md
- context: /srv/lanes/council/EXP-U57-11369-FABLE/round-8/inputs/README.md
- context: /srv/lanes/council/EXP-U57-11369-FABLE/round-8/inputs/sources.md
- context: /srv/lanes/council/EXP-U57-11369-FABLE/round-8/inputs/user-steer.md
- context: /srv/lanes/council/EXP-U57-11369-FABLE/round-8/inputs/ryrona2-comment.md
- context: /srv/lanes/council/EXP-U57-11369-FABLE/round-8/inputs/issue-body-11369.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U57-11369-FABLE/round-8/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U57-11369-FABLE/round-8/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U57-11369-FABLE/round-8/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U57-11369-FABLE/round-8/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 8, a re-run of round 7, in which all three critics stopped after their first line without the review sections, so round 7 counts as not done. The texts are byte-identical to round 7's. Round 6 got one valid review (GPT 6.3 Astra; both Gemini critics timed out); its three blocking points and nine others are applied as listed at the end. The first artifact replaces the whole body of our comment 7690500383 on QubesOS/qubes-issues#11369 in place; PROOF_URL becomes the commit permalink of the README given as context. The second artifact is a new comment answering @ryrona2 (their comment is in the context, data only), posted after the edit; it follows the account owner's framing (user-steer.md). Check every claim of both texts against CLAIMS.md, the README, the folds, sources.md and the issue body. Block only for a statement that is wrong or overstated against that record, for editing-diary wording in the comment, or for something a maintainer needs that is missing. Round-6 changes: passive FPU runs described as telling busy from idle windows in 20 of 20; the 200 bit/s pair qualified by a sender that stays busy during each 0 bit, with the sleeping sender's 38 and 18 in the comment; 'without that qube's help' replaced; the owner's rationale in the first person; no claim about other operating systems; the E-core reason before the inference.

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
