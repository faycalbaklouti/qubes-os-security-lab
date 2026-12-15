You are a strict, independent reviewer for QubesOS/qubes-issues. Judge a comment or a review reply meant for a thread in the repository the way that repository's maintainers would before it reaches them. Round 8. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/TIGHTEN-COMMENTS-r19/round-8/inputs/comment.md
- context: /srv/lanes/council/TIGHTEN-COMMENTS-r19/round-8/inputs/PLAN-1030.md
- context: /srv/lanes/council/TIGHTEN-COMMENTS-r19/round-8/inputs/thread.md
- context: /srv/lanes/council/TIGHTEN-COMMENTS-r19/round-8/inputs/original.md
- context: /srv/lanes/council/TIGHTEN-COMMENTS-r19/round-8/inputs/comment-tree-54a5114e.md
- context: /srv/lanes/council/TIGHTEN-COMMENTS-r19/round-8/inputs/pr-1030-live.diff
- context: /srv/lanes/council/TIGHTEN-COMMENTS-r19/round-8/inputs/revision-1030.patch
- context: /srv/lanes/council/TIGHTEN-COMMENTS-r19/round-8/inputs/revision-1030-FACTS.md
- context: /srv/lanes/council/TIGHTEN-COMMENTS-r19/round-8/inputs/revision-1030-push.md
- context: /srv/lanes/council/TIGHTEN-COMMENTS-r19/round-8/inputs/RESPONSES-round-7.md
- context: /srv/lanes/council/TIGHTEN-COMMENTS-r19/round-8/inputs/RESPONSES-round-8-attempt-1.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/TIGHTEN-COMMENTS-r19/round-8/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/TIGHTEN-COMMENTS-r19/round-8/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/TIGHTEN-COMMENTS-r19/round-8/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/TIGHTEN-COMMENTS-r19/round-8/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Confirmation round after round 7 (blocking: 2 points, Gemini 4 Neon). Compare comment.md with /srv/lanes/council/TIGHTEN-COMMENTS-r19/round-7/inputs/comment.md: only sentence 4 of the first paragraph ("So it also fails if restore stops fixing ownership.") and the closing line ("patch, first tests and their runs by Claude Opus 5.5, reworked tests and their runs by Claude Fable 5.2") changed. PLAN-1030.md ("Choice" and the note of 11:15 UTC) now applies neither text while judge item RESUBMIT-CODE-core-admin-w2d-1030 is open, applies comment.md only after its push gives #1030 tree 131973b2, keeps comment-tree-54a5114e.md for the case that the item is held or dropped, and holds on any reply, quote or edit. RESPONSES-round-7.md answers every point of round 7. revision-1030-FACTS.md and revision-1030-push.md are the #1030 lane's versions of 15 Dec 10:55 UTC: step 4 now points at this item. The thread was read again at 11:03 UTC: no reply, quote or edit; #1030 is still on head 323a8efc. Say whether anything else changed, whether both blocking points are resolved, whether each sentence is true of both trees (pr-1030-live.diff and revision-1030.patch) and the closing line true of the records, and whether any blocking point remains in this exact text and queue condition. This is the second attempt of round 8 on the same text: the first was stopped while its spare critic waited for a slot under limits that changed during the run; its answers (GPT 6.3 Astra and Gemini 4 Neon, both ready, no blocking point) and my responses are in RESPONSES-round-8-attempt-1.md. Judge the text and the queue condition yourself.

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
