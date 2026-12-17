# Council MATRIX-TRACKER-UPDATE-20261217-2043, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut matrix-tracker-20261217-2043.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 39 s |
| reader matrix-tracker-20261217-2043.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## matrix-tracker-20261217-2043.md

Cut text: `/srv/lanes/council/MATRIX-TRACKER-UPDATE-20261217-2043/round-1/cut-matrix-tracker-20261217-2043.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "4 have merged fixes that aren't in a stable release yet" WITH "4 have merged fixes awaiting stable release"
- REPLACE "15 got a maintainer answer or triage without a fix" WITH "15 got a maintainer reply or triage but no fix"
- REPLACE "gui-daemon 4.3.21 with the fix reached the R4.3 testing repositories the same day" WITH "The fix reached R4.3 testing in gui-daemon 4.3.21 that day"
- REPLACE "No reply from Xen and no advisory yet" WITH "No Xen reply or advisory yet"
- REPLACE "Fix approved by omeg on 10 Dec, not merged yet" WITH "omeg approved the fix on 10 Dec; not merged"
- REPLACE "Fix approved by fepitre on 16 Dec, not merged yet" WITH "fepitre approved the fix on 16 Dec; not merged"
- REPLACE "On 17 Dec we sent ben-grande the regression tests he asked for, with a question on what a Windows test should expect, and opened QubesOS/qubes-core-admin#1044, the draft he asked for" WITH "On 17 Dec we sent ben-grande his requested regression tests, asked what a Windows test should expect and opened his requested draft QubesOS/qubes-core-admin#1044"
- REPLACE "marmarta closed it unmerged on 15 Dec and asked for a shorter version. On 16 Dec we rewrote it and requested reopening" WITH "marmarta closed it unmerged on 15 Dec and asked for a shorter version. We rewrote it and asked to reopen it on 16 Dec"
- REPLACE "the SeaBIOS report mailed on 17 Dec, the igb RFC series mailed on 17 Dec, three reports mailed to the Xen security team on 17 Dec, and a xen-netback crash at guest disconnect, reported to the Xen security team on 17 Dec" WITH "all on 17 Dec: the SeaBIOS report and igb RFC series by mail, three reports mailed to the Xen security team and a xen-netback crash at guest disconnect reported to that team"
- REPLACE "We sent these reports on 10 to 12 Dec and on 16 Dec before assigning priorities." WITH "We sent these reports on 10–12 and 16 Dec before assigning priorities."
- REPLACE "The Xen security team privately acknowledged the four Xen reports of 16 Dec" WITH "The Xen security team privately acknowledged all four 16 Dec reports"

### Reader

1. This is a status update on 100 confirmed security findings from the Qubes OS audit. It groups unresolved findings by severity and tracks whether maintainers have responded, reviewed a fix, merged it or released it.

2. The tables describe individual security problems affecting Qubes users and users of related projects. The opening doesn't explain which problems still affect users running the latest stable release.

3. It updates the public tracker with the status of each finding as of 17 December, 20:43 UTC. It doesn't propose a code change.

4. Not stated. Grouping findings by severity makes it easier to see which unresolved problems need attention first.

5. I'd check that the four merged fixes awaiting stable release are distinct from the 11 counted as fixed upstream. I'd also ask which gui-daemon issue 4.3.20 fixed, since the high-severity entry says 4.3.21 is still in testing. Are the private acknowledgements cleared for public mention?

6. I skimmed these sentences:

   > We rechecked all items on GitHub, in the public list archives and in our mail.

   > On 17 Dec we sent ben-grande his requested regression tests, asked what a Windows test should expect and opened his requested draft QubesOS/qubes-core-admin#1044

   > We sent these reports on 10–12 and 16 Dec before assigning priorities.

   I also skimmed the long list of 29 low-severity findings without a response.

7. No. There's no “Testing and verification” section. For a status update, I'd open the linked tracker to check the counts and evidence for individual findings.
