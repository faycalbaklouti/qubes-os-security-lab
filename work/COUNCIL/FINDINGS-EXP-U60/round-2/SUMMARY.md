# Council FINDINGS-EXP-U60, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.r2.patch: openai/gpt-6.3-astra | 54 cuts applied, 0 not found | - | - | 79 s |
| reader docs-prose.r2.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 100 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.r2.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U60/round-2/cut-docs-prose.r2.patch` (54 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Folder `01` requires a demonstration of impact, which this audit didn't provide." WITH "Folder `01` requires demonstrated impact, which this audit didn't show."
- REPLACE "The [proof record][proof] covers the commands, logs and results for all eight advisories. The [audit notes][notes] list all findings." WITH "See the [proof record][proof] for commands, logs and results for all eight advisories and the [audit notes][notes] for all findings."
- REPLACE "The [fix][patch] explains why that isn't enough. The two flushes miss entries when the change also rearranged IOMMU page tables." WITH "The [fix][patch] explains why the two flushes miss entries when the change also rearranged IOMMU page tables."
- REPLACE "And when the batch fails after it already removed the old mapping, there is no flush at all." WITH "If the batch fails after removing the old mapping, Xen skips the flush."
- DELETE "Other HVM qubes with PCI devices count too."
- DELETE "On a default install, `sys-net` and `sys-usb` have one."
- REPLACE "On R4.3, install the fixed Xen packages, which are in the security-testing repository until they move to the current one, and restart dom0:" WITH "On R4.3, install the fixed Xen packages from security-testing until they reach current, then restart dom0:"
- REPLACE "The second shows which hypervisor is running after the restart." WITH "The second identifies the running hypervisor after restart."
- REPLACE "For R4.4, the qubes-vmm-xen `main` branch hadn't changed since 8 December, and the newest development build was still 4.22.0-1.18." WITH "For R4.4, qubes-vmm-xen `main` hadn't changed since 8 December, and 4.22.0-1.18 was still the newest development build."
- REPLACE "While descending the nested page tables, Xen truncates the guest frame number and expects its upper bits to be zero, but it never checks them." WITH "Xen truncates the guest frame number while walking the nested page tables, assuming without checking that its upper bits are zero."
- REPLACE "Every default qube is PVH or HVM: application qubes and most system qubes are PVH, and `sys-net` and `sys-usb` are HVM with PCI devices." WITH "By default, application qubes and most system qubes are PVH. `sys-net` and `sys-usb` are HVM with PCI devices."
- REPLACE "A host that shows `GenuineIntel` is not affected." WITH "`GenuineIntel` means the host is unaffected."
- REPLACE "No AMD or Hygon host was available, so the affected code didn't run at all." WITH "No AMD or Hygon host was available, so the affected code didn't run."
- REPLACE "Whether a qube can reach the missing check in the Qubes OS configuration, and with which call, wasn't shown. QSB-130 leaves the same question open." WITH "Neither the audit nor QSB-130 establishes whether a qube can reach the missing check on Qubes OS or through which call."
- REPLACE "In release builds without `CONFIG_BIGMEM`, which is how Qubes OS builds Xen, Xen maps pages below 5 TiB directly and uses the mapcache only for pages above that boundary" WITH "Qubes OS builds Xen in release mode without `CONFIG_BIGMEM`, so Xen maps pages below 5 TiB directly and uses the mapcache only above that boundary"
- REPLACE "For XSA-534, run these soon after a boot, because `xl dmesg` keeps only the newest part of the Xen log:" WITH "For XSA-534, run these soon after boot, before `xl dmesg` loses the early Xen log:"
- REPLACE "For XSA-534 there is no practical workaround on an affected host." WITH "XSA-534 has no practical workaround on affected hosts."
- REPLACE "In R4.3, the patches that Qubes OS added on 15 December, in Xen 4.19.6-8 and 4.19.6-9, are for XSA-537, XSA-538 and XSA-552 only." WITH "On 15 December, Qubes OS patched only XSA-537, XSA-538 and XSA-552 in R4.3 Xen 4.19.6-8 and 4.19.6-9."
- REPLACE "Qubes OS lists two of them, XSA-537 and XSA-538, as affecting default systems." WITH "Qubes OS lists XSA-537 and XSA-538 as affecting default systems."
- REPLACE "The audit found no new security issue of its own." WITH "The audit found no new security issue."
- REPLACE "Qubes OS dropped its copies of two Linux advisory patches on the same day, and the new upstream kernels already contain them." WITH "That day Qubes OS dropped two Linux advisory patches already included upstream."
- REPLACE "It fetched the advisories and checked their patch files." WITH "It fetched the advisories and checked their patches."
- REPLACE "It also read the package lists of the Qubes repositories and the Qubes security pages, queried the bare-metal host, and checked the commits on xen.git and the kernel tags." WITH "It also checked Qubes package lists and security pages, queried the bare-metal host and checked xen.git commits and kernel tags."
- DELETE "It corrected the first pass in three places, listed under the findings."
- REPLACE "On 16 December, the binary check covered the fixed packages 4.19.6-8 and 4.19.6-9 and repeated the check on 4.19.6-7." WITH "On 16 December, the audit checked the fixed binaries 4.19.6-8 and 4.19.6-9 and rechecked 4.19.6-7."
- REPLACE "The re-check ran on a different model family from the first two parts of the first pass, but on the same model as its last part, so that part wasn't independently verified." WITH "The re-check used a different model family from the first pass's first two parts. It reused the last part's model, so that part lacked independent verification."
- REPLACE "Qubes OS builds Xen as a release build without `CONFIG_BIGMEM`, which maps every page below 5 TiB directly, so a normal host has nothing to leak through this bug." WITH "Qubes OS builds Xen in release mode without `CONFIG_BIGMEM`. Xen maps every page below 5 TiB directly, so a normal host has nothing to leak through this bug."
- REPLACE "One hunk of the XSA-540 patch doesn't apply either way, because it changes a comment that the fix for XSA-517 added, and neither Qubes tree has that fix." WITH "One XSA-540 hunk applies neither way. It changes a comment added by the XSA-517 fix, which neither Qubes tree has."
- REPLACE "The fixes of the eight advisories change no `ioreq` code, where the bug of [#11325][i11325] is ([advisory 00a][adv00a])." WITH "None of the eight fixes touches the `ioreq` code behind [#11325][i11325] ([advisory 00a][adv00a])."
- REPLACE "So the advisories also leave alone the code of our other open Xen reports, on MSI-X descriptors, ioreq pages, time conversion and the emulated PIC" WITH "The advisories also leave our other open Xen reports' code untouched: MSI-X descriptors, ioreq pages, time conversion and the emulated PIC"
- REPLACE "The R4.4 development repository still offers `xen-hypervisor-4.22.0-1.18`, the same package, by SHA-256, that the [earlier record][r44parent] examined, and `main` hasn't changed since 8 December." WITH "The R4.4 development repository still offers `xen-hypervisor-4.22.0-1.18`. Its SHA-256 matches the [earlier record][r44parent], and `main` hasn't changed since 8 December."
- REPLACE "Its log shows the commit, but no check of the bug against it, so the question stays open here." WITH "The log shows the commit but no check against the bug, so the question remains open."
- REPLACE "The upstream kernels 7.3.9, 6.18.68 and 6.12.122, which these branches now build, contain the fixes for all four December advisories against Linux, XSA-544 to XSA-547." WITH "The three branches now build upstream kernels 7.3.9, 6.18.68 and 6.12.122, which contain all four December Linux fixes, XSA-544 to XSA-547."
- REPLACE "The other patch files are on the advisory pages of [XSA-544][x544], [XSA-545][x545], [XSA-546][x546] and [XSA-547][x547]." WITH "Find the other patches on [XSA-544][x544], [XSA-545][x545], [XSA-546][x546] and [XSA-547][x547]."
- REPLACE "The check shows only that the fixes are present. No runtime test ran." WITH "The check verified presence only, not runtime behaviour."
- REPLACE "The log keeps the command output except that the lab host reads `build-host`." WITH "Only the lab hostname changed in the output, to `build-host`."
- REPLACE "XSA-534 and XSA-540 are unfixed in both releases too, but they matter only on hosts with a non-default setup." WITH "XSA-534 and XSA-540 remain unfixed in both releases but affect only non-default setups."
- REPLACE "The audit built each source tree from the upstream Xen tag and every patch that the branch lists in its spec file, in order." WITH "The audit applied each branch's spec file patches in order to the upstream Xen tag."
- REPLACE "The audit only read the two running systems: package versions, the settings and boot log of Xen, installed files and qube settings." WITH "Read-only checks on both systems covered package versions, Xen settings and boot logs, installed files and qube settings."
- REPLACE "KSM doesn't matter, because no timing or memory figure is claimed." WITH "KSM is irrelevant here: no timing or memory figure is claimed."
- REPLACE "One XSA-540 hunk is the exception: it applies neither way." WITH "One XSA-540 hunk applies neither way."
- REPLACE "The first three rows come from the re-check on 15 December" WITH "The first three rows are from the 15 December re-check"
- REPLACE "The last two come from 16 December ([fixed-build-check.log][fbc]), when 4.19.6-7 gave the same result again." WITH "The last two are from 16 December ([fixed-build-check.log][fbc]), when 4.19.6-7 gave the same result."
- REPLACE "XSA-537 reaches only HVM qubes, the ones that can have PCI devices" WITH "XSA-537 reaches only HVM qubes with PCI devices"
- REPLACE "The first pass also left out the second path that the advisory names, `XEN_DMOP_relocate_memory`." WITH "The first pass also missed the advisory's second path, `XEN_DMOP_relocate_memory`."
- REPLACE "The R4.4 branch was still at `9b0525d`, and the newest R4.4 development build was still 4.22.0-1.18" WITH "The R4.4 branch remained at `9b0525d`, and 4.22.0-1.18 was still its newest development build"
- REPLACE "No AMD or Hygon host was available, so the code path of XSA-538 didn't run." WITH "No AMD or Hygon host was available, so the XSA-538 code didn't run."
- REPLACE "No R4.4 system ran during this audit. For R4.4, the source, the package and its binary were checked, and the [earlier record of an installed R4.4 system][r44installed] shows that it boots this same build." WITH "This audit checked only the R4.4 source, package and binary. No R4.4 system ran. The [earlier installed-system record][r44installed] shows R4.4 booting the same build."
- REPLACE "Log 04 ends with an error of its own script, and log 05 repeats that step." WITH "Log 04 ends with a script error. Log 05 repeats that step."
- REPLACE "That build is `xen-hypervisor-4.22.0-1.18`, and the qubes-vmm-xen `main` branch that it comes from hadn't changed since 8 December." WITH "The build is `xen-hypervisor-4.22.0-1.18`, from qubes-vmm-xen `main`, unchanged since 8 December."
- REPLACE "So the parent record's result still holds: this build lacks the fixes for XSA-524, XSA-525, XSA-535 and XSA-543, which R4.3 has." WITH "The build still lacks four fixes present in R4.3: XSA-524, XSA-525, XSA-535 and XSA-543."
- REPLACE "The re-check's summary says that all four series apply in sequence, but its own log shows the XSA-524 and XSA-525 series failing." WITH "The re-check's summary says all four series apply in sequence, but its log shows XSA-524 and XSA-525 failing."
- REPLACE "An installed R4.4 system boots this build: its build ID `0996e8ad…` is the one in the package." WITH "An installed R4.4 system boots this build: its ID `0996e8ad…` matches the package."
- REPLACE "No R4.4 system ran in this audit. The installed-system link comes from the earlier record." WITH "No R4.4 system ran in this audit. The boot evidence is from the earlier record."

### Reader

1. This documents which of the eight Xen advisories published on 15 December 2026 affect Qubes OS and which fixes are in the shipped packages. It also checks that removing two downstream Linux patches lost no fixes and revisits four older fixes missing from R4.4. The audit found no new vulnerability.

2. On R4.3 before Xen 4.19.6-8 and the examined R4.4 development build, a compromised HVM qube with a PCI device, normally `sys-net` or `sys-usb`, could retain access to memory Xen reassigned. A second bug affects Xen's memory handling on AMD and Hygon hosts, but its practical impact on Qubes OS is unclear. Two other bugs require unusual host configurations.

3. It adds three advisory pages, audit notes and three proof records. Users get commands to check their exposure, update R4.3 and identify the running hypervisor. The records distinguish missing patches from demonstrated exploitation. The change itself doesn't modify Xen or Linux.

4. Upstream already published the vulnerabilities, and Qubes OS distributes the fixes. Checking both source and shipped binaries establishes which packages contain them. Checking Qubes defaults explains which upstream warnings matter to ordinary users. The advisories stay in folder `02` because the audit didn't demonstrate an isolation break.

5. I'd ask for four clarifications before merging:

   - Why does XSA-538 say every default qube on AMD is affected and retain `sec:high` when the audit explicitly says it hasn't established whether a qube can reach the missing check?
   - Does “no default install meets either precondition” hold for XSA-534? The stated precondition concerns hardware and XPTI. Could a default installation on sufficiently large Intel hardware meet it?
   - Can the proof record qualify “Every advisory patch applies forward to both Qubes trees” to account for the XSA-540 hunk and the absence of an XSA-533 patch for 4.19?
   - Does the earlier R4.4 binary check independently establish that XSA-525 is missing? I'd check that record because the later patch series failed for an unexplained reason.

6. I skimmed these sentences, particularly where they recur across the advisory and proof pages:

   - “That crosses the boundary between a qube and the rest of the system.”
   - “The Xen Project found and published this bug, and Qubes OS covers it with [QSB-130][qsb130].”
   - “The [proof record][proof] covers the commands, logs and results for all eight advisories.”
   - “The [audit notes][notes] list all findings.”
   - “Nothing was sent upstream: Qubes OS applies Xen's advisory patches itself.”
   - “The first pass ran on 15 December from 12:05 to 12:51 UTC.”
   - “It fetched the advisories and checked their patches.”
   - “A re-check ran from 12:53 to 13:24 UTC.”
   - “The re-check used a different model family from the first pass's first two parts.”
   - “It reused the last part's model, so that part lacked independent verification.”
   - “The XSA-544 patches had come from our pull request [QubesOS/qubes-linux-kernel#1426][pr1426].”
   - “The issue was still open on 16 December.”
   - “The first pass marked the findings as reproduced, but only the missing fixes were verified.”
   - “The logs keep the command output with a few substitutions.”
   - “Lab host names read as roles, such as `build-host` and `baremetal-r4.3-dom0`.”
   - “Work directories read `./work` and similar.”
   - “Six test qubes on the nested system read `lab-qube-1` to `lab-qube-6`, and internal run names were replaced.”
   - “Models used: finding and first checks by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon, verification by Gemini 4 Neon and Gemini 4 Carbon, the 16 December checks and this text by Claude Opus 5.5.”
   - “Written with AI assistance.”

7. There's no collapsed “Testing and verification” section in the supplied text. I'd open the linked proof record for the binary comparison and the limits of the XSA-538 evidence. Those determine whether the advisory's wording is justified.
