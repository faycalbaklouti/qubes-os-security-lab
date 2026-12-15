You are a strict, independent reviewer for QubesOS/qubes-issues. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-4/inputs/body.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-4/inputs/CONTEXT-ALL.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-4/inputs/title.current.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-4/inputs/11402.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-4/inputs/style-check.round-4.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-4/inputs/EVIDENCE.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-4/inputs/EVIDENCE-round-2.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-4/inputs/run-11402.sh
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-4/inputs/run.log
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-4/inputs/README.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-4/inputs/README-545-truncated-chunks.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-4/inputs/v2-regression-base.log
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-4/inputs/RESPONSES-round-1.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-4/inputs/RESPONSES-round-2.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-4/inputs/RESPONSES-round-3.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-4/inputs/PLAN.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 4. body.md was revised after round 3: RESPONSES-round-3.md answers every point of round 3, and RESPONSES-round-1.md and RESPONSES-round-2.md those of the earlier rounds. Round 3's two blocking points are fixed: the cause paragraph now puts the worker's exit code 0 first (so the restore gets no error, on 4.3.36 and main alike) and the 4.3.36 catch of an exception from _restore_vm_data() second, and the missing-chunk sentences say only what README-545-truncated-chunks.md shows. Judge the text exactly as a judge would put it into the issue. The run behind the steps, the excerpt and the fold is run-11402.sh with its output run.log (stock R4.3.2 dom0, qubes-core-admin-client 4.3.36; the log keeps the names e2e-qi7-bk and e2e-qi7-bk-1, renamed test-qube and test-qube-1 in the text). EVIDENCE-round-2.txt holds the code read on the qubes-core-admin-client clone; v2-regression-base.log is the published unit test log the text cites (lines 258-268). Check every fact against these and the issue as it is now, and name each place where the text says more than they show.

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
