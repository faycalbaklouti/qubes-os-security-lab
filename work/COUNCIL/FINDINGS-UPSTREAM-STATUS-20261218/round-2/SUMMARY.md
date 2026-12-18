# Council FINDINGS-UPSTREAM-STATUS-20261218, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 47 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-UPSTREAM-STATUS-20261218/round-2/cut-docs.patch` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The Qubes Forum guides are not rated either, because they get courtesy notes instead of tagged reports." WITH "The Qubes Forum guides are not rated either: they get courtesy notes instead of tagged reports."
- REPLACE "We revised the draft that night, so an error on one qube no longer stops the loop." WITH "We revised the draft that night so one qube's error no longer stops the loop."
- REPLACE "Outside CI, the packages from that run install without errors" WITH "Outside CI, that run's packages install without errors"
- REPLACE "A courtesy note for each guide below is drafted. On 17 December the audit's owner decided to post them on the forum." WITH "Each guide below has a draft courtesy note. On 17 December the audit's owner decided to post the notes there."
- REPLACE "Every issue and pull request linked above was read through the GitHub API: its state, labels, comments, reviews and timeline, including commits that reference it. The Wyng issue is on Codeberg and was read through the Codeberg API." WITH "Every linked GitHub issue and pull request was read through the GitHub API: its state, labels, comments, reviews and timeline, including commits that reference it. The Wyng issue was read through Codeberg's API."

### Reader

1. This updates the audit's record of which security findings have been reported, which maintainers have responded, and which fixes are available. It adds three findings and brings the status of several existing reports up to 18 December 2026.

2. Readers of the previous page would miss a Xen crash affecting x86 PV guests and two cases where users following Qubes Forum networking guides can send DNS queries in cleartext. They would also miss recent work on the HVM networking and ZFS fixes.

3. The update raises the total from 101 to 104 findings, with four still unreported. It adds the Xen and forum findings, records the latest HVM and ZFS work, links the limited sys-gui advisory, corrects the Wyng issue link, and updates the description of how the reports were checked.

4. The page uses the priority assigned to each report so readers can find the most urgent outstanding findings first. Forum guides are unrated because their authors receive courtesy notes rather than tagged reports. Grouping those guides together also explains once why the notes haven't been posted.

5. I'd check that the 92 outstanding findings and 12 fixed findings account for all 104 entries. I'd also ask where the medium rating for the unsent Xen report comes from, since the page defines priority by the report's tag. For ZFS, I'd check that the linked proof distinguishes successful package installation from verification of the fix itself.

6. I would have skimmed these sentences:

   - “We sent two pull requests that night.”
   - “Neither has been reviewed yet.”
   - “We turned [QubesOS/qubes-core-admin#1029] into those tests that day and asked him what a Windows test should expect.”
   - “The guide is unchanged since September 2023.” (Appears twice.)
   - “The xenbits.xen.org web pages showed a bot check, so the Windows PV driver repositories were read over git.”

7. There's no “Testing and verification” fold in the supplied text. I'd read “How this was checked” and open the new proof links to check the evidence behind the added findings and the ZFS status.
