# Responses to council round 9: EXP-U54-BSD-GUESTS-base-errata

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: clean (2 valid critiques, 0 blocking points). openai/gpt-6.3-astra and ai-gateway/gemini/gemini-4-neon: ready after the non-blocking changes. ai-gateway/gemini/gemini-4-carbon timed out after 900 s.

This round is final. The advisory, the contact request and the proof index stay byte-identical to what this round reviewed. Before deciding, I checked every point for a claim wider than its evidence, or a claim the linked lines don't show, and found none. The two points that came closest are answered with their evidence (Astra point 5, Neon point 2). Some style points on the proof index are right by the rule: W12 on lines 21, 33 and 59, and S2 on lines 3, 65, 91 and 92. These sentences passed rounds 5 to 9 unchanged and carry no claim beyond their logs, and the page passes the checker with 0 failures. I keep the reviewed page rather than reopen a clean round for style only. SUMMARY.md lists them for the next docs pass. Each point is answered below.

## openai/gpt-6.3-astra

1. Title, opening and `[sec:mid]`. Kept.
2. S6/T2, splitting "I tested the templates of drop 1 and drop 2 as shipped on Qubes OS 4.3.2, and `syspatch -l` listed no patch in either." Declined. The sentence has 22 words. Its wording came from round 8, at ai-gateway/gemini/gemini-4-neon's request, because "both templates" and "both drops" came before the drops were introduced. The suggested "I tested both drops" would bring that back.
3. Affected versions and errata. Kept.
4. S6/T2, "But dom0 sets that service only to turn it off, for new qubes when `check_updates_vm` is false." Declined. The sentence already states the default and the exception, and it's scoped to new qubes ("for new qubes"). The linked lines 1306-1309 of `qubesvm.py` show exactly that.
5. W4/T7, "On drop 2 I only listed the patches that `syspatch -c` offers". Declined. "only listed" contrasts with "installed" in the sentence before, about drop 1. The drop 2 `syspatch -l` result is in the table and in the opening ("`syspatch -l` listed no patch in either"). Nothing is claimed beyond the logs: on drop 2 both commands ran (`logs/drop2-template-checks.log`), and the updater didn't.
6. Static programs. Kept.
7. Remedies. Kept.
8. W4/T7, "update the template once after installing it". Declined. It's a suggestion for the tester guide, not a claim. The proof page has the one known way an update stops, exit 24 while `reorder_kernel` runs, in its own row.
9. Publication and evidence placement. Kept; POSTING.md item 1.
10. Contact request. Kept unchanged.
11. Disclosure. Kept.
12. Repository precedent. Agreed; no change.

Choice (one private advisory; while reporting stays off, only the contact request): kept. The judge checks private reporting again right before posting (POSTING.md item 9).

## ai-gateway/gemini/gemini-4-neon

1. The `qubes-user-calls-setup` link ends at line 55, one line before `esac`. Declined. Lines 51-55 hold the qubesdb read and all three branches of the `case`, including `2:*` (no key) treated as on. Line 56 is only the closing keyword.
2. The `qubes-sysinit.sh` link skips lines 30-39. Declined. The claim ("for app qubes, templates and net qubes") is on the linked lines 9-12, where `DEFAULT_ENABLED_NETVM`, `DEFAULT_ENABLED_PROXYVM`, `DEFAULT_ENABLED_APPVM` and `DEFAULT_ENABLED_TEMPLATEVM` each list `qubes-update-check`. Lines 66-82 show that a qubesdb value overrides them. The text claims nothing about disposables. Lines 30-39 would matter to whoever writes the change, and the proposal says to follow the Linux agent.
3. Title length. Declined, as in round 8: the title carries both facts, and it's the form title of a private advisory.
4. S2, "The README row "8.0, errata up to 035" holds for ...". Declined. The subject reaches eight tokens only because it quotes the README's value, which a reader takes as one name and matches with the linked line 23 ("| OpenBSD | 8.0, errata up to 035 | ..."). The checker's S2 detector doesn't flag it.
5. Index line 3, S2. Right by the rule: the subject has 14 words. Kept for this round, as explained above.
6. Index lines 21, 33 and 59, W12. Right by the rule. "the archive's hash" (line 21) and "the patch's files" (line 59) put the possessive on a file, and line 33 has two in one sentence ("dom0's ... the template's check"). Kept for this round, as explained above.
7. Index line 55, W7 "That holds". Declined. "That" refers back to the README listing in the sentence before. The sentence passed rounds 5 to 9 unchanged.
8. Index line 63, W3 "have the same test". Declined. "test" is the noun for the check the two linked line ranges show, not a light verb construction.
9. Index line 65, S2, and dom0 dropping `os`. The S2 part is right by the rule ("its rule for qubes that haven't been checked recently") and is kept for this round, as explained above. The `os` remark agrees with the index as it stands. The comment on line 5 of `10-qubes-agent-features.sh` says that dom0 keeps `os` only for Linux and Windows. The index says the agent "asks dom0 to set the feature `os`" and that the stale rule "counts only Linux qubes". Either way, `is_stale` doesn't count the template. No change.
10. Index line 69, W11. Kept, with its sentence in the lane note: the three static programs are named together because a maintainer rebuilds them together.
11. Index lines 91-92, S2/S3. Right by the rule for S2: the subjects have 13 and 10 words. Kept for this round, as explained above. The passives there are fine under S3, because their subjects are the topic.

Choice: kept.

## Checks

`style-check.txt`: advisory 0 failures, 1 warning (the `Models used:` line); contact request 0 failures, 0 warnings. Proof index: 0 failures, 2 warnings (line 69 and the `Models used:` line). This round reviewed the advisory, the contact request and the index byte for byte as they stand (`cmp` at about 15:14 UTC).
