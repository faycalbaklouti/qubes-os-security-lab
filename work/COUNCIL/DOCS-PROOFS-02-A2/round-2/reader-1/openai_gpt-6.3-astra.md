1. This rewrites 26 Qubes OS test reports to put the observed results first. It also distinguishes the patches that were tested from later revisions and fixes that maintainers merged independently.

2. Readers can mistake evidence from an earlier patch for proof that the current PR works. Some reports also misidentified what was tested. The Whonix report, for example, attributed two release-based builds to `main` and the PR head.

3. The revised reports lead with the failure and the result of the tested fix. They compare builds in tables, link the logs, identify untested cases and point readers to newer evidence where available.

4. A maintainer can see what the test established before reading the setup and logs. Keeping the earlier records also makes it possible to check what was actually tested when a PR has since changed.

5. I would check the links to revised proofs and compare the corrected build identities against the logs. Three points need clarification:
   - The two USB #65 reports describe the kernel gadget as a virtual stick and a real USB mass-storage device respectively. Was either test performed with physical USB hardware?
   - The builderv2 copy-out report gives both zero pytest failures and 11 failures in the same named CI image. Which test selections produced those results?
   - Several pages say the audit has sent only security fixes upstream since 14 December. Is that still accurate, and does that policy belong in individual test reports?

6. I would have skipped these sentences, especially where they recur across reports:

   - “Nothing in this test depends on timing or memory accounting.”
   - “This functional test measures no timing or memory.”
   - “The throwaway qubes, the template and the policy file were removed after the run.”
   - “All throwaway test qubes were removed.”
   - “The job logs were downloaded from gitlab.com.”
   - “The commits in `patch/` have the author faycalbaklouti and no Co-authored-by trailers, and their code is identical to the tested RPM.”
   - “Since 14 December 2026 the audit sends only security fixes upstream, so this one stays in this tracker.”

7. No. There is no “Testing and verification” fold in the supplied text. These are the proof pages themselves. I would open the linked logs for the discrepancies above.
