1. **What is this about?**

   The audit checks earlier Xen findings on a physical AMD Ryzen 7 9700X running Qubes OS 4.3.2. It confirms that eager FPU switching removes a signal between qubes without a measurable slowdown beyond normal boot variation, reproduces two known MSI-X bugs and documents a USB controller reset problem.

2. **What goes wrong today, and for whom?**

   - On the tested AMD system, an unprivileged process can tell whether the previous qube on its core used AVX. It cannot read register contents.
   - Starting a USB qube reset the whole machine twice when dom0 had previously driven the controller. Users with the USB keyboard option may encounter this configuration.
   - The two known MSI-X bugs can interrupt a device's operation after a forced detach or crash the host. Qubes OS tools don't perform the forced detach.
   - The tested R4.4 development build still lacked the XSA-538 bounds fix. The shipped R4.3 build passed that check.

3. **What does the change do?**

   It updates advisory 77 and adds an audit overview and six proof records covering the FPU signal, performance, USB resets, Xen test suite, XSA-538 and MSI-X results. It changes no software or defaults.

4. **Why this approach?**

   Earlier tests used Intel hardware, emulation or nested virtualization. Testing on physical AMD hardware establishes which observations carry over and measures the cost of eager switching where it would change the default. Comparing separate boots accounts for variation that repeated runs within one boot would miss.

5. **What would you check or ask before merging?**

   - Remove or qualify “Nothing was measured on AMD hardware.” The new paragraph immediately contradicts it.
   - Keep the performance conclusion specific to this processor and these workloads. Five boots still leave room for a 2.7% slowdown on one workload.
   - Explain the XTF result in the overview. “No failure in 132 runs” is technically consistent with the table, but only 76 passed, 27 skipped, one errored and 28 couldn't run.
   - Distinguish the observed MSI-X host restarts from the fault captured only in the nested tests. The overview table makes that distinction better than the opening paragraph.
   - Clarify the emulator record's statement that the runs used signed RPMs alongside the later disclosure that the R4.4 signature wasn't checked.
   - Check the proof links, raw totals and log redactions before publication.

6. **Which sentences did you skim or would you have skipped?**

   - “A model from another family confirmed every result against the logs and Xen source and repeated some tests on the same host.”
   - “The lazy FPU results table now marks the previously unlabelled HVM run as excluded, and its decoding command omits the `.meta` suffix that the script adds.”
   - “Two logs of the USB qube record keep the audit records of the lab's SSH sessions, with addresses and key fingerprints replaced.”
   - “The record had said they were removed.”
   - “It also found two errors, both fixed.”
   - “The first write-up said they were removed.”
   - “The test qubes and lab paths had other names on the host.”
   - “The test domains and lab paths had other names on the host.”
   - “The test qube and lab paths had other names on the host.”

   I also skimmed the repeated setup and boot tables, the unrelated hardware wishlist and the model credits after the first disclosure.

7. **Would you open “Testing and verification”? Why or why not?**

   There is no section with that title in the supplied text. I would open the folded XSA-538 results, the MSI-X decisive lines and the successful USB control run. Those are the comparisons I would want to verify before accepting the overview's conclusions.
