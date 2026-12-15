You are a strict, independent reviewer for QubesOS/qubes-issues. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 1. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11386/round-1/inputs/body.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11386/round-1/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11386/round-1/inputs/title.current.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11386/round-1/inputs/title.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11386/round-1/inputs/attribution-11386.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11386/round-1/inputs/issue-11386-snapshot.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11386/round-1/inputs/kind-review-11386.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11386/round-1/inputs/pr-for-11386.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11386/round-1/inputs/stock-prepare-chroot-base-c668a71.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11386/round-1/inputs/template-repos-check-11386.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11386/round-1/inputs/test-log-11386-e2e-ab-tampered-digests.log.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11386/round-1/inputs/test-record-11386-README.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11386/round-1/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11386/round-1/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11386/round-1/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11386/round-1/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: This is an in-place rewrite of the body of one of our own open issues on QubesOS/qubes-issues, to the rules adopted on 14 Dec 2026 (skill qubes-description-quality: D0, D3, D4, D6). PLAN.md holds the options and my choice: judge that choice too, and name in CHOICE the option the maintainers would prefer. The title changes with the kind tag, from title.current.txt to title.txt, as the cross-family kind review confirmed (kind-review file); I kept that review's title word for word. The issue as it is now is in the snapshot JSON (it has no comments), the open fix PR with its comments is in pr-for-11386.md, and the page the body links is given as test-record or linked-trace, with the scripts and logs behind it. Check every fact, number and command of the new body against those files, say what a maintainer would miss or want dropped, and check that no sentence a person quoted was changed. Our PR for the issue is open, so the issue is meant to stay short and point to it. About the Models used line: finding and verification come from attribution-11386.json (the PR's entry counts where the body cites the PR's test record); the review list names this council's critics and is right only for those who complete a review, so I correct it after each round; the title's author is named because the title is not mine.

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
