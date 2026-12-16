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
