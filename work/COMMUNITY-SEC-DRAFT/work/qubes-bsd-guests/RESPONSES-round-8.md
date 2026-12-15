# Responses to council round 8: EXP-U54-BSD-GUESTS-base-errata

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: clean (2 valid critiques, 0 blocking points). openai/gpt-6.3-astra and ai-gateway/gemini/gemini-4-neon: ready after the non-blocking changes. ai-gateway/gemini/gemini-4-carbon timed out after 900 s. The round-8 texts are kept as `advisory-round-8.md` and `contact-request-round-8.md`.

The round was clean, but the advisory goes to one more round. Both critics found an 11-word subject in the attacker sentence, which I took from a round-7 critique (D0 S2), and the checker had printed it as an INFO prompt that I hadn't read. Three source links that ai-gateway/gemini/gemini-4-neon checked pointed at the wrong lines. The contact request is unchanged.

## openai/gpt-6.3-astra

1. Keep `[sec:mid]` and the opening. Kept.
2. S2/W7, the attacker sentence. Fixed with the critic's two sentences: "A malicious net qube can forge DNS answers. So can an attacker on the network path." The next sentence, "Either can attempt to exploit that overflow when a program in an OpenBSD qube looks up a name.", keeps the plausible-path wording of the QSBs.
3. Moving "Drop 2 ships the same libc, libz and libXpm as drop 1, byte for byte" into a fold. Declined. That sentence is what carries the drop 1 result over to drop 2 in the Affected paragraph. The table only shows that drop 1's updater replaced those libraries, and the drop 2 updater wasn't run.
4. W1/S6, "only when the `qubes-update-check` service is on, that is, when its qubesdb key is 1". Declined. The two terms are both needed. dom0 sets a service, and the next sentences say "dom0 turns it on" and "dom0 sets that service only to turn it off". The agent reads a qubesdb key, which the logs show. With the critic's sentence, "that service" in the sentence after it would have no antecedent.
5. The same "I'd expect" on the proof index. Declined. The index already marks it as a reading of code: "This part was read from the code in the table above. The runs didn't record the screen." The Limits section repeats it.
6. Evidence placement. Kept.
7. W4/T7, "since `syspatch` leaves them as they are" generalizes from drop 1. Fixed by deleting the clause, so the sentence is now "The static programs should be built against the patched libraries." I left out the critic's second sentence ("On drop 1, `syspatch` left all three unchanged."), because the paragraph before already says so: "On drop 1, the updater left three statically linked Qubes programs unchanged." It also gives OpenBSD's own reason ("OpenBSD's patch for 015 says to rebuild statically linked programs after libc").
8. S3/T2, the tester-guide sentence. Fixed with the critic's wording: "The tester guide says only a new template package updates X (lines 67-68, 85), but on drop 1 `syspatch` installed the three X errata 007, 010 and 020."
9. A blank line at `proof-index.md:45` splitting the source table. Rejected, because the file has no such line. The round-8 copy of the index is byte-identical to the published one (`cmp`), and lines 41-47 are the header, the separator and five rows, with no empty line between them (line lengths 40, 13, 336, 500, 499, 812 and 346). The first empty lines are 40 and 48, around the table.
10. "I've already published ..." and `TRACKER_SHA`. Kept. POSTING.md item 1 has the judge publish the folder and check the permalink logged out before anything is sent.
11. Contact request. Kept unchanged.
12. Repository precedent. Agreed; no change.

Choice (one private advisory; while reporting stays off, only the contact request): kept.

## ai-gateway/gemini/gemini-4-neon

1. W7/T2, "both templates" before the drops are introduced. Fixed: "I tested the templates of drop 1 and drop 2 as shipped on Qubes OS 4.3.2, and `syspatch -l` listed no patch in either." They are two template packages, 8.0.1-1 and 8.0.2-1, so "templates" is accurate. The next sentence's "both images" now has its antecedent.
2. S2, the attacker sentence. Fixed, see Astra point 2.
3. T3, repetitions. One part is fixed: "control of that program in the OpenBSD qube" is now "control of that program", because the sentence before already places the program in an OpenBSD qube. The other repetitions are declined. "for the template" replaced "for it" at this critic's own request in round 7 (W7), and the paragraph about the updater has to say which updater it means, the template's or dom0's.
4. Source links. All three are fixed after checking them. Two are in the advisory. `qubes-user-calls-setup` now links lines 51-55, the `case` that treats exit 2 (no key) as on, instead of line 8, the comment that describes it. OpenBSD's `reorder_libs` now links lines 177-274, where the closing brace is, instead of 177-262. The third is on the index: the 7-day default is `DEFAULT_UPDATE_IF_STALE = 7` on line 31 of `vmupdate.py` at `2532b67d`, and the index now links it next to lines 340-393.
5. W9, the name of the resolver bound, and "stay in our tracker". Fixed. Fold 4's summary says "the resolver bound in the image libc and in OpenBSD's patched libc". The index says "the old bound, `0x402`" where it said "the `0x402` compare" or "the old compare", and it still says "compares against" where it describes the instruction. "stay in our tracker" is now "so this report leaves them out".
6. W11 on index line 69. Kept with its sentence in the lane note, which the critic allowed: the sentence names the three static programs that a maintainer needs together to rebuild them.

Choice: kept.

## Also changed for round 9

- Index, Names and edits: the two sentences I wrote in round 8 had subjects of eight words or more. They now read "In the bare-metal log, dom0 encodes the template name in one desktop file name. There the role name appears in the same encoding: `_openbsd_d8` for `openbsd-8`." and "In the drop 2 template log and its script, internal labels are replaced."
- Not changed: the other INFO prompts on the index (lines 3, 55, 65, 91 and 92) are on sentences that rounds 5 to 8 reviewed unchanged, and I re-read them.

## Checks

`style-check.txt`: advisory 0 failures, 1 warning (the `Models used:` line), and no S2 prompt; contact request 0 failures, 0 warnings. Proof index: 0 failures, 2 warnings (line 69, and the `Models used:` line). Leftover scan of the three proof folders: 0.
