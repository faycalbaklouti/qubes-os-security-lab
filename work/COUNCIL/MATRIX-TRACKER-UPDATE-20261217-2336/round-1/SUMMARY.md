# Council MATRIX-TRACKER-UPDATE-20261217-2336, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut matrix-tracker-20261217-v4.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 48 s |
| reader matrix-tracker-20261217-v4.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## matrix-tracker-20261217-v4.md

Cut text: `/srv/lanes/council/MATRIX-TRACKER-UPDATE-20261217-2336/round-1/cut-matrix-tracker-20261217-v4.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Of the other 87, 19 have a fix under review, 14 got a maintainer reply or triage but no fix, 52 have no reaction yet and 2 remain unreported." WITH "Of the other 87, 19 have fixes under review, 14 got a maintainer reply or triage but no fix, 52 await a response and 2 remain unreported."
- REPLACE "Under review: the maintainer opened his own draft fix on 15 Dec" WITH "Under review: the maintainer opened a draft fix on 15 Dec"
- REPLACE "Under review: ben-grande reviewed the fix and we revised it on 16 Dec" WITH "Under review: we revised the fix on 16 Dec after ben-grande's review"
- REPLACE "Fix under review: marmarek queued openQA on 16 Dec. Results arrived 17 Dec" WITH "Fix under review: marmarek queued openQA on 16 Dec; results arrived 17 Dec"
- REPLACE "Fix under review: omeg proposed another approach on 14 Dec. We sent its test results on 16 Dec" WITH "Under review: omeg proposed an alternative on 14 Dec. We sent its test results on 16 Dec"
- REPLACE "Fix under review: the libxl and stubdomain fix marmarek asked for is in QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78." WITH "Under review: marmarek's requested libxl and stubdomain fix is in QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78."
- REPLACE "On 17 Dec we sent ben-grande his requested regression tests, asked what a Windows test should expect and opened his requested draft QubesOS/qubes-core-admin#1044. ben-grande objected to the draft's approach that evening, and we revised it" WITH "On 17 Dec we sent ben-grande the regression tests and opened draft QubesOS/qubes-core-admin#1044 as he requested. We asked what a Windows test should expect. That evening he objected to the approach, and we revised the draft"
- REPLACE "Under review: the maintainer's own fix passed our test, not merged yet" WITH "Under review: the maintainer's fix passed our test, still unmerged"
- REPLACE "marmarta closed it unmerged on 15 Dec and asked for a shorter version. We rewrote it and asked to reopen it on 16 Dec" WITH "marmarta closed it unmerged on 15 Dec and asked for a shorter version. On 16 Dec we rewrote it and requested reopening"
- REPLACE "We sent these reports on 10 to 12 Dec and on 16 Dec before assigning priorities." WITH "We sent these reports on 10–12 and 16 Dec before assigning priorities."
- REPLACE "Wyng archive swap: fixed in the 08beta and 09alpha branches" WITH "Wyng archive swap: fixed in 08beta and 09alpha"
- REPLACE "Of the 12 upstream fixes, the newest came on 17 Dec with QSB-132." WITH "The latest upstream fix came on 17 Dec with QSB-132."
- REPLACE "The Xen security team answered that our 17 Dec report, where `spec-ctrl=ibpb-entry` leaves PV guests without IBPB under FRED, describes intended behaviour and not a security issue. So it's no longer an open finding, and the counts above leave it out." WITH "The Xen security team said the behaviour we reported on 17 Dec is intentional, not a security issue: `spec-ctrl=ibpb-entry` leaves PV guests without IBPB under FRED. We closed the finding and excluded it from the counts."

### Reader

1. This is a status report on 102 confirmed security findings from the Qubes OS audit. It groups unresolved findings by severity and tracks which fixes have merged, which are under review and which reports still need a response.

2. The individual findings describe what goes wrong and who is affected. The report doesn't state a problem with the tracker itself.

3. It updates the status of each finding against GitHub, mailing lists and correspondence, and excludes a finding Xen confirmed was intentional behaviour.

4. The severity groups let me find the most urgent outstanding problems first. The text doesn't explain why the lower-priority findings are grouped by response rather than listed individually.

5. I'd check that the 88 reported findings in the tables include the three merged fixes awaiting release, leaving 85 reported and two unreported among the 87 outstanding. I'd also ask whether the openQA results for `qubes-mgmt-salt#50` passed and which approach is currently under review for `qubes-issues#6829`.

6. I skimmed the long list of 31 unanswered low-priority reports and these sentences:

   > On 17 Dec we sent ben-grande the regression tests and opened draft QubesOS/qubes-core-admin#1044 as he requested.

   > We asked what a Windows test should expect.

   > That evening he objected to the approach, and we revised the draft.

   > We sent these reports on 10–12 and 16 Dec before assigning priorities.

   > Two others reached stable in gui-daemon 4.3.20 on 16 Dec, and fepitre's two builder fixes merged that day.

7. No. There is no “Testing and verification” section in the rendered text. For a status report, I'd follow the evidence link for whichever finding I needed to check.
