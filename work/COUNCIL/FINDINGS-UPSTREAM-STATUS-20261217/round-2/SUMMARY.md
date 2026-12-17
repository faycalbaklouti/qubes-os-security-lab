# Council FINDINGS-UPSTREAM-STATUS-20261217, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 16 cuts applied, 0 not found | - | - | 52 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 50 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-UPSTREAM-STATUS-20261217/round-2/cut-docs.patch` (16 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised qube can make one of its own windows cover the `[qube-name]` text of its title bar and the colored frame on its left, right and bottom sides." WITH "A compromised qube can cover its own `[qube-name]` title bar text and the left, right and bottom edges of its colored frame."
- REPLACE "It was lab-assisted: a test program replaced the qube's GUI agent, and `qubes-guid` was started by hand." WITH "Lab-assisted: a test program replaced the qube's GUI agent, and `qubes-guid` was started by hand."
- REPLACE "Reported upstream on 16 December 2026, on win-pv-devel and in [#11420][i11420]." WITH "Reported on win-pv-devel and in [#11420][i11420] on 16 December 2026."
- REPLACE "This page lists the confirmed security findings of this audit that are not fixed upstream yet, highest priority first, with what each project has done about them." WITH "The audit's confirmed security findings still awaiting upstream fixes appear first, by descending priority, with each project's response."
- REPLACE "It was last checked on 17 December 2026 at 21:48 UTC against GitHub, the mailing lists and their archives, the mail of this audit and the code of the projects." WITH "Last checked on 17 December 2026 at 21:48 UTC against GitHub, mailing lists and archives, the audit's inbox and project code."
- REPLACE "The fixed findings follow at the end." WITH "Fixed findings come last."
- REPLACE "We sent two pull requests that night. Neither has been reviewed yet." WITH "Both pull requests we sent that night await review."
- REPLACE "The handler change is in the draft [QubesOS/qubes-core-admin#1044]." WITH "Draft [QubesOS/qubes-core-admin#1044] changes the handler."
- REPLACE "That evening ben-grande said the draft still misses his original concern: a failed detach can also break the loop." WITH "That evening ben-grande said the draft still misses a case: a failed detach can also break the loop."
- REPLACE "We described it on the open feature request on 17 December. That day marmarek said it would probably be better to restart the prompt's one-second wait whenever a qube window covers the prompt." WITH "On 17 December we described it on the open feature request. marmarek replied that restarting the prompt's one-second wait whenever a qube window covers it would probably be better."
- REPLACE "The issue and the qubes-zfs fix are written and wait for their final check before posting." WITH "The written issue and qubes-zfs fix await a final check before posting."
- REPLACE "No reply on the SeaBIOS list to the report of 17 December." WITH "No reply to the 17 December report on the SeaBIOS list."
- REPLACE "The fwupd pull request is written and waits for its final check before posting." WITH "The written fwupd pull request awaits a final check before posting."
- REPLACE "Fixed by QSB-132 (17 December) in qubes-gui-daemon 4.3.21, which is in the R4.3 testing repositories, not yet in stable." WITH "QSB-132 (17 December) fixes it in qubes-gui-daemon 4.3.21, in R4.3 testing repositories but not yet stable."
- REPLACE "The Xen security team answered on 17 December 2026 that one more report describes intended behavior of the FRED work and is not a security issue: with FRED, `spec-ctrl=ibpb-entry` leaves PV guests without any IBPB." WITH "On 17 December 2026 the Xen security team confirmed that `spec-ctrl=ibpb-entry` leaving PV guests without any IBPB under FRED is intended behavior, not a security issue."
- REPLACE "The original description and runs below remain unchanged as the record of the report." WITH "The original report and runs are preserved below."

### Reader

1. This updates the audit's record of what upstream projects have done about 100 security findings as of 17 December 2026. It also records the QSB-132 fix and retracts a Xen report that the security team confirmed was intended behavior.

2. Readers of the audit see outdated information about which findings have been reported, which fixes are available and which still need attention. In particular, the README still describes the window-frame fix as unmerged even though Qubes has published a bulletin and a testing package.

3. It updates the counts, moves findings between status groups, links new reports and records maintainer responses. It also corrects the README and advisory index, marks the Xen retraction on the original proof page and repairs a broken row in the proof index.

4. Grouping unresolved findings by priority lets readers see what still needs attention first. Distinguishing merged fixes from installable fixes tells users whether they can update yet. Keeping the retracted report and its original evidence makes the correction easy to check.

5. I'd check that the individual entries match the totals, which add up to 100, and that the two new findings account for the increase from 98. I'd also check the QSB-132 package status, the change in priority for qubes-salt-config, and whether the Windows PV entries make clear what couldn't be checked directly.

6. I skimmed these sentences:

   - “Findings mailed as security reports on 10 to 12 December, before the tags existed, and the reports of 16 December that the Xen security team classifies itself are listed as not rated.”
   - “Both pull requests we sent that night await review.”
   - “We turned [QubesOS/qubes-core-admin#1029] into those tests that day and asked him what a Windows test should expect.”
   - “Every issue and pull request linked above was read through the GitHub API: its state, labels, comments, reviews and timeline, including commits that reference it.”
   - “Xen staging, Linux mainline and QEMU were searched for commits that touch the reported code, and the Xen advisory list for new advisories.”
   - “Claude Opus 5.5 wrote the note on the Xen security team's answer, and GPT 6.3 Astra reviewed it.”

7. There is no collapsed “Testing and verification” section. I would read “How this was checked” because the reliability of the status counts depends on which sources were checked and which were unavailable.
