# Council DOCS-UPSTREAM-STATUS-20261217-1430, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 23 cuts applied, 0 not found | - | - | 61 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 54 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-UPSTREAM-STATUS-20261217-1430/round-2/cut-docs.patch` (23 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The fix for rank 9 was merged on 17 December and is in the R4.3 testing repositories." WITH "The rank 9 fix merged on 17 December and is in the R4.3 testing repositories."
- REPLACE "Reports went out for the 13 findings that were waiting." WITH "We reported the 13 pending findings."
- REPLACE "[Where the findings stand upstream][upstream-status] lists each one with its state." WITH "[Upstream status][upstream-status] lists all 13."
- REPLACE "The fix is in PR [qubes-linux-kernel#1438][pr-qubes-linux-kernel-1438], the [report][xen-devel-gnttab] went to xen-devel, and the [proof][proof-gnttab] has the runs." WITH "See the [fix PR][pr-qubes-linux-kernel-1438], [xen-devel report][xen-devel-gnttab] and [test runs][proof-gnttab]."
- REPLACE "The six findings of the [14 December audit notes][doc-exp-u36] on R4.4 development features were checked on bare-metal Qubes OS 4.3.2 ([live run][proof-exp-u36-live])." WITH "We checked the six [14 December findings][doc-exp-u36] on R4.4 development features on bare-metal Qubes OS 4.3.2 ([live run][proof-exp-u36-live])."
- REPLACE "The bug report went to the Xen security team on 17 December 2026, and there is no reply yet." WITH "We reported the bug to the Xen security team on 17 December 2026. No reply yet."
- REPLACE "A fix along those lines is being written." WITH "That fix is in progress."
- REPLACE "The file name keeps the earlier rating so that links to it keep working." WITH "The filename keeps the old rating to preserve links."
- REPLACE "So the public issue tracker is the place to report it. This audit reported it there on 17 December 2026 as" WITH "We reported it publicly on 17 December 2026 as"
- REPLACE "This page lists the confirmed security findings of this audit that are not fixed upstream yet, highest priority first, with what each project has done about them." WITH "Confirmed security findings still awaiting upstream fixes are listed by priority, highest first, with each project's response."
- REPLACE "At 14:50 UTC the same day it was brought up to date with the reports sent and the GitHub activity since then." WITH "The 14:50 UTC update covers reports sent and GitHub activity since that check."
- REPLACE "The fixed findings follow at the end." WITH "Fixed findings come last."
- REPLACE "Priority is the `[kind:priority]` tag of the report. A report without a tag takes the rating of its advisory." WITH "Priority comes from the report's `[kind:priority]` tag or, if absent, its advisory rating."
- REPLACE "Two groups are listed as not rated instead. One is the findings mailed as security reports on 10 to 12 December, before the tags existed. The other is the untagged reports of 16 and 17 December to the Xen and SecureDrop security teams, which rate them themselves." WITH "Two groups are unrated: security reports mailed on 10 to 12 December, before tags existed, and untagged reports sent on 16 and 17 December to the Xen and SecureDrop security teams, which assign their own ratings."
- REPLACE "A fix along those lines is being written, and none is posted yet." WITH "That fix is in progress. No fix is posted yet."
- REPLACE "Filed as `[sec:low]` after a priority review, which lowered the earlier medium rating because the setup is opt-in and rare." WITH "A priority review lowered the rating from medium to `[sec:low]` before filing because the setup is opt-in and rare."
- REPLACE "The update at 14:50 UTC started from a GitHub search for every issue and pull request involving the account of this audit that changed after 02:36 UTC." WITH "The 14:50 UTC update used a GitHub search for all issues and pull requests involving the audit account updated after 02:36 UTC."
- REPLACE "The mails sent that day were checked in the record of sent mail and in the list archives." WITH "We checked that day's outgoing mail against the sent-mail record and list archives."
- REPLACE "A fixed test plan for the six findings ran on bare-metal Qubes OS 4.3.2 on 17 December 2026, and a second model judged each one from the recorded output alone ([live run][p-live43])." WITH "A fixed test plan covered all six findings on bare metal. A second model judged each from the recorded output alone ([live run][p-live43])."
- REPLACE "After that failed start the recorded state showed the qube halted, with no domain left." WITH "The recorded state then showed the qube halted, with no domain left."
- REPLACE "The part of the plan for the 4.4 development build didn't run." WITH "The planned 4.4 development run didn't take place."
- REPLACE "The SeaBIOS issue has an [advisory][adv05]. It was reported to the [SeaBIOS list][sb-list] on 17 December 2026." WITH "We reported the [SeaBIOS issue][adv05] to the [SeaBIOS list][sb-list] on 17 December 2026."
- REPLACE "advisory; reported to the [SeaBIOS list][sb-list] on 17 December 2026" WITH "reported to the [SeaBIOS list][sb-list] on 17 December 2026"

### Reader

1. This updates the audit’s record of which security findings have been reported, which fixes maintainers have merged and which fixes users can install. The most significant change is that Qubes merged the window-frame fix and put it in testing on 17 December.

2. Readers checking whether they still need a workaround see outdated information. The README says the window-frame fix is still awaiting review, and the tracker lists 13 findings as unreported even though they’ve now gone upstream.

3. It updates the README, individual advisories and audit reports, and revises the status counts across 98 findings. It also records the results of checking six development findings on Qubes OS 4.3.2.

4. A merged fix doesn’t necessarily protect users running stable packages. Keeping those states separate tells readers whether they can install a fix yet. The links let them check what upstream actually did.

5. I’d check three things before merging:
   - The Gentoo entry says the builder change opened “that night” on 17 December, but the stated cutoff is 14:50 UTC that day. Which date or time is correct?
   - Does “No reaction yet” exclude maintainer labels? The entry for #11420 records a maintainer adding three labels.
   - Which `qubes-gui-daemon` package contains the merged fix? The issue labels establish the testing status, but a version would let users check their installation.

6. I would have skipped these sentences:
   - “On 15 December 2026 the qubes-mcp repository had no issue or pull request about this, and its `main` branch was still version 1.2.0.” (Repeated in three advisories.)
   - “No report had been sent from this tracker by then.”
   - “On 16 December 2026, no report of the USB finding had been sent from this tracker.”
   - “On 16 December 2026 neither had been reported to the project.”
   - “Dual review, round 3: 8/8 PASS.”

7. There’s no “Testing and verification” fold in the supplied text. I’d read “How this was checked” to see which sources support the status changes and how recently they were checked.
