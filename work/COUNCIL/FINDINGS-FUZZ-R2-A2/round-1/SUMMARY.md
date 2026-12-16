# Council FINDINGS-FUZZ-R2-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-pages.patch: openai/gpt-6.3-astra | 56 cuts applied, 0 not found | - | - | 74 s |
| reader docs-pages.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 56 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-pages.patch

Cut text: `/srv/lanes/council/FINDINGS-FUZZ-R2-A2/round-1/cut-docs-pages.patch` (56 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "They found no security issue. They found seven bugs without security impact, each reproduced by its own campaign with a tested fix, and no sanitizer report in anything else they reached." WITH "They found seven bugs, none with security impact. Each campaign reproduced its findings and tested the fixes. Nothing else they reached triggered a sanitizer report."
- REPLACE "No second pass re-ran these seven." WITH "Nobody independently reproduced the seven findings."
- REPLACE "This page was written from the raw logs and checks every number against them; where a campaign's own report said more than its logs show, the correction is listed under [Claims that didn't hold up](#claims-that-didnt-hold-up)." WITH "Every number was checked against the raw logs. [Claims that didn't hold up](#claims-that-didnt-hold-up) lists corrections to the campaign reports."
- REPLACE "Whether KSM was on at the build hosts wasn't recorded." WITH "The build hosts' KSM status wasn't recorded."
- REPLACE "Two patches fix them, each its own half, with QEMU's `ide-test` unchanged on every build." WITH "Each patch fixes one bug. QEMU's `ide-test` results were unchanged on every build."
- REPLACE "The fix drops the buffer when the local output is closed, because nothing can deliver it any more." WITH "The fix discards undeliverable data when the local output closes."
- DELETE "These came from the campaigns' own summaries and were corrected against the logs while writing this page."
- REPLACE "Source review by the campaign pass, of code the fuzzer can't run:" WITH "The campaign reviewed code the fuzzer can't run:"
- REPLACE "The campaign pass also listed the upstream QEMU fixes" WITH "The campaign also listed the upstream QEMU fixes"
- DELETE "No finding ran inside a live HVM or on a live dom0 display."
- REPLACE "A qrexec client keeps running forever when two things happen in this order during a call:" WITH "A qrexec client hangs when these events happen in order:"
- REPLACE "Instead of exiting, the client wakes up every 10 seconds and goes back to sleep until someone kills it." WITH "The client wakes every 10 seconds until someone kills it."
- REPLACE "Two exit conditions of the loop can then never become true:" WITH "Two conditions then prevent exit:"
- DELETE "`close_stdin()` runs only when the data can no longer reach the local side."
- DELETE "The decisive lines:"
- REPLACE "All five give the same result on stock and patched." WITH "All five results matched."
- DELETE "The qube-side logs are transcriptions."
- REPLACE "The fix was written and tested by the audit alone; no second party has reviewed it." WITH "Only the audit team wrote and tested the fix. Nobody independently reviewed it."
- DELETE ": what ran and what it found"
- REPLACE "A limited campaign that finds nothing is negative evidence, not proof." WITH "A clean run doesn't prove safety."
- DELETE "In short: "
- REPLACE "Two observations that aren't findings." WITH "Two other observations:"
- REPLACE "The header line of each log tried to print the tree's commit with git after the tree was chown'ed to the test user, so git printed" WITH "After ownership passed to the test user, git printed this instead of the commit in each log header:"
- REPLACE "It matters because that parser is reachable from every qube and the project relies on this harness for continuous fuzzing." WITH "Every qube can reach that parser, and the project relies on this harness for continuous fuzzing."
- REPLACE "Fixing only that exposes two more problems." WITH "That fix alone exposes two more problems."
- REPLACE "The decisive lines, stock then fixed:" WITH "Stock, then fixed:"
- REPLACE "The OSS-Fuzz build itself wasn't run; the harness was built and run by hand with the same sources." WITH "The harness ran manually from the same sources, outside OSS-Fuzz."
- REPLACE "It then sends the 4 bytes that happened to be on its stack as the `override_redirect` field of the `MSG_MAP` message to the GUI daemon, and takes a branch on them." WITH "It sends 4 stack bytes to the GUI daemon as `MSG_MAP`'s `override_redirect` field and branches on them."
- REPLACE "The patch files carry a `Co-authored-by` trailer that the tool which exported them added; it should be dropped by anyone who picks them up." WITH "The export tool added a `Co-authored-by` trailer. Remove it before using the patches."
- REPLACE "The decisive lines of the stock `main` run:" WITH "Stock `main`:"
- REPLACE "And of the stock 4.3.21 configure case:" WITH "Stock 4.3.21, configure case:"
- REPLACE "Three bugs without security impact came out of it:" WITH "Three bugs had no security impact:"
- REPLACE "The worker logs themselves weren't kept in the lane directory; the statistics file and the campaign log are what remains of them." WITH "Only the statistics file and campaign log remain; the worker logs weren't kept."
- REPLACE "The window-manager model stands in for a real window manager during fuzzing; the stale-frame-extents finding was then confirmed against the real `xfwm4` 4.18.0-4.fc41." WITH "Fuzzing used a window-manager model. The stale-frame-extents finding also reproduced on `xfwm4` 4.18.0-4.fc41."
- DELETE "A window-creation message that the GUI daemon rejects leaks the 88-byte record of that window."
- REPLACE "The handler, `handle_create()`, allocates the record before it reads the message and checks the width and height." WITH "`handle_create()` allocates the window record before reading the message and checking its dimensions."
- REPLACE "The decisive lines of the `main` run:" WITH "`main`:"
- REPLACE "No tracker advisory, the tracker's `qubes-gui-daemon` patch and none of the open PRs #190 to #201 of that repository touch this allocation." WITH "No tracker advisory, tracker `qubes-gui-daemon` patch or open PR #190 to #201 touches this allocation."
- REPLACE "The abort and the loop are two more effects of it, and the advisory's patch fixes them too." WITH "The advisory's patch also fixes the abort and the loop."
- REPLACE "The patch of advisory 23 guards the subtraction: `_NET_FRAME_EXTENTS` is read only for a non-popup window that is currently inside a window-manager frame." WITH "Advisory 23's patch reads `_NET_FRAME_EXTENTS` only for framed, non-popup windows."
- REPLACE "According to the lane's reading of the source, a window withdrawn by that PR still keeps `_NET_FRAME_EXTENTS`, so the abort and the bounded loop would remain; this wasn't run against a build with the PR." WITH "Source review suggests a withdrawn window would keep `_NET_FRAME_EXTENTS`, leaving the abort and bounded loop. No build with that PR was tested."
- REPLACE "Every HVM qube gets its emulated hardware from a QEMU that runs in the qube's own Linux stubdomain." WITH "Each HVM's QEMU runs in its own Linux stubdomain."
- REPLACE "A later pass on the same host re-checked the campaign instead of trusting it." WITH "A later pass on the same host rechecked the campaign."
- DELETE "Two caveats."
- DELETE "- The IDE jobs ran only minutes before the hang stopped them."
- DELETE "- The `cov` numbers of seeded jobs aren't comparable with unseeded ones."
- DELETE "Bug 2 doesn't need bug 1: when another request legitimately holds the bounce buffer, a reset hangs just the same."
- REPLACE "Nobody attached gdb to the wave 1 and wave 2 jobs, so for those two the same cause is likely but not shown." WITH "Waves 1 and 2 lacked gdb traces, so the same cause is likely but unproven."
- REPLACE "Stock master, the reset case, as the replay tool printed it:" WITH "Stock master, reset case:"
- REPLACE "The single-patch columns above show that each patch fixes its own half and that both are needed." WITH "The single-patch results show both fixes are needed."
- REPLACE "That is a design decision for the IDE maintainers, so no patch is proposed." WITH "The IDE maintainers must choose, so no patch is proposed."
- DELETE "The fix and the reproducers are here for anyone who wants to take them over."
- REPLACE "The reproducers below were cut down from that trace by hand to 23 commands." WITH "The trace was reduced by hand to 23 commands."
- REPLACE "which is QEMU's existing reaction to a guest bug in this function." WITH "as for other guest errors."
- DELETE "the OHCI and UHCI fixes above exist, "
- REPLACE "The patch file carries a `Co-authored-by` trailer that the tool which exported it added; it should be dropped by anyone who picks the patch up." WITH "The export tool added a `Co-authored-by` trailer. Remove it before using the patch."

### Reader

1. This documents three fuzzing campaigns that tested how Qubes OS components handle data from other qubes. They found seven low-priority bugs, with no demonstrated security impact. The report links each finding to its reproducer, proposed fix and test results.

2. HVMs can crash or hang their own QEMU process. A qrexec caller can hang after its output reader and the remote qube disappear. The upstream qubesdb fuzzer misses the parser entirely. GUI bugs can make a qube’s windows disappear or move repeatedly, send uninitialized data to the GUI daemon, or leak a small allocation when the user ignores a warning.

3. The change adds an audit overview and supporting proof pages. It documents the proposed fixes, compares stock and patched builds, corrects earlier claims and identifies an IDE abort that remains unfixed. It doesn't change the installed software.

4. The authors keep the findings in the tracker because they found no demonstrated security impact or existing user reports. Separate proof pages let readers inspect individual findings without working through all three campaigns.

5. Before merging, I'd ask:

   - Why does the overview say nothing ran over a real vchan when the qrexec proof describes live calls between qubes?
   - Why does the overview say both GUI patches pass the same cases when its corrections table says only the advisory 23 patch ran against all 22 artifacts?
   - Why does the QEMU campaign page still report five default-device assertions when the overview corrects that to four reports and five saved inputs?
   - Does “seven bugs” mean seven findings? The DMA proof describes two separate bugs, and the popup finding describes additional effects of an existing bug.
   - Can a reader reproduce the reported results from the published files, given the missing corpora, discarded worker logs and transcribed qube-side logs?

6. I would have skipped these sentences, including their repeated occurrences:

   - “The [audit notes] give the context.”
   - “The [audit notes] list the results of the whole round.”
   - “A limited campaign that finds nothing is negative evidence, not proof.”
   - “One 20-second H3 smoke run used core 7.”
   - “And a replay run with a wrong script path left 12 idle QEMU processes, which were killed; the replay tool now reads the script before starting QEMU.”
   - “The export tool added a `Co-authored-by` trailer.”
   - “Remove it before using the patches.”
   - “Remove it before using the patch.”
   - “The patch files carry a `Co-authored-by` trailer that the tool which exported them added; it should be dropped by anyone who picks them up.”
   - “Nothing else was changed.”

7. There is no “Testing and verification” fold in the supplied text. I would open one if it distinguished the live tests from the harness runs and identified which patch produced each result. Those are the two things I most need to resolve before merging.
