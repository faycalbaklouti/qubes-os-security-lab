You are a strict, independent reviewer for QubesOS/qubes-issues. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 3. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11382/round-3/inputs/body.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11382/round-3/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11382/round-3/inputs/title.current.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11382/round-3/inputs/title-history.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11382/round-3/inputs/title.proposed.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11382/round-3/inputs/RESPONSES-round-3-interrupted.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11382/round-3/inputs/aem-docs-security-considerations.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11382/round-3/inputs/attribution-11382.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11382/round-3/inputs/issue-11382-snapshot.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11382/round-3/inputs/kind-review-11382.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11382/round-3/inputs/pr-for-11382.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11382/round-3/inputs/test-log-11382-stock-boot5-label.log.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11382/round-3/inputs/test-record-11382-README.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11382/round-3/inputs/test-trace-11382-stock.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11382/round-3/inputs/RESPONSES-round-1.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11382/round-3/inputs/RESPONSES-round-2.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11382/round-3/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11382/round-3/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11382/round-3/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-5-11382/round-3/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: This is an in-place rewrite of the body of one of our own open issues on QubesOS/qubes-issues, to the rules adopted on 14 Dec 2026 (skill qubes-description-quality: D0, D3, D4, D6). PLAN.md holds the options; RESPONSES-round-*.md answer every point of the earlier rounds and record the choice made (one fold with the observed trace, because the user's rule 6a asks an issue that claims a live result to carry its trace in a fold). Judge that choice too, and name in CHOICE the option the maintainers would prefer. The title stays as it is (title.current.txt): the brief for this rewrite allows a new title only where the kind tag changed, and it did not. Where the title is Gemini's wording, a rewritten title is proposed to the orchestrator separately (title.proposed.txt, context only); it is not part of this edit. title-history.json lists every rename of the title. The issue as it was before this rewrite is in the snapshot JSON (it has no comments), the open fix PR with its comments is in pr-for-11382.md, and the pages the body links are given as test-record or linked-trace files. Runs of the body's own steps made by this lane (14 Dec 2026, and 15 Dec 2026 for #11386) are given as proof-README and proof-run files where they exist: that folder is what PROOF_URL in the fold will point to (the publisher replaces it with the permalink), and the fold must match its run.log. Check every fact, number and command of the new body against those files, say what a maintainer would miss or want dropped, and check that no sentence a person quoted was changed. Our PR for the issue is open, so the issue is meant to stay short and point to it. About the Models used line: finding and verification come from attribution-11382.json (the PR's entry counts where the body cites the PR's test record), plus the model of this lane where a 14 Dec run of the steps is folded in; the review list names every model that completed a critique of this text in the earlier rounds of this council (critics that failed or only returned their routing sentence are left out), plus Gemini 4 Carbon, because council.py's pool for this round is GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (the author's model is excluded and no Fable route is up); if a critic of this round fails, or this round adds a model that is not named, the line is corrected and one more round runs. Round 3 first started on 15 Dec 2026 at 10:39 UTC and was cut off at 10:44 UTC when the lane's run ended; where one of its critiques had finished, it and the answers to it are in RESPONSES-round-3-interrupted.md, and this is round 3 run again on the revised text. The text was written by Claude Fable 5.2 and revised by Claude Opus 5.5 (refusal fallback on 14 Dec, writer gate on 15 Dec while Fable 5.2 is unavailable). A 'title wording by Gemini 4 Neon' clause stays only where the posted title is still Gemini's wording, because the brief allows a new title only where the kind tag changed.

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
