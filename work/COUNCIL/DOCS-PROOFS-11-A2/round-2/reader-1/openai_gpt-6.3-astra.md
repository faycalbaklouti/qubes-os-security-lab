1. This revises 26 test records for Qubes OS and related projects. The pages describe what failed, which revisions were tested, what happened after applying the fixes, and where to find the original evidence. They also distinguish earlier patches from the versions maintainers subsequently chose.

2. The records cover separate problems affecting different users. For example, Mirage firewall users can have traffic pass despite a deny rule, screenshot users can inadvertently send identifying information, and users who fail to unlock an encrypted device can leave two disposables running. What was wrong with the documentation itself is not stated.

3. The change reorganizes the proof READMEs around results, normal-use checks, test environments and limitations. It adds links to subsequent revisions, records upstream decisions and identifies which conclusions came from live tests, emulation, harnesses or source inspection.

4. The reason is clearest where a patch changed after testing. For example, the current SSH agent PR dropped the message length limit tested in an earlier revision. Keeping the original results alongside a link to the newer test prevents readers from attributing that protection to the current PR.

5. Before merging, I'd check three things:
   - The firewall #243/#244 page says “Both PRs together on current main” but immediately explains that `main` has moved on. Which revision should readers understand as the tested baseline?
   - The privcmd v2 table groups the plain hypercall with requests returning `ESRCH`, but the following paragraph says the hypercall returned Xen 4.19. I'd check the log and separate those results.
   - The #13 dnshole page calls both findings blocklist bypasses. The spoofed-source test shows that the packet was processed, but does it establish that a client received a blocked answer?

6. I would have skipped these sentences on a first pass, particularly where the same information appeared on several pages:

   - “The raw logs are listed [below](#raw-material).”
   - “The x86/xen one went to the x86 maintainers too.”
   - “It's kept for completeness and isn't part of the result above.”
   - “The logs are copied unchanged from the working directory of the test run, except that lab host names, addresses and instance IDs would be replaced.”
   - “Paths under `/srv/` in them are the lab's scratch directories.”
   - “The file is copied unchanged from the working directory of the test run, except that lab host names, addresses and instance IDs would be replaced.”
   - “Paths under `/srv/` in it are the lab's scratch directories.”
   - “The scripts are the same as in the earlier #84 record, with renamed qubes.”
   - “The scripts are the same as in the earlier #13 record, with renamed qubes.”
   - “The `main` builds reproduce the hashes of the earlier #84 record.”
   - “The `master` build gives the same hash as that record.”
   - “Log name suffixes are in parentheses.”
   - “Nothing here depends on it.”
   - “There are no mouse clicks in this run.”
   - “Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no collapsed section titled “Testing and verification” in the supplied text. The pages already present the test results directly. I would open the privcmd v2 trace to resolve the discrepancy in the table and the Heads screenshots to compare the two firmware builds.
