1. This documents a Qubes OS 4.3.2 audit on a physical AMD Zen 5 machine. It confirms several previously reported Xen problems, measures the cost of eager FPU switching, and records a USB controller handover that reset the host. It reports no new security issue.

2. With Xen's default settings on the tested AMD CPU, a qube can detect AVX activity in another qube that previously ran on the same core, but cannot read its register contents. Users assigning a USB controller previously used by dom0 to a USB qube may see their entire machine restart. The audit also reproduced two known MSI-X problems and confirmed that the shipped Xen package fixes the tested part of XSA-538.

3. It updates advisory 77 with AMD hardware results and adds an audit overview and six supporting records. It documents the results, limitations and evidence without changing Xen or Qubes OS defaults.

4. Earlier tests relied on emulation, nested virtualization or Intel hardware with different defaults. Testing on physical AMD hardware answers whether those results hold there and whether eager FPU switching carries a measurable performance cost.

5. Before merging, I'd check:

   - Why does the overview say Xen passed the XTF suite when 76 tests passed, 27 skipped, 28 couldn't run and one returned an error?
   - What scoring rule makes 17 or 20 correct bits out of 64 “near chance”? I'd expect 32 for independent random binary guesses.
   - Do the performance conclusions account for the small number of independent boots and the unusual fifth run? A confidence interval containing zero doesn't establish that there's no slowdown.
   - Does the MSI-X summary distinguish the observed bare-metal restarts from the specific crash diagnosed only in the earlier nested runs?
   - Do the linked records and logs support the numbers, and have the published logs been checked for identifying information?

6. I would have skimmed these sentences:

   - “A model from another family confirmed every result against the logs and Xen source and repeated some tests on the same host.”
   - “It also corrected four details of the first write-up and added two caveats to the cost record, all listed below.”
   - “The lazy FPU results table now marks the previously unlabelled HVM run as excluded.”
   - “The decoding command now omits the `.meta` suffix that the script adds.”
   - “The USB qube record said the audit records of the lab's SSH sessions were removed from its logs.”
   - “Two of its logs keep them, with addresses and key fingerprints replaced.”
   - “Each record lists what else it didn't cover on this host.”
   - “It also found two errors, now fixed.”
   - “The draft said they were removed.”
   - “The test qubes and lab paths had other names on the host.”
   - “The test domains and lab paths had other names on the host.”
   - “The test qube and lab paths had other names on the host.”

   I also skimmed the repeated model attribution and AI disclosure sentences after reading the first set.

7. There is no “Testing and verification” fold in the supplied text. I'd open the linked proof records and the existing decisive-line folds, particularly for the performance comparison and host resets. Those are the claims where the distinction between what was observed and what was inferred matters most.
