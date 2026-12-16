1. This documents the December 2026 audits of the Qubes Admin API, Xen and firewall qubes. It adds an advisory about what a restricted GUI domain can see, supporting evidence for two GUI domain findings, and a report on disabling Xen's unused profiler.

2. On Qubes OS 4.3.2, users who explicitly restrict their GUI domain to read-only global permissions still expose other qubes' names and resource usage to it. A separate, already reported bug lets the GUI domain manage certain disposables assigned to dom0. The tests did not demonstrate access to their private data. The Xen review found no security impact.

3. The change adds five documentation pages covering the findings, evidence, limitations and upstream status. It describes an untested workaround for the metadata exposure and a tested Xen build configuration change. It doesn't change the installed Qubes software.

4. The authors want to preserve reproducible evidence without filing duplicate reports or sending maintainers low-priority findings that no user has reported. The advisory distinguishes the restricted GUI configuration from the default configuration, which grants full control by design.

5. Before merging, I'd ask:
   - Why does the audit introduction count two security issues when the results table says one was closed as intended behavior and no longer counts as a finding?
   - Can the advisory say “no private volume contents were read” rather than “It read no data of those qubes”? The metadata is itself data.
   - Why does the statistics proof introduce “The first 20 lines” but show only five?
   - Can the Xen headline qualify “behaves the same” to reflect the tested configurations? The patched build wasn't run on bare metal, and the regression counts differ for an explained reason.
   - Do all the evidence links resolve, and will `COUNCIL_MODELS` be replaced before publication?

6. I skimmed or would have skipped these sentences because they repeat information already given or interrupt the results:

   - “Both review passes rated this a bug, not a security issue.”
   - “The maintainers asked that reports from code analysis give way to problems that users have reported.”
   - “No second model family checked the Xen review.”
   - “Its one item is a hardening change without security impact, so it stays here.”
   - “This folder holds the two runs of 13 December 2026.”
   - “The first line (`0`) means qubesd succeeded.”
   - “The payload follows.”
   - “No new issue was filed.”
   - “This folder holds the patch, the probes and the logs of 13 December 2026.”
   - “Paths of the audit's own files were shortened.”
   - “The lines are otherwise as recorded.”
   - “No second model family verified this item.”
   - “It stays in the tracker.”

7. Yes, if it existed. I'd want to distinguish what was demonstrated on the shipped system from what was inferred from source, particularly for the workaround and the patched Xen build. I didn't see a collapsed “Testing and verification” section in the supplied text. The proof pages already expose that information directly.
