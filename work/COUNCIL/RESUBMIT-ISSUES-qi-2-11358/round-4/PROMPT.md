You are a strict, independent reviewer for QubesOS/qubes-issues. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/body.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/FACTS.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/title.current.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/title.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/QubesOS__qubes-issues__11358.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/QubesOS__qubes-core-admin-client__543.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/QubesOS__qubes-core-admin__1032.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/run-c543c.log
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/proof-543-README.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/SEC-KIND-XFAM-final-11358.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/source-excerpts.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/attribution-11358.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/proof-README-corrected.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/RESPONSES-round-1.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/RESPONSES-round-2.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/RESPONSES-round-3.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: This is an in-place rewrite of the body of one of our own open issues on QubesOS/qubes-issues, to the rules adopted on 14 Dec 2026 (skill qubes-description-quality, D0, D3, D4 and D6). The title changes only its tag, from [bug:mid] to [sec:low] (title.txt; title.current.txt is the title now), as the cross-family kind review confirmed (SEC-KIND-XFAM-final-11358.json). RESPONSES-round-3.md answers each point of round 3, and this revision was written by Claude Opus 5.5 on the draft by Claude Fable 5.2. The steps now contain only the two commands of the recorded run; the preparation of the backup is described as the proof documents it. PROOF_URL is a deliberate placeholder: the judge publishes the corrected proof README (proof-README-corrected.md here, which differs from the published proof-543-README.md only in its "Not covered" sentence), and the publisher then replaces PROOF_URL with that commit's permalink. The raw-log link is already public. The issue as it is now, with every comment, is in the snapshot JSON; the open fix PRs are given as snapshot JSON too. FACTS.md names the source of each claim and the file and line range of each excerpt. Check every fact in the new body against those files, check that its first lines state the four security grounds, say what a maintainer would miss or want dropped, and check that no sentence a person quoted was changed.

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
