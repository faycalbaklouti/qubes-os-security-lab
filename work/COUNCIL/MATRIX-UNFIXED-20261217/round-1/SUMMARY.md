# Council MATRIX-UNFIXED-20261217, round 1 (reply, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut matrix-unfixed-20261217.v2.md: openai/gpt-6.3-astra | 19 cuts applied, 0 not found | - | - | 41 s |
| reader matrix-unfixed-20261217.v2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## matrix-unfixed-20261217.v2.md

Cut text: `/srv/lanes/council/MATRIX-UNFIXED-20261217/round-1/cut-matrix-unfixed-20261217.v2.md` (19 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Security findings from our audit that aren't fixed upstream yet, highest priority first (corrected 17 Dec)" WITH "Our audit's unresolved security findings, highest priority first (corrected 17 Dec)"
- REPLACE "the first version of this list had several states wrong or out of date." WITH "several entries in the first list were wrong or outdated."
- REPLACE "We re-checked every item on 17 Dec around 02:30 UTC against GitHub, the mailing lists, our mail and the code of each project." WITH "Around 02:30 UTC on 17 Dec, we rechecked every item against GitHub, mailing lists, our mail and each project's code."
- REPLACE "Every item with its evidence:" WITH "All findings and evidence:"
- REPLACE "Fix under review: marmarek reviewed it on 15 and 16 Dec, and the revision went out on 16 Dec" WITH "Fix under review: marmarek reviewed it on 15 and 16 Dec. We sent the revision on 16 Dec"
- REPLACE "Fix under review: we answered DemiMarie's question of 16 Dec the same day" WITH "Fix under review: DemiMarie asked and we answered on 16 Dec"
- REPLACE "Fix under review: the Heads maintainer wrote his own fix, linuxboot/heads#2295, a draft of 15 Dec" WITH "Fix under review: the Heads maintainer opened his own draft fix on 15 Dec"
- REPLACE "Qubes will apply the official Xen patch when there is one." WITH "Qubes will apply the official Xen patch when available."
- REPLACE "Fix merged on 16 Dec, with no R4.3 package yet" WITH "Fix merged 16 Dec. No R4.3 package yet"
- REPLACE "Fix under review: ben-grande reviewed it on 16 Dec, and the revision went out the same day" WITH "Fix under review: ben-grande reviewed it and we sent the revision on 16 Dec"
- REPLACE "Fix under review: marmarek asked for changes on 11 Dec, and our revision of 15 Dec waits for him" WITH "Fix under review: marmarek requested changes on 11 Dec. Our 15 Dec revision awaits his review"
- REPLACE "Fix under review: DemiMarie's request of 14 Dec is in the revision of 16 Dec" WITH "Fix under review: the 16 Dec revision addresses DemiMarie's 14 Dec request"
- REPLACE "Closed unmerged by marmarta on 15 Dec, who asked for a concise rewrite. We rewrote it and asked her on 16 Dec to reopen it" WITH "marmarta closed it unmerged on 15 Dec and asked for a shorter version. We rewrote it and asked her to reopen it on 16 Dec"
- REPLACE "The 4.2 to 4.3 upgrade adds the disk of a qube to the LVM devices file of dom0" WITH "The 4.2 to 4.3 upgrade adds a qube's disk to dom0's LVM devices file"
- REPLACE "These went out as security reports on 10 to 12 and 16 Dec, before we tagged priorities." WITH "We sent these security reports on 10–12 and 16 Dec, before assigning priorities."
- REPLACE "Wyng archive swap: fixed in the 08beta and 09alpha branches, not released yet," WITH "Wyng archive swap: fixed in the 08beta and 09alpha branches,"
- REPLACE "The 16 findings not reported yet (5 medium, 10 low, 1 not rated) wait for review, for our pause on new reports of 15 Dec to be lifted, or for a decision by burazicu." WITH "The 16 unreported findings (5 medium, 10 low, 1 not rated) await review, the end of our 15 Dec pause on new reports, or burazicu's decision."
- REPLACE "The 11 fixed ones include the gui-daemon 4.3.20 fixes, in stable since 16 Dec, and the two builder fixes by fepitre, merged on 16 Dec." WITH "Of the 11 upstream fixes, gui-daemon 4.3.20 reached stable on 16 Dec and fepitre's two builder fixes merged that day."
- DELETE "The tracker page lists both groups."

### Reader

1. This is a corrected status report on 98 security findings from the Qubes OS audit. It groups outstanding findings by priority and tells maintainers which fixes are under review, which reports have received a response and which have yet to be filed.

2. The previous list contained incorrect or outdated information, so maintainers couldn't reliably tell which findings still needed attention. The individual findings describe risks to Qubes users and users of related projects, although the low-priority section gives only references.

3. The report replaces the earlier list with statuses rechecked on 17 December. It distinguishes fixes merged but not released from the 11 findings counted as fixed upstream. It proposes no code change.

4. The earlier list was inaccurate. Sorting by priority lets maintainers see the most urgent outstanding findings first, and the references let them check individual reports.

5. What qualifies as “fixed upstream” rather than “merged but not released”? The closing sentence mentions two builder fixes that merged on 16 December without saying whether they shipped. I'd also ask when the pause on new reports ends and which of the 16 unreported findings need a decision.

6. I would have skimmed these sentences:

   > Around 02:30 UTC on 17 Dec, we rechecked every item against GitHub, mailing lists, our mail and each project's code.

   > We sent these security reports on 10–12 and 16 Dec, before assigning priorities.

   I'd also have skipped the long list of 17 low-priority references without descriptions.

7. No. There is no “Testing and verification” section, and this is a status report rather than a proposed fix. I'd open the linked evidence for any finding whose status I needed to verify.
