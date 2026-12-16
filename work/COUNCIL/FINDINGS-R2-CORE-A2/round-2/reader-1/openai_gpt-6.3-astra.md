1. This documents the December 13–14 audits of the Qubes Admin API, Xen and firewall qubes. It adds an advisory about information visible to a restricted GUI domain and three proof pages covering that finding, an existing disposable-tag bug and Xen hardening.

2. Users who explicitly restrict their GUI domain to global read-only permissions can still expose other qubes' names and activity to it. Separately, stale tags give the GUI domain management access to certain disposables assigned to dom0. The tests did not establish that it could copy their private data. The Xen review found no demonstrated security impact.

3. The change adds documentation, test results, limitations and links to supporting evidence. It describes an untested workaround for the metadata leak and a proposed Xen configuration change. It doesn't change the installed software.

4. The audit distinguishes newly confirmed findings from existing reports, rejected claims and hardening opportunities. It keeps the metadata finding in the tracker because the configuration is optional and the observed exposure was limited to metadata. The Xen recommendation removes an unused profiler.

5. I'd ask about four points before merging:

   - Why does the advisory open with “Security grounds” when the classification is `bug:low`? Does the documented policy promise confidentiality for that metadata?
   - Why does the results table retain `sec:low` for the restore finding that maintainers closed as intended behaviour and the tracker excluded?
   - The Xen introduction says the 35 test runs matched, but the table shows different totals. The explanation about the vCPU count comes much later. Can the opening distinguish equivalent results from identical results?
   - Do all relative proof links resolve, and are the limitations of the untested workaround clear wherever readers encounter it?

6. I would have skimmed these sentences because they repeat information or describe administrative details:

   > Both reviews rated this a bug because only names and activity cross the boundary, and the GUI domain already controls its qubes' windows.

   > See the [proof folder][proof] for the scripts and logs, and the [audit notes][notes] for the other findings.

   > The pull requests link both proofs: [the restore disposable's `default_dispvm`][p01] and [the `backup-restore-*` tags][p04].

   > No claim on this page depends on timing or memory.

   > The logs use role names instead of lab names for test qubes.

   > Apart from the role names and shortened paths of the audit's own files, the lines are as recorded.

   > No claim here depends on timing or memory.

   > Apart from those names and shortened paths of the audit's own files, the lines are as recorded.

   > Written with AI assistance.

7. There is no collapsed “Testing and verification” section in the supplied text. I would open one if present, particularly to check the Xen results and distinguish what ran on stock packages, patched builds and bare metal. The individual proof pages already provide most of that information.
