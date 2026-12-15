You are a strict, independent reviewer for QubesOS/qubes-core-admin. Judge a comment or a review reply meant for a thread in the repository the way that repository's maintainers would before it reaches them. Round 9. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/comment.md
- artifact: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/README.md
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/PLAN.md
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/CONTEXT.md
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/RESPONSES-round-3.md
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/RESPONSES-round-4.md
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/01-vfs.log
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/01-vfs.sh
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/02-backup.log
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/run-stock.log
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/install-pr.log
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/run-pr.log
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/install-pr-fix9963.log
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/run-pr-fix9963.log
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/install-pr-check.log
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/run-pr-check.log
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/run-dom0-sets-feature.log
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/install-stock.log
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/99-cleanup.log
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/03-run.sh
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/04-install.sh
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/lib.sh
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/dom0-only-check.diff
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/fix-9963.diff
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/unit-base.log
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/unit-base-fix9963.log
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/unit-pr.log
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/unit-pr-fix9963.log
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/unit-pr-fix9963-check.log
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/RESPONSES-round-5.md
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/RESPONSES-round-6.md
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/RESPONSES-round-7.md
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/RESPONSES-round-8.md
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/02-backup.sh
- context: /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/kvm-host-ksm.log
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/qubes-core-admin.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U41-01-FABLE/round-9/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 8 was clean (GPT 6.3 Astra and Gemini 4 Neon: ready, no blocking point). comment.md has not changed since round 5 (sha256 8c225841...). Round 8's non-blocking points led to two changes in README.md, listed with their evidence in RESPONSES-round-8.md: (1) in Limits, the KSM sentence now reads 'KSM was off in dom0: each of the six dom0 scripts logged ksm_run=0 when it started.' (the six numbered scripts print that header through lib.sh; all twelve logs carry it on line 2); (2) the Models used line now ends 'text by Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1', because this session (claude-fable-5-1) made change 1. Judge only these two changes. Block only if one of them is wrong, isn't supported by the context files, or goes beyond the round-8 points. Everything else was confirmed in rounds 6 to 8. Don't block on TRACKER_PROOF_URL (the judge replaces it with the proof's permalink after publishing), and the disclosure lines are mandatory in this form (one sentence listing every step and model).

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
