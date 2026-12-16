# Council FINDINGS-EXP-U60, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 48 cuts applied, 0 not found | - | - | 76 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U60/round-1/cut-docs-prose.patch` (48 cuts applied, 0 not found in the text).

### Cuts

- DELETE "This page records what the audit checked for R4.3 and R4.4."
- REPLACE "It is in folder `02` because the audit didn't demonstrate the impact itself, and folder `01` requires that." WITH "Folder `01` requires a demonstration of impact, which this audit didn't provide."
- REPLACE "The [proof record][proof] has the logs, the commands and the results for all eight advisories of that day. The [audit notes][notes] list every finding of the audit." WITH "The [proof record][proof] covers the commands, logs and results for all eight advisories. The [audit notes][notes] list all findings."
- REPLACE "When a qube moves pages in its memory map, Xen updates its own page tables and those of the IOMMU. Then it has to flush the translations that the IOMMU cached." WITH "When a qube moves pages, Xen must update both sets of page tables and flush the IOMMU's cached translations."
- REPLACE "On Qubes OS, only qubes with a PCI device can use this. Qubes OS gives PCI devices only to HVM qubes, and it refuses them for PVH qubes with" WITH "Only HVM qubes with a PCI device are exposed. Qubes OS refuses PCI devices for PVH qubes with"
- REPLACE "A qube to which you gave another PCI device counts too." WITH "Other HVM qubes with PCI devices count too."
- REPLACE "The `qvm-pci` command lists the PCI devices and the qubes that use them." WITH "`qvm-pci` lists PCI devices and the qubes using them."
- REPLACE "There is none. Xen lists no mitigation, and the default system qubes need their PCI devices." WITH "Xen lists no mitigation, and the default system qubes need their PCI devices."
- REPLACE "There is none: Xen lists no mitigation." WITH "Xen lists no mitigation."
- REPLACE "The [Qubes documentation on testing repositories][testing] explains that repository." WITH "See [Qubes documentation on testing repositories][testing]."
- REPLACE "These build IDs come from the [binary check][fixedlog] of the shipped packages:" WITH "Build IDs from the [binary check][fixedlog] of shipped packages:"
- REPLACE "No R4.4 system ran in this audit. Its source, package and binary were checked." WITH "Only the R4.4 source, package and binary were checked."
- REPLACE "On AMD and Hygon CPUs, Xen keeps each HVM and PVH qube's memory map in page tables that the CPU walks itself (nested paging)." WITH "On AMD and Hygon CPUs, Xen uses nested paging for HVM and PVH qubes."
- REPLACE "On Intel CPUs, Xen uses EPT, a different page-table format with its own code, so they aren't affected ([source][ept])." WITH "Intel CPUs are unaffected because Xen uses separate EPT code ([source][ept])."
- REPLACE "XSA-540: grant tables come in two versions, and only version 2 has status pages." WITH "XSA-540: only grant tables version 2 has status pages."
- REPLACE "When a qube switches from version 2 back to version 1, Xen frees those pages, while the qube can still reach them." WITH "When a qube switches back to version 1, Xen frees those pages but the qube retains access."
- REPLACE "Without the option, Qubes OS limits grant tables to version 1 again. This only breaks qubes that need version 2, and default qubes don't." WITH "Removing the option restores the version 1 limit. Only qubes that need version 2 break; default qubes don't."
- DELETE "Three related questions were checked too."
- REPLACE "Two of them, XSA-537 and XSA-538, affect default Qubes OS systems, and when this audit checked between 12:17 and 13:22 UTC that day, neither R4.3 nor the R4.4 development packages had their fixes." WITH "XSA-537 and XSA-538 affect default Qubes OS systems. Between 12:17 and 13:22 UTC that day, neither R4.3 nor the R4.4 development packages had the fixes."
- REPLACE "On 16 December, while these pages were written, the binary check ran on the fixed packages 4.19.6-8 and 4.19.6-9 and again on 4.19.6-7." WITH "On 16 December, the binary check covered the fixed packages 4.19.6-8 and 4.19.6-9 and repeated the check on 4.19.6-7."
- REPLACE "Nothing was exploited, nothing was fuzzed, and no qube was created or changed. The running systems were only read." WITH "The checks were read-only. Nothing was exploited or fuzzed, and no qube was created or changed."
- REPLACE "The re-check ran on a different AI model family from the first two parts of the first pass. But the last part of the first pass ran on the same model as the re-check, so for that part the re-check is not independent." WITH "The re-check used a different model family for the first two parts, but the same model for the last part, so that part wasn't independently verified."
- DELETE "The model line at the end names the models of each step."
- REPLACE "The fixed packages 4.19.6-8 and 4.19.6-9 have the new code, so the binary check tells fixed builds from the others." WITH "The binary check found the new code in 4.19.6-8 and 4.19.6-9."
- REPLACE "The advisory pages [80][adv537] and [81][adv538] have the checks for a system and the fix state." WITH "Advisories [80][adv537] and [81][adv538] give system checks and fix status."
- REPLACE "XSA-540 needs grant tables version 2, which Qubes patch 1015 turns off. The administrator would have to turn it on again with `gnttab=max-ver:2`." WITH "XSA-540 requires grant tables version 2, disabled by Qubes patch 1015 unless the administrator sets `gnttab=max-ver:2`."
- REPLACE "The XSA-524 failure is expected, and the XSA-525 one wasn't looked into." WITH "The XSA-524 failure was expected; the XSA-525 failure wasn't investigated."
- DELETE "- None of the eight advisories has a patch for Linux."
- DELETE "- The kernel patches that Qubes OS dropped are in the new upstream kernels (row 8)."
- DELETE "The check confirms it."
- DELETE "So the kernels built from them lose nothing."
- REPLACE "The XSA-544 patches that were removed came from our pull request [QubesOS/qubes-linux-kernel#1426][pr1426], which was merged on 10 December." WITH "The removed XSA-544 patches came from our pull request [QubesOS/qubes-linux-kernel#1426][pr1426], merged on 10 December."
- REPLACE "On each of the three tags, each of the five patch files of the four advisories applies in reverse and fails forward, so the tag already has the change. The commit of each fix is in the tag's history:" WITH "All five patches apply in reverse and fail forward on all three tags. Each tag's history contains every fix:"
- REPLACE "The first pass found this with `git apply --cached --check -R` on each tag ([log](logs/upstream-tags-check.txt))." WITH "The first pass ran `git apply --cached --check -R` on each tag ([log](logs/upstream-tags-check.txt))."
- REPLACE "Nothing was exercised: the check shows that the fixes are present, not that the bugs are gone at run time." WITH "The check verified the fixes' presence only. No runtime test ran."
- REPLACE "In checks between 12:17 and 13:22 UTC that day, neither the R4.3 packages nor the R4.4 development packages had their fixes, and the shipped hypervisor binaries showed the same." WITH "Between 12:17 and 13:22 UTC that day, the R4.3 and R4.4 development packages and their hypervisor binaries lacked both fixes."
- REPLACE "Each package came from the Qubes repository with the SHA-256 that the repository metadata lists ([log 07][l07])." WITH "Each package's SHA-256 matched the Qubes repository metadata ([log 07][l07])."
- REPLACE "KSM doesn't matter here, because no timing or memory figure is claimed." WITH "No timing or memory figure is claimed."
- REPLACE "The binary check of shipped packages: put the RPMs from the R4.3 security-testing repository in one directory and run [fixed-build-check.sh](logs/fix-state-2026-12-16/fixed-build-check.sh) there." WITH "To check the binaries, put the R4.3 security-testing RPMs in one directory and run [fixed-build-check.sh](logs/fix-state-2026-12-16/fixed-build-check.sh) there."
- REPLACE "The XSA-540 patch is the exception, because one of its hunks doesn't apply either way." WITH "One XSA-540 hunk is the exception: it applies neither way."
- DELETE "So the disassembly of each build shows whether a fix is in."
- REPLACE "The first pass marked its findings as reproduced. That word meant the missing fix only, since no advisory was exercised." WITH "The first pass marked the findings as reproduced, but only the missing fixes were verified. No advisory was exercised."
- DELETE "The tables above use the corrected scope."
- REPLACE "No advisory was exercised, and the audit has no proof of concept for any of them. The impact is the one the Xen advisories and QSB-130 describe." WITH "No advisory was exercised and no proof of concept was produced. Impact comes from the Xen advisories and QSB-130."
- REPLACE "The audit judged this a known finding seen again, rated `bug:low` as before, and sent nothing." WITH "The audit confirmed the known `bug:low` finding and sent nothing."
- DELETE "So this page doesn't rely on that sentence."
- REPLACE "Neither result weakens the conclusion, because it rests on the unchanged build that the parent record checked in its binary." WITH "The conclusion rests on the parent record's binary check of the unchanged build."
- REPLACE "The cause of the XSA-525 failure wasn't looked into." WITH "The XSA-525 failure wasn't investigated."

### Reader

1. This documents how eight Xen advisories published on 15 December 2026 apply to Qubes OS R4.3 and R4.4. It checks which fixes reached the shipped packages, which configurations are exposed, and whether removing two downstream Linux patches lost any protection.

2. XSA-537 can let a compromised HVM qube with a PCI device, including `sys-net` or `sys-usb`, retain access to memory Xen has reassigned. XSA-538 concerns AMD and Hygon hosts, but its impact on Qubes OS remains uncertain. R4.3 has fixes for both starting with Xen 4.19.6-8; the R4.4 development package still lacked them at the last check. XSA-534 and XSA-540 concern unusual memory configurations and explicitly enabled grant tables version 2, respectively.

3. It adds three advisories, audit notes and three evidence records. Users get commands to check their systems, install available fixes and identify the running hypervisor. The change itself doesn't modify Xen or Linux.

4. Checking both source trees and shipped binaries establishes whether the fixes actually reached users. Checking Qubes defaults distinguishes exposure on ordinary installations from exposure requiring unusual settings. The audit keeps these findings in folder `02` because it didn't demonstrate exploitation.

5. I'd ask for three things before merging:

   - Reconcile the categorical claim that XSA-538 affects default systems with QSB-130's uncertainty and the lack of an AMD test. Is `sec:high` still justified on the evidence presented?
   - Check whether the XSA-534 guidance distinguishes total installed RAM from the highest physical address occupied by RAM. The text alternates between those conditions.
   - Confirm that the package availability and update instructions still agree with the repositories at publication time. Make clear that the fixed binaries were inspected but weren't booted in this audit.

6. I skimmed these sentences, particularly where they repeated information from another page:

   - “That crosses the boundary between a qube and the rest of the system.”
   - “The Xen Project found and published this bug, and Qubes OS covers it with QSB-130.”
   - “This page records what the audit checked for R4.3 and R4.4.”
   - “The proof record covers the commands, logs and results for all eight advisories.”
   - “The audit notes list all findings.”
   - “The proof record has the logs, the commands and the results for all eight advisories of that day.”
   - “The audit notes list every finding of the audit.”
   - “Nothing was sent upstream: Qubes OS applies Xen's advisory patches itself.”
   - “So they will probably reach Qubes OS with a later Xen update.”
   - “The first pass ran on 15 December from 12:05 to 12:51 UTC.”
   - “A re-check ran from 12:53 to 13:24 UTC.”
   - “The model that wrote these pages compared every statement with the raw logs.”
   - “The log keeps the command output except that the lab host reads `build-host`.”

7. Yes. The distinction between a missing patch and demonstrated exposure matters here, especially for XSA-538. I would open it to see exactly what ran on hardware and what was established by inspecting packages. There is no section titled “Testing and verification” in the supplied text, so I would follow the proof record and read “What was not tested.”
