You are a strict, independent reviewer for QubesOS/qubes-issues. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 3. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/inputs/body.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/inputs/CONTEXT-ALL.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/inputs/title.current.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/inputs/11403.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/inputs/style-check.round-3.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/inputs/EVIDENCE.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/inputs/EVIDENCE-round-3.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/inputs/README.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/inputs/pt-shipped.log
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/inputs/pt-pt5.log
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/inputs/t6l-pt-wrap.sh
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/inputs/t6l-pt-guest.py
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/inputs/xen_pt-patch0005-fix.diff
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/inputs/RESPONSES-round-1.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/inputs/RESPONSES-round-2.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/inputs/PLAN.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11403/round-3/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 3. body.md was revised after round 2, which was incomplete (one valid critique; both Gemini critics timed out): RESPONSES-round-2.md answers every point of that critique, RESPONSES-round-1.md those of round 1, and the last section of PLAN.md records the decision. Judge the text exactly as a judge would put it into the issue. The evidence is the published proof folder at tracker commit 8c6daa1d (EVIDENCE.txt has the excerpts, and the folder's README.md, pt-shipped.log, pt-pt5.log, t6l-pt-wrap.sh and t6l-pt-guest.py are given), patch 0005 at 45b6b86 in qubes-vmm-xen-stubdom-linux, and EVIDENCE-round-3.txt (the QEMU version the stubdomain builds, the BAR handler of QEMU 9.0.2 that the text now links, and the check that no Qubes patch changes that handler). Check every fact against these and the issue as it is now, and name each place where the text says more than they show.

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
