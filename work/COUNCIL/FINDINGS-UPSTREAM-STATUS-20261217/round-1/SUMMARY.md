# Council FINDINGS-UPSTREAM-STATUS-20261217, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 20 cuts applied, 0 not found | - | - | 58 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-UPSTREAM-STATUS-20261217/round-1/cut-docs.patch` (20 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This page lists the confirmed security findings of this audit that are not fixed upstream yet, highest priority first, with what each project has done about them." WITH "Unfixed findings from this audit come first, by priority, with each project's response."
- REPLACE "It was last checked on 17 December 2026 at 21:48 UTC against GitHub, the mailing lists and their archives, the mail of this audit and the code of the projects." WITH "Last checked on 17 December 2026 at 21:48 UTC against GitHub, mailing lists and archives, the audit inbox and project code."
- REPLACE "The fixed findings follow at the end." WITH "Fixed findings come last."
- REPLACE "Priority is the `[kind:priority]` tag of the report." WITH "Priority comes from the report's `[kind:priority]` tag."
- REPLACE "Findings mailed as security reports on 10 to 12 December, before the tags existed, and the reports of 16 December that the Xen security team classifies itself are listed as not rated." WITH "Two groups are unrated: security reports mailed on 10 to 12 December before tags existed, and 16 December reports the Xen security team classifies itself."
- REPLACE "marmarek queued the fix for an openQA test run on 16 December, and the results came on 17 December." WITH "marmarek queued the fix for openQA on 16 December. Results came on 17 December."
- REPLACE "We sent it that night as two pull requests, which nobody has reviewed yet." WITH "We sent two pull requests that night. Neither has been reviewed."
- REPLACE "On 17 December ben-grande asked for regression tests, and for the pre-set handler to stop detaching the old net qube." WITH "On 17 December ben-grande requested regression tests and asked that the pre-set handler stop detaching the old net qube."
- REPLACE "ben-grande answered that evening that the draft doesn't solve his original concern either, because a failed detach can also break the loop." WITH "That evening ben-grande said the draft still misses his original concern: a failed detach can also break the loop."
- REPLACE "marmarek answered the same day that the better approach is probably to restart the prompt's one-second wait whenever a qube window covers the prompt." WITH "That day marmarek said it would probably be better to restart the prompt's one-second wait whenever a qube window covers it."
- DELETE "No fix yet. "
- REPLACE "The issue and the qubes-zfs fix are written and wait for their final check before posting." WITH "The issue and qubes-zfs fix are written and await final checks before posting."
- REPLACE "marmarek queued the fix for an openQA test run on 17 December, and the results came the same day." WITH "marmarek queued the fix for openQA on 17 December. Results came the same day."
- REPLACE "No reply on the SeaBIOS list to the report of 17 December." WITH "No list reply to the 17 December report."
- REPLACE "The crash was reproduced only with a test delay that holds the race window open." WITH "Reproducing the crash required a test delay to hold the race window open."
- REPLACE "The fwupd pull request is written and waits for its final check before posting." WITH "The fwupd pull request is written and awaits its final check before posting."
- REPLACE "Fixed by QSB-132 (17 December) in qubes-gui-daemon 4.3.21, which is in the R4.3 testing repositories, not yet in stable." WITH "Fixed by QSB-132 (17 December) in qubes-gui-daemon 4.3.21, now in the R4.3 testing repositories, not yet in stable."
- REPLACE "During the last check, the Windows PV driver repositories on xenbits.xen.org showed a bot check, so their rows rest on the win-pv-devel archive." WITH "A bot check blocked the last check of the Windows PV driver repositories on xenbits.xen.org, so their rows rely on the win-pv-devel archive."
- REPLACE "That report never had an advisory page. So the answer is recorded at the top of its [proof page](../../proofs/xen__x86-fred-pv-ibpb-entry/README.md) instead." WITH "The report never had an advisory page, so the answer is at the top of its [proof page](../../proofs/xen__x86-fred-pv-ibpb-entry/README.md)."
- REPLACE "The description and runs below are unchanged since the report was sent. They stay as its record." WITH "The original description and runs below remain unchanged as the record of the report."

### Reader

1. This updates the audit's record of which security findings have been reported, reviewed or fixed upstream as of 17 December 2026. It also records QSB-132 and retracts a Xen FRED report that the Xen security team considers intended behaviour.

2. Readers of the audit see outdated information about available fixes and reports awaiting a response. In particular, the README still describes the window-frame fix as unmerged, and the Xen FRED proof page presents intended behaviour as a security concern.

3. It updates the status tables and links, bringing the total to 100 findings, 12 fixed upstream and three not yet reported. It records the release of `qubes-gui-daemon` 4.3.21 in testing, marks the FRED report as retracted while preserving its evidence, and repairs a broken row in the proof index.

4. Grouping unresolved findings by priority and upstream response makes it easier to see what still needs attention. Keeping the original FRED results alongside the retraction preserves the record of what was observed.

5. I would resolve three inconsistencies before merging:
   - The advisory index still says “no bulletin exists for `08`” immediately below the updated row citing QSB-132.
   - The root README says “Fixed by Qubes” without mentioning that 4.3.21 is only in testing. Readers on stable need that distinction.
   - The firewall report linked to #6733 remains under “No reaction yet” even though its entry says a maintainer reopened it. Does that category mean no response to the proposed fix or no response to the report?

   I would also check the counts against the individual entries and verify the new links. The two openQA updates say results arrived without saying whether the tests passed.

6. I would have skimmed these sentences:

   > We sent two pull requests that night.

   > Results came on 17 December.

   > Results came the same day.

   > Every issue and pull request linked above was read through the GitHub API: its state, labels, comments, reviews and timeline, including commits that reference it.

   > Claude Opus 5.5 wrote the note on the Xen security team's answer, and GPT 6.3 Astra reviewed it.

7. There is no “Testing and verification” section in the supplied text. I would read “How this was checked” because the reliability of the status table depends on which upstream sources were checked. The limitation on checking the Windows PV driver repositories is particularly useful.
