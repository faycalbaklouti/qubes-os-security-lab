You are a strict, independent reviewer for QubesOS/qubes-issues. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 1. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11373/round-1/inputs/body.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11373/round-1/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11373/round-1/inputs/title.current.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11373/round-1/inputs/SOURCES.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11373/round-1/inputs/issue.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11373/round-1/inputs/attr.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11373/round-1/inputs/pr.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11373/round-1/inputs/pr2.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11373/round-1/inputs/README.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11373/round-1/inputs/b.log
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11373/round-1/inputs/run.sh
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11373/round-1/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11373/round-1/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11373/round-1/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11373/round-1/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: This is an in-place rewrite of the body of our own open issue QubesOS/qubes-issues#11373, to the rules adopted on 14 Dec 2026 (skills qubes-description-quality D3, D4 and D6, and clear-human-communication). The title and its kind tag stay as they are (title.current.txt): the brief allows a title change only where the kind tag changed, and it did not. Our fix PR for this issue is open, so the body follows the maintainers' steer that the PR carries the explanation: a short pointer issue with the six template headings, steps taken from the commands that ran, the decisive verbatim lines in Actual, and links to the source, the PR and the published proof, with no folds (PLAN.md has the options; please say which one you would pick). The issue has no comments, so no quoted sentence constrains the text. Please check every number and claim in body.md against the context files: the issue snapshot (issue.json), the PR snapshot (pr.json), the proof README and raw logs, and SOURCES.md, which holds the exact lines at each source permalink. Check that the steps as written would produce the Actual output, and say what a maintainer would miss or want dropped. The Models used line takes finding, verification and any earlier review from attr.json (our attribution record); its review list names the critics of this council that complete a valid review; the text is by Claude Opus 5.5, which wrote this rewrite as the refusal fallback for Claude Fable 5.2, and the unchanged title keeps its original author. The rework lane for core-admin#1016 plans to drop its lock and its clockvm=dom0 commit and keep a 10 s timeout, so the body only says that #1016 bounds the wait. qubesdb#89 cross-references this issue but describes itself as having no user-visible change, so the body leaves it out. The 33 pages per connection figure is stated in the core-admin-linux#253 PR body (pr2.json), which the body links.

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
