You are a strict, independent reviewer for QubesOS/qubes-issues. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 2. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-ISSUES-qi-3-11366/round-2/inputs/body.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-3-11366/round-2/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-3-11366/round-2/inputs/title.current.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-3-11366/round-2/inputs/issue-11366-current-thread.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-3-11366/round-2/inputs/new-proof-README.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-3-11366/round-2/inputs/new-proof-probe.py.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-3-11366/round-2/inputs/new-proof-run.log
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-3-11366/round-2/inputs/new-proof-server-setup.sh.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-3-11366/round-2/inputs/new-proof-steps.sh.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-3-11366/round-2/inputs/pr-qubes-app-linux-split-gpg2-43.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-3-11366/round-2/inputs/proof-README-split-gpg2-pr43.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-3-11366/round-2/inputs/RESPONSES-round-1.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-3-11366/round-2/inputs/CHANGES-since-round-1.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-3-11366/round-2/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-3-11366/round-2/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-3-11366/round-2/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-3-11366/round-2/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: This is an in-place rewrite of the body of one of our own open issues on QubesOS/qubes-issues, to the rules adopted on 14 Dec 2026 (skill qubes-description-quality, D0, D3, D4 and D6). Earlier rounds were answered in RESPONSES-round-<n>.md, and CHANGES-since-round-1.md says what changed after round 1 and why. The title is not part of this edit: the lane brief allows a title change only where the kind tag changed, the kind-tag changes of #11363, #11364 and #11372 are live since 14 Dec 21:05 UTC, and title.current.txt holds the live title, so don't judge the title. The issue as it is now, with every comment, is in issue-11366-current-thread.txt (GitHub snapshot of 15 Dec 11:00 UTC). The linked fix PR with its reviews and comments, the proof README and the raw run logs and scripts are given as context. Check every fact in the new body against those files, say what a maintainer would miss or want dropped, and check that no sentence a person quoted in a comment was changed. A fold holds an excerpt of a raw log with the substitutions and cuts that the text declares. PROOF_URL, where it occurs, is a placeholder that the publisher replaces with the tracker permalink of the proof folder whose README is given as context. The Models used line follows the lane brief: earlier steps come from the attribution record, with unknown where it names no model (the word every one of our issues and PRs uses); the title entry names who wrote the live title; the review entry names the critics whose reviews returned in this council, by the model that actually answered.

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
