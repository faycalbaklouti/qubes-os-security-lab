# Council FINDINGS-HW-AMD1BM-20261217, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 18 cuts applied, 0 not found | - | - | 70 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 66 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-HW-AMD1BM-20261217/round-2/cut-docs-prose.patch` (18 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The checks used the eleven boots below. Every change to the host is in [host-changes.txt][hc]." WITH "The checks spanned eleven boots. [host-changes.txt][hc] lists every host change."
- REPLACE "With three stock and two eager boots these intervals are wide. They still allow" WITH "With three stock and two eager boots, these intervals still allow"
- REPLACE "Both times dom0's own USB driver had driven that controller earlier in the boot." WITH "Both times dom0's USB driver had used the controller earlier that boot."
- REPLACE "A host reset is a denial of service, which Qubes OS doesn't treat as a security issue, so this is a reliability bug." WITH "A host reset is a denial of service, which Qubes OS excludes from security issues."
- REPLACE "The [cost record][cost] notes two caveats. Its script approximates the t quantile, but exact quantiles give the same conclusions." WITH "The [cost record][cost] uses an approximate t quantile. Exact quantiles give the same conclusions."
- REPLACE "Eager switching is the option that removes the" WITH "Eager switching removes the"
- REPLACE "The runs compare boots of the same Qubes OS 4.3.2 host with Xen 4.19.6-9, with and without the option." WITH "The same Qubes OS 4.3.2 host ran Xen 4.19.6-9 with and without the option."
- REPLACE "The independent check on 18 December 2026 found two caveats. The statistics script takes the t quantile from a series approximation, not from the exact Student t distribution." WITH "The check on 18 December 2026 found that the script uses a series to approximate the Student t quantile."
- REPLACE "The seven PVH runs of `xin_set.sh` ran again on two more boots with the default and on a second boot with the option:" WITH "The seven PVH runs of `xin_set.sh` were repeated on two more default boots and a second eager boot:"
- REPLACE "Register contents. The probes read only whether AVX state is in use." WITH "Register contents."
- REPLACE "Both times dom0's own USB driver had been using that controller earlier in the same boot." WITH "Both times dom0's USB driver had used that controller earlier that boot."
- REPLACE "The last logs saved before the second reset end with pciback assigning the controller to the new domain and dom0 registering its interrupt line:" WITH "The last logs before the second reset show pciback assigning the controller to the new domain and dom0 registering its interrupt line:"
- REPLACE "The independent check on 18 December 2026 confirmed the reliability classification and corrected two points." WITH "The check on 18 December 2026 confirmed the reliability verdict and corrected two points."
- REPLACE "The hypervisor of the earlier package 4.19.6-7, booted once on the same host," WITH "The 4.19.6-7 hypervisor, booted once on the same host,"
- REPLACE "The three `xsa-472` tests need Viridian, which only HVM guests have." WITH "Only HVM guests have Viridian."
- REPLACE "The BMC event log has only its clock-sync entries at each power-on self-test." WITH "The BMC logged only clock syncs at each power-on self-test."
- DELETE "Here it was dom0."
- REPLACE "every change made to the host for this work, with the boot_id of each boot." WITH "every host change for these tests and the boot_id of each boot."

### Reader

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
