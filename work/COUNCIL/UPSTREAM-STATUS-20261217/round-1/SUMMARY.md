# Council UPSTREAM-STATUS-20261217, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut UPSTREAM-STATUS.md: openai/gpt-6.3-astra | 37 cuts applied, 0 not found | - | - | 60 s |
| reader UPSTREAM-STATUS.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 44 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## UPSTREAM-STATUS.md

Cut text: `/srv/lanes/council/UPSTREAM-STATUS-20261217/round-1/cut-UPSTREAM-STATUS.md` (37 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This page lists the confirmed security findings of this audit that are not fixed upstream yet, highest priority first, with what each project has done about them." WITH "Unfixed findings from this audit appear first, by priority, with each project's response."
- REPLACE "It was checked on 17 December 2026 around 02:36 UTC against GitHub, the mailing lists and their archives, the mail of this audit and the code of the projects." WITH "Checked on 17 December 2026 around 02:36 UTC."
- REPLACE "The fixed findings follow at the end." WITH "Fixed findings come last."
- REPLACE "The fix is in something users can install: a tagged release, a stable package, or a testing repository named by a Qubes security bulletin." WITH "Users can install the fix from a tagged release, a stable package or a testing repository named by a Qubes security bulletin."
- REPLACE "The fix is merged but no release has it yet." WITH "No release includes the merged fix yet."
- REPLACE "A maintainer answered, but no fix is in progress: they declined, asked for something else first, or acknowledged a private report." WITH "A maintainer declined, asked for something else first or acknowledged a private report. No fix is in progress."
- REPLACE "Reported, and no maintainer has reacted yet." WITH "Reported, but no maintainer response yet."
- REPLACE "Written up here but not sent to the project; the row says why." WITH "Documented here but not sent upstream; each entry says why."
- REPLACE "Priority is the `[kind:priority]` tag of the report." WITH "Priority follows the report's `[kind:priority]` tag."
- REPLACE "The revision he asked for and our answer went out on 16 December." WITH "We sent the requested revision and our answer on 16 December."
- REPLACE "Thierry Laurion, the Heads maintainer, opened his own fix series as a draft pull request on 15 December, set to close our issue. It has no review yet and is not merged." WITH "Heads maintainer Thierry Laurion opened a draft fix series on 15 December to close our issue. It remains unreviewed and unmerged."
- REPLACE "The package is in the R4.4 development testing repository. There is no R4.3 package yet." WITH "The package is in R4.4 development testing. No R4.3 package yet."
- REPLACE "The revision he asked for and our answers went out the same evening." WITH "We sent the requested revision and our answers that evening."
- REPLACE "Our revision of 15 December waits for his next look." WITH "Our 15 December revision awaits his review."
- REPLACE "It is not merged yet." WITH "Not merged yet."
- REPLACE "We answered on 16 December with test results for two ways to store it. His choice is pending." WITH "We sent test results for two storage options on 16 December. He hasn't chosen yet."
- REPLACE "Our revision of 15 December adds that mode and asks him one question. No answer yet." WITH "Our 15 December revision adds that mode. One question remains unanswered."
- REPLACE "Our revision and answer went out on 16 December." WITH "We sent our revision and answer on 16 December."
- REPLACE "No reply to the RFC patch mailed on 16 December, and no related virglrenderer commit or merge request since. RFC patch mailed to the amdgpu native-context authors, Cc virglrenderer-devel, 16 December" WITH "We mailed the RFC patch to the amdgpu native-context authors on 16 December, Cc virglrenderer-devel. No reply or related virglrenderer commit or merge request since."
- REPLACE "The issue and the qubes-zfs fix are written, but their texts still have open review points." WITH "The issue and qubes-zfs fix are drafted. Both texts have unresolved review comments."
- REPLACE "The comment for the open feature request is written and needs one more review round." WITH "The draft comment on the open feature request needs one more review."
- REPLACE "The report is written and reviewed, and waits for the 15 December pause on new reports to be lifted for it." WITH "The reviewed report awaits clearance under the 15 December pause on new reports."
- REPLACE "The issue text is ready and waits for its final check before posting." WITH "The draft issue awaits its final check before posting."
- REPLACE "The model that writes our reports declined to write this one, so it waits for the user's decision." WITH "Our writing model declined this report. The user's decision is pending."
- DELETE " No fix yet."
- DELETE "No maintainer reaction yet. "
- REPLACE "The bug report for the Xen security team is written. Its review is not finished." WITH "The draft report for the Xen security team is still under review."
- DELETE " No release carries it yet."
- REPLACE "The Xen security team answered privately on 16 December and acknowledged the new reports. No advisory or fix is public yet. Private report to the Xen security team, 16 December" WITH "The Xen security team privately acknowledged our private report on 16 December, the day we sent it. No advisory or fix is public yet."
- DELETE " No fix."
- REPLACE "No reply to the private report of 10 December, and no xen-usb commit in QEMU since. Private report to the Xen security team, 10 December," WITH "No reply to our private report to the Xen security team on 10 December and no xen-usb commit in QEMU since."
- REPLACE "Merged on 12 December and released the same day in v0.5.2." WITH "Merged and released in v0.5.2 on 12 December."
- REPLACE "XSA-534 and XSA-540 affect non-default setups.<br>Xen published both fixes on 15 December. Default Qubes OS setups are not affected." WITH "XSA-534 and XSA-540 affect only non-default Qubes OS setups.<br>Xen published both fixes on 15 December."
- REPLACE "Every issue and pull request linked above was read through the GitHub API: its state, labels, comments, reviews and timeline, including commits that reference it." WITH "We checked every linked issue and pull request through the GitHub API for state, labels, comments, reviews and timeline, including referencing commits."
- REPLACE "The default branches of the affected projects were checked for maintainer commits since 4 December, and the Qubes `updates-status` repository for whether a package is in a testing or a stable repository." WITH "We checked affected projects' default branches for maintainer commits since 4 December and Qubes `updates-status` for packages in testing or stable."
- REPLACE "Mailed reports were checked in the list archives (lore.kernel.org, lists.xenproject.org, lists.freedesktop.org) and in the audit's inbox." WITH "We checked mailed reports in the audit inbox and list archives (lore.kernel.org, lists.xenproject.org, lists.freedesktop.org)."
- REPLACE "Xen staging, Linux mainline and QEMU were searched for commits that touch the reported code, and the Xen advisory list for new advisories." WITH "We searched Xen staging, Linux mainline and QEMU for commits touching the reported code and checked for new Xen advisories."

### Reader

1. **What is this about?**  
   This is a snapshot of where 98 security findings from the audit stand upstream as of 17 December 2026. It lists unresolved findings by priority, describes how maintainers responded, and identifies which fixes users can already install.

2. **What goes wrong today, and for whom?**  
   Users of Qubes OS and related projects still face unresolved security problems. Of the 98 findings, 36 have received no maintainer response and 16 haven't been reported upstream. The page describes the affected users or configurations for most individual findings. What was wrong with the previous tracking method is not stated.

3. **What does the change do?**  
   It puts the findings into six status categories, gives counts for each, and links individual entries to reports, proposed fixes, advisories and releases. It distinguishes merged fixes from fixes users can install.

4. **Why this approach?**  
   Putting unresolved findings first makes it easy to see which problems still need attention. Separating merged and released fixes helps readers determine whether they can install a fix. The reason for the particular six categories is not stated.

5. **What would you check or ask before merging?**  
   - Why does “No reaction yet” include issues a maintainer reprioritized or reopened? Does only a substantive technical response count?
   - Why does “Fixed upstream” include builder fixes available only from Git, when its definition requires a tagged release or package?
   - Does “No fix is in progress” mean no *publicly known* fix? A private acknowledgement doesn't establish that nobody is working on one.
   - Can readers distinguish fixes available in stable releases from those available only in testing without reading every entry?
   - Are the counts consistent with the individual entries, and do the linked sources support each status at the stated cutoff?

6. **Which sentences did you skim or would you have skipped?**  
   I would have skimmed these, particularly where they repeat information already conveyed by the heading or neighboring entries:

   - “Fixed findings come last.”
   - “It remains unreviewed and unmerged.”
   - “No review comments yet.”
   - “Not merged yet.”
   - “It is not merged yet.”
   - “No answer yet.”
   - “Our writing model declined this report.”
   - “The user's decision is pending.”
   - “The report is written and reviewed, and waits for the 15 December pause on new reports to be lifted for it.”
   - “On 17 December the user decided that the agents send this RFC patch.”
   - “It waits for its final mail check.”
   - “The issue text is ready and waits for its final check before posting.”
   - “The model that writes our reports declined to write this one, so it waits for the user's decision.”
   - “The Xen security team answered privately on 16 December and acknowledged the new reports.”
   - “No advisory or fix is public yet.”
   - “A series already on the list isn't sent again.”
   - “Our pull request was closed in its favour.”

7. **Would you open "Testing and verification"? Why or why not?**  
   Yes, but the rendered page has no section with that name. I would read “How this was checked” because the distinction between no response, no known fix and an available fix depends on which sources were checked. I would also want to know how the status classifications were verified, particularly since the disclosure says nobody checked the page by hand.
