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
