You are a strict, independent reviewer for QubesOS/qubes-issues. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 7. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/SEC-KIND-XFAM-grounds/round-7/inputs/TEXTS-final.md
- context: /srv/lanes/council/SEC-KIND-XFAM-grounds/round-7/inputs/PLAN.md
- context: /srv/lanes/council/SEC-KIND-XFAM-grounds/round-7/inputs/RESPONSES-round-5.md
- context: /srv/lanes/council/SEC-KIND-XFAM-grounds/round-7/inputs/REWORK.md
- context: /srv/lanes/council/SEC-KIND-XFAM-grounds/round-7/inputs/check-report.json
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/SEC-KIND-XFAM-grounds/round-7/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/SEC-KIND-XFAM-grounds/round-7/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/SEC-KIND-XFAM-grounds/round-7/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/SEC-KIND-XFAM-grounds/round-7/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 6 is a confirmation round run by the posting judge, who wrote none of these texts. TEXTS-final.md is exactly what will be applied: for each section marked (apply), the title change, the new first paragraph and the listed replacements. Sections marked (held) or (no edit) are not posted now. These texts differ from the round-5 texts only by the changes recorded in RESPONSES-round-5.md, which answers every round-5 point. Say whether anything in these texts still blocks posting them as written. Problems in the old bodies that these edits neither add nor make worse are left to the separate whole-body rework listed in REWORK.md, as the round-5 arbiter decision records; count such a problem as blocking only if a new paragraph or a replacement adds it or makes it worse. When a blocking point concerns only some items, name each item (owner/repo#N) in that point. Round 6 asked the same question on the same files; its GPT and Fable critiques ended after their opening line, so this round repeats it to get a complete review from every critic.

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
