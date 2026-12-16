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
