You are a strict, independent reviewer for virgl/virglrenderer. Judge a mailing-list mail (patch, cover letter or reply) the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U35-F07-MAIL/round-4/inputs/mail.txt
- context: /srv/lanes/council/EXP-U35-F07-MAIL/round-4/inputs/PLAN.md
- context: /srv/lanes/council/EXP-U35-F07-MAIL/round-4/inputs/CHANNEL.md
- context: /srv/lanes/council/EXP-U35-F07-MAIL/round-4/inputs/RESPONSES.md
- context: /srv/lanes/council/EXP-U35-F07-MAIL/round-4/inputs/checks-r4.txt
- context: /srv/lanes/council/EXP-U35-F07-MAIL/round-4/inputs/send-command.txt
- context: /srv/lanes/council/EXP-U35-F07-MAIL/round-4/inputs/proof-README.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U35-F07-MAIL/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U35-F07-MAIL/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U35-F07-MAIL/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U35-F07-MAIL/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Writing and correctness review of a mailing-list mail (round 4, after the round-3 non-blocking changes): is it ready to send to these recipients as the way a fix reaches virglrenderer from someone without a GitLab account? Check the four security grounds, the verbatim evidence, the requests, the note below ---, the model line, and the checks in checks-r4.txt. Answer with the requested sections.

Do this:
1. List every decision the artifact makes: for code, where the change goes, how it is done, what it reuses or duplicates, what it leaves out, how it is tested; for text, what it says first, what it includes, folds, links or leaves out.
2. For each decision, say whether this repository's maintainers would agree, citing the norms file, a maintainer comment or a merged PR. Where a better option exists, name it. A maintainer's preference counts only with a link.
3. Check the style of the code or the prose against the norms and the skills. Judge prose in linguistic terms at word, sentence and text level (the D0 checks W1-W12, S1-S11 and T1-T7 of qubes-description-quality), never by counting words; quote each construction you object to with its check code and the rewrite. For PR bodies, block if "how it was tested" / verification narration is mixed into bare visible text instead of placed in a bold `<details><summary><strong>Testing and verification</strong></summary>` spoiler above the lower-priority plain trace folds (D2.6, 15 Dec rule).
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
