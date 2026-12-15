You are a strict, independent reviewer for QubesOS/qubes-issues. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 3. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11399/round-3/inputs/body.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11399/round-3/inputs/CONTEXT-ALL.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11399/round-3/inputs/title.current.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11399/round-3/inputs/11399.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11399/round-3/inputs/style-check.round-3.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11399/round-3/inputs/EVIDENCE-round-2.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11399/round-3/inputs/run-11399-2.raw.log
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11399/round-3/inputs/run-11399-2.sh
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11399/round-3/inputs/RESPONSES-round-1.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11399/round-3/inputs/RESPONSES-round-2.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11399/round-3/inputs/PLAN.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11399/round-3/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11399/round-3/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11399/round-3/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11399/round-3/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 3. body.md was revised after round 2: RESPONSES-round-2.md answers every point of round 2 and RESPONSES-round-1.md those of round 1. Judge the text exactly as a judge would put it into the issue. Check every fact against the run (run-11399-2.sh and its unedited output run-11399-2.raw.log), the cited code (EVIDENCE-round-2.txt, or the qubes-core-qrexec clone on the lab host) and the issue as it is now, and name each place where the text says more than they show. The throwaway qubes are now named test-caller, test-target and test-gui (raw log: e2e-qi7-w, -p and -g), because a default install already has qubes named work and personal; the fold is the raw log with these names and the policy file renamed, and one line about a kernel memory setting left out. The model line's review list names the critics with a valid critique in rounds 1 and 2.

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
