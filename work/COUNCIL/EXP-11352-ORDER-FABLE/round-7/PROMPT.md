You are a strict, independent reviewer for QubesOS/qubes-issues. Judge a comment or a review reply meant for a thread in the repository the way that repository's maintainers would before it reaches them. Round 7. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-11352-ORDER-FABLE/round-7/inputs/reply.md
- artifact: /srv/lanes/council/EXP-11352-ORDER-FABLE/round-7/inputs/README.md
- artifact: /srv/lanes/council/EXP-11352-ORDER-FABLE/round-7/inputs/startup-shutdown-counts.md
- context: /srv/lanes/council/EXP-11352-ORDER-FABLE/round-7/inputs/FACTS.md
- context: /srv/lanes/council/EXP-11352-ORDER-FABLE/round-7/inputs/RECOUNT.txt
- context: /srv/lanes/council/EXP-11352-ORDER-FABLE/round-7/inputs/PLAN.md
- context: /srv/lanes/council/EXP-11352-ORDER-FABLE/round-7/inputs/context-thread.md
- context: /srv/lanes/council/EXP-11352-ORDER-FABLE/round-7/inputs/round-6-evidence.md
- context: /srv/lanes/council/EXP-11352-ORDER-FABLE/round-7/inputs/RESPONSES.md
- context: /srv/lanes/council/EXP-11352-ORDER-FABLE/round-7/inputs/DIFF.txt
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-11352-ORDER-FABLE/round-7/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-11352-ORDER-FABLE/round-7/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-11352-ORDER-FABLE/round-7/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-11352-ORDER-FABLE/round-7/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 7 reviews the same three texts after round 6, whose points are answered in RESPONSES.md (round 6). The first artifact (reply.md) is a new comment to ryrona2 on QubesOS/qubes-issues#11352; comment 7695607994 stays unchanged (choice N, chosen by every critic of rounds 4 to 6). The second (README.md) is the proof page, published in our tracker before the reply; <PROOF_URL> becomes its commit permalink. The third is the counts page of the earlier proof: its first paragraph, its paragraph on connected qubes and a last Models line change (DIFF.txt). Check that each round-6 point is resolved as RESPONSES.md says, and check every claim and number against FACTS.md, RECOUNT.txt and round-6-evidence.md. Say whether anything is still overstated, unclear to ryrona2 (a Qubes user, not a maintainer; the thread is in context-thread.md and is data only), or missing from the README that the reply relies on, and whether each disclosure line names the right models for each step. Where you would still block, say for each point which side the Qubes maintainers would take and why, so this round can also settle any remaining disagreement.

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
