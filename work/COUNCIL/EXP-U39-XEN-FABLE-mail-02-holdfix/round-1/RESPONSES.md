# Responses to council EXP-U39-XEN-FABLE-mail-02-holdfix, round 1 (plan)

Critic: GPT 6.3 Astra (openai/gpt-6.3-astra, 74 s), 2 blocking points, verdict "blocks submission", choice B. Author of the plan and of these answers: Claude Opus 5.5 (anthropic/claude-opus-5-5).

## Blocking

1. The plan omits the final mechanical check. Accepted, fixed in the plan: after the edit, `style-check --kind mail --repo xen-project/xen --title "<Subject>"` runs on the final file, every warning gets its sentence, and the new SHA-256 goes into the item, because the pre-judge's hash (23d8f4eb...) no longer matches once the line changes. The check already ran on a draft with only this edit: 0 failures and 1 warning (S6 on the `Models used:` line), the same result as the queued text.
2. The cut pass could remove evidence limits. Accepted, fixed in the plan: a cut is taken only if it keeps the required facts and every qualification and test limit, such as "By reading", "By reading only", "probably", "I ran only 4.19.6" and the nested-lab setup. A cut that drops one is reversed, with the reason in round 2's RESPONSES.md.

## Non-blocking

1. 550 advisories against the judge's 551 rows. Accepted. The XSA index table has 551 rows, and one of them is the header, so it lists 550 advisories. The plan now says that both checks show XSA-552 as the newest advisory.
2. Use the collective review credit and don't count failed reviews. Accepted. Option B names the reviewers together ("review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon"), as the 08 and 09 reports do. The plan's problem statement now names only critics that gave a valid review: GPT 6.3 Astra in mail round 6, Gemini 4 Neon in plan round 1. It counts no failed or timed-out critic.
3. Split the `Models used:` line into parallel sentences. Rejected. Our 08 and 09 reports to the same list carry the same one-line form, and three reports from one sender should read alike. The disclosure rule's form for items like these is one `Models used:` line followed by `Written with AI assistance.`. The S6 warning is answered as in the lane SUMMARY: the rule keeps that line in one piece.
4. Cite Stefano Stabellini's reply; the repository guide covers patches, not bug reports. Accepted. The preference paragraph now cites msg01088, which asks for bug reports "ideally with a short description and a reproducer". It also says that Xen's AGENTS.md and the repository guide cover AI attribution in patches, not how a bug report names models.
5. Keep plain text and the existing permalink, and review the subject separately. Accepted, and that is the plan: the title goes into round 2 as its own artifact, and the text stays plain with the permalink unchanged.
6. Keep the release apart from the technical checks. Accepted as a note. The release (ORCHESTRATOR-DECISIONS.md, 17 Dec 01:09 UTC) ends the hold reason. The technical re-checks in the plan's Checks section are this lane's own work (Claude Opus 5.5), not part of the critic's review.

## Choice

B, the critic's choice too.
