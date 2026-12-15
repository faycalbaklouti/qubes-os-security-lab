You are a strict, independent reviewer for QubesOS/qubes-issues. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 5. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/body.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/FACTS.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/title.current.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/title.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/QubesOS__qubes-issues__11358.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/QubesOS__qubes-core-admin-client__543.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/QubesOS__qubes-core-admin__1032.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/run-c543c.log
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/proof-543-README.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/SEC-KIND-XFAM-final-11358.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/source-excerpts.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/attribution-11358.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/plan-RESPONSES-round-4.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/proof-README-corrected.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/RESPONSES-round-1.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/RESPONSES-round-2.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/RESPONSES-round-3.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/RESPONSES-round-4.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-2-11358/round-5/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: This is an in-place rewrite of the body of one of our own open issues on QubesOS/qubes-issues, to the rules adopted on 14 Dec 2026 (skill qubes-description-quality, D0, D3, D4 and D6). The last prose round was clean. Plan council round 4 then asked for changes to this body, made by Claude Opus 5.5: a tag-listing step (qvm-tags test-appvm list) with Expected and Actual renumbered, "From the code, I expect the next paranoid restore to clear it", the raw-log link written as PROOF_BASE/raw/run-c543c.log, and Gemini 4 Carbon in the review list. PROOF_URL and PROOF_BASE are the tokens that proof_step.py replaces when it publishes the corrected proof folder (proof-README-corrected.md differs from the tracker README in one sentence); the judge then runs one more council round on the substituted body. The title changes only its tag, to [sec:low] (title.txt), as the cross-family kind review decided. plan-RESPONSES-round-4.md and the update note at the end of the last RESPONSES file explain why; FACTS.md lists the source of each new sentence. Check the changed parts against their sources, check the whole body once more, and say whether anything blocks posting it. The issue as it is now is in the snapshot JSON; no comment quotes a sentence of the body.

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
