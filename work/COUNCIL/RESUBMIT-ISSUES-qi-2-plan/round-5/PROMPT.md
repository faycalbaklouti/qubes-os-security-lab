You are a strict, independent reviewer for QubesOS/qubes-issues. Judge a plan for a change or a text, with its options and trade-offs, written before any code or prose the way that repository's maintainers would before it reaches them. Round 5. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-plan/round-5/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-plan/round-5/inputs/plan-RESPONSES-round-1.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-plan/round-5/inputs/plan-RESPONSES-round-2.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-plan/round-5/inputs/plan-RESPONSES-round-3.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-plan/round-5/inputs/plan-RESPONSES-round-4.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-plan/round-5/inputs/FACTS.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-plan/round-5/inputs/body-11350.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-plan/round-5/inputs/body-11351.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-plan/round-5/inputs/body-11354.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-plan/round-5/inputs/body-11355.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-plan/round-5/inputs/body-11356.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-plan/round-5/inputs/body-11358.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-plan/round-5/inputs/body-11359.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-2-plan/round-5/inputs/body-11362.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-2-plan/round-5/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-2-plan/round-5/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-2-plan/round-5/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-2-plan/round-5/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: This is the arbiter round (round 5) of the plan council for an in-place rewrite of eight of our own open issues on QubesOS/qubes-issues. Four rounds are done; round 4 blocked on 9 points. plan-RESPONSES-round-4.md answers each one: most were accepted, with changes in version 6 of PLAN.md and in four bodies (#11354, #11355, #11358, #11359; their prose rounds run now). A few points were kept against a critic, each with its reason: #11358's preparation stays prose because the run didn't log those commands; one more council round on #11358 after the publisher replaces PROOF_URL and PROOF_BASE (GPT asked for it, Neon for none); "fixes this and explains the cause" stays in three bodies; #11359's tested-build note stays in Additional information; #11350 keeps "This is the log linked below"; #11354 keeps its opening clause. For each point that is still open, say which side the QubesOS/qubes-issues maintainers would take, with evidence from the norms files or a maintainer comment. Then judge version 6 as a whole against the eight bodies in the context (body-<n>.md, current text).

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
