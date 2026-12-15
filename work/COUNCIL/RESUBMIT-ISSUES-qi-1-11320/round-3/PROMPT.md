You are a strict, independent reviewer for QubesOS/qubes-issues. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 3. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-ISSUES-qi-1-11320/round-3/inputs/body.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-1-11320/round-3/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-1-11320/round-3/inputs/title.current.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-1-11320/round-3/inputs/QubesOS__qubes-issues__11320.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-1-11320/round-3/inputs/pr-QubesOS__qubes-core-agent-linux__705.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-1-11320/round-3/inputs/RESPONSES.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-1-11320/round-3/inputs/RESPONSES.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-1-11320/round-3/inputs/RESPONSES.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-1-11320/round-3/inputs/run.txt
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-1-11320/round-3/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-1-11320/round-3/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-1-11320/round-3/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-1-11320/round-3/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: This is an in-place rewrite of the body of one of our own open issues on QubesOS/qubes-issues, to the rules adopted on 14 Dec 2026 (skill qubes-description-quality, D3 and D4). The title and its kind tag stay as they are (title.current.txt): the brief allows a title change only where the kind tag changed, and it did not. The issue as it is now, with every comment, is in the snapshot JSON; the linked fix PR (or the closed PR thread) is given too. Check every fact in the new body against those files and the linked trace, say what a maintainer would miss or want dropped, and check that no sentence a person quoted in a comment was changed. The review list in the Models used line names the earlier reviewers from our attribution record plus this council's critics. The RESPONSES.md files of the earlier rounds say what was decided and why; a point settled there needs new evidence to be raised again. Two models wrote the text: Claude Opus 5.5 wrote the draft, the round-1 revision and this revision (15 Dec), and Claude Fable 5.2 wrote the round-2 revision; the model line names both. This is the second run of round 3. The first run was stopped before its third critic started (a slot problem on the council host, no refusal); its two critiques, from Gemini 4 Neon and Claude Opus 5.5, are answered in round-3-stopped/RESPONSES.md, given as context, and this run judges the text revised from them. The fold and the Actual block now come from one run of exactly these steps on stock qubes-core-agent-networking 4.3.48 (run.txt in the context; the host line is kept apart). The raw-log link contains the token TRACKER_SHA on purpose: a lane can't publish to the tracker, so the judge publishes the proof folder proof-for-publish/QubesOS__qubes-issues__11320__stock-4.3.48/ and replaces the token with the tracker commit.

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
