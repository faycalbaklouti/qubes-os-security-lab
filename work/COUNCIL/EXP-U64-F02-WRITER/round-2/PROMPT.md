You are a strict, independent reviewer for coreboot/seabios. Judge a mailing-list mail (patch, cover letter or reply) the way that repository's maintainers would before it reaches them. Round 2. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U64-F02-WRITER/round-2/inputs/seabios-cbfs-payload-mail.txt
- context: /srv/lanes/council/EXP-U64-F02-WRITER/round-2/inputs/PLAN.md
- context: /srv/lanes/council/EXP-U64-F02-WRITER/round-2/inputs/RESPONSES.md
- context: /srv/lanes/council/EXP-U64-F02-WRITER/round-2/inputs/NOTES.md
- context: /srv/lanes/council/EXP-U64-F02-WRITER/round-2/inputs/seabios-Contributing.md
- context: /srv/lanes/council/EXP-U64-F02-WRITER/round-2/inputs/seabios-Mailinglist.md
- context: /srv/lanes/council/EXP-U64-F02-WRITER/round-2/inputs/qemu-llm-usage-policy.txt
- context: /srv/lanes/council/EXP-U64-F02-WRITER/round-2/inputs/seabios-source-excerpts.txt
- context: /srv/lanes/council/EXP-U64-F02-WRITER/round-2/inputs/related-changes.txt
- context: /srv/lanes/council/EXP-U64-F02-WRITER/round-2/inputs/compare.txt
- context: /srv/lanes/council/EXP-U64-F02-WRITER/round-2/inputs/variants.log
- context: /srv/lanes/council/EXP-U64-F02-WRITER/round-2/inputs/evlog.txt
- context: /srv/lanes/council/EXP-U64-F02-WRITER/round-2/inputs/serial.log
- context: /srv/lanes/council/EXP-U64-F02-WRITER/round-2/inputs/pcrs.txt
- context: /srv/lanes/council/EXP-U64-F02-WRITER/round-2/inputs/A.config
- context: /srv/lanes/council/EXP-U64-F02-WRITER/round-2/inputs/README.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U64-F02-WRITER/round-2/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U64-F02-WRITER/round-2/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U64-F02-WRITER/round-2/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U64-F02-WRITER/round-2/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: This is the exact plain-text mail (header block, blank line, body) that would go to seabios@seabios.org as a new thread; PROOF_URL will be replaced by the permalink of the proof README, the only change allowed. Check every factual claim against the logs and the source excerpts, check that it follows the round-1 decisions in PLAN.md and RESPONSES.md, and judge whether Kevin O'Connor would understand and act on it from this text alone.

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
