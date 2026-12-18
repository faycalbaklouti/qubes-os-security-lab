# Council DOCS-PROOFS-12-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 41 cuts applied, 0 not found | - | - | 100 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 212 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-12-A2/round-1/cut-docs.patch` (41 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "On `main`, both formulas stop when they install the GitHub CLI: dnf rejects the package with" WITH "On `main`, dnf rejects the GitHub CLI package in both formulas with"
- REPLACE "Its head is commit `8958e893`, the commit tested here, and its description links this page." WITH "Its head is the tested commit `8958e893`, and its description links this page."
- REPLACE "Both are package-name problems and have nothing to do with the key." WITH "Both are package-name problems unrelated to the key."
- REPLACE "Both files of the PR are byte for byte the files GitHub publishes:" WITH "Both PR files match GitHub's files byte for byte:"
- REPLACE "The Debian 13 client, where `/bin/sh` is dash, passed all 16 operations above on every arm: 16 ok on main, patched and reverted." WITH "The Debian 13 client (`/bin/sh` is dash) passed all 16 operations on main, patched and reverted."
- DELETE "The log keeps working."
- REPLACE "This is what the logging pipeline read during a clone of `small` on main, 5 seconds in (`anatomy-stock.log`). These are git's `want` and `done` lines, which the server never got:" WITH "Five seconds into a clone of `small` on main, the logging pipeline had read git's `want` and `done` lines before they reached the server (`anatomy-stock.log`):"
- REPLACE "The rows in detail, with the stock run in `logs/test-stock.log` and the patched run in `logs/test-patched.log`:" WITH "Stock: `logs/test-stock.log`. Patched: `logs/test-patched.log`."
- DELETE "The PR carries the same `qubes.Git`, as the hashes below show."
- REPLACE "The command of row 4, run in the client:" WITH "Row 4, in the client:"
- REPLACE "That record keeps the patch tested here; it is the same file, SHA-256 `f93f952d...`." WITH "That record holds the patch tested here (SHA-256 `f93f952d...`)."
- REPLACE "Boot F ran only the patched build, so these rows have no stock result (n/a)." WITH "Boot F ran only the patched build (stock: n/a)."
- REPLACE "This is a post-hoc test of the two patches mailed to the Devuan template author on 12 Dec 2026." WITH "The two patches were tested after mailing them to the Devuan template author on 12 Dec 2026."
- REPLACE "The two numbers came from different ways of stopping the daemon." WITH "The two runs stopped the daemon differently."
- REPLACE "The exact values, from the logs:" WITH "Values from the logs:"
- DELETE "The `/home` flags were already present on the stock template."
- REPLACE "On `/rw` the stock template really lacks `nodev`." WITH "Stock `/rw` lacks `nodev`."
- REPLACE "It is listed as untested in the sense that no fix for it was tested." WITH "No fix for this race was tested."
- REPLACE "Each patch in detail: its subject, what stock and the patched build did, and the normal-use check of the patched build." WITH "Patch subjects, results and normal-use checks:"
- DELETE "The rows in detail:"
- REPLACE "Each patch alone was run with the stand-in stub only, not with the real stubdom." WITH "Each patch alone was tested only with the stand-in stub."
- DELETE "Patch 1 and patch 2 alone were tested with the stand-in stub, not with the real stubdom."
- REPLACE "Not tested on bare-metal Xen hardware. The release build (`CONFIG_DEBUG=n`) was not run. There `ASSERT_UNREACHABLE()` compiles to a no-op, so host stability is unaffected, and only the guest's own virtual HPET GSI assertion count can leak." WITH "Neither bare-metal Xen nor the release build (`CONFIG_DEBUG=n`) was tested."
- REPLACE "This page records three low-priority Xen hypervisor bugs found by code analysis, and the patches for them: the HVM S3 resume path doesn't take the domain lock, a vIO-APIC EOI race can hit an assertion on debug builds, and `XEN_DMOP_inject_event` doesn't validate the event it injects." WITH "Code analysis found three bugs: HVM S3 resume skips the domain lock, a vIO-APIC EOI race can hit a debug assertion, and `XEN_DMOP_inject_event` skips event validation."
- REPLACE "Adversarial review also caught a gap in the VMX/SVM exception switch" WITH "The VMX/SVM exception switch also has a validation gap"
- REPLACE "The reviewed patch validates" WITH "The patch validates"
- REPLACE "The patch on this page was not sent. On 16 Dec 2026 the bug went to the Xen security team as a report without a patch, which is what the Xen Project asks for when the contributor can't sign off a patch" WITH "On 16 Dec 2026 the Xen security team received the report without the patch, as Xen requests when contributors can't sign off"
- REPLACE "The patch series was not sent. On 16 Dec 2026 the bug went to the Xen security team as a report without a patch, which is what the Xen Project asks for when the contributor can't sign off a patch" WITH "On 16 Dec 2026 the Xen security team received the report without the patch series, as Xen requests when contributors can't sign off"
- REPLACE "Defensive verification only: no cross-domain memory read/write or page reallocation exploit was executed against unpatched Xen" WITH "No cross-domain memory read/write or page reallocation exploit was run against unpatched Xen"
- DELETE "Defensive verification only."
- REPLACE "Arm 1 is the baseline, arm 2 has both patches, and arm 3 is a `git revert` of both patches." WITH "Arm 1: baseline. Arm 2: both patches. Arm 3: `git revert` of both."
- REPLACE "In the test below one such extent took" WITH "One such extent took"
- REPLACE "Those cycle counts are about 304 ms and about 113 ms on stock, and ~2 us and ~1 us patched." WITH "At 2.7 GHz, that is about 304 ms and 113 ms on stock, and ~2 us and ~1 us patched."
- REPLACE "This page shows the overflow in a unit test at five CPU frequencies, shows that default HVM64 and PV64 guests reach the path on stock `staging`, and tests the fix live." WITH "A unit test showed the overflow at five CPU frequencies. Live tests confirmed reachability from default HVM64 and PV64 guests on stock `staging` and tested the fix."
- DELETE "The checks in detail:"
- REPLACE "That was defensive scope: the `stime2tsc()` `delta <<= 2` pCPU soft lockup" WITH "The `stime2tsc()` `delta <<= 2` pCPU soft lockup"
- DELETE "The tests in detail:"
- REPLACE "Not tested on bare-metal Xen hardware or with Windows guest OSes. Default Qubes OS 4.3 `<viridian/>` does not enable `HVMPV_stimer`." WITH "Not tested on bare-metal Xen or with Windows guests."
- DELETE "The scenarios in detail:"
- REPLACE "Unpatched: passes all 6 cases, 0 unwritten bytes, 0 leaked. Patched: passes all 6 cases identically, 0 unwritten bytes, 0 leaked." WITH "Both builds pass all 6 cases identically: 0 unwritten bytes, 0 leaked."
- REPLACE "Under normal networking, an uncompromised Linux `xen-netback` does not emit GSO extra info on non-TCP or truncated-IP frames. Triggering this requires a malicious or buggy network backend: in Qubes OS, a compromised NetVM serving an opt-in Windows qube with PV network drivers installed." WITH "An uncompromised Linux `xen-netback` normally sends no GSO extra info on non-TCP or truncated-IP frames. Triggering this requires a malicious or buggy backend."

### Reader

1. **What is this about?**

   This updates 15 test records for Qubes community tools, the Devuan template, v4l2loopback, Xen and the Windows PV network driver. Each record describes a failure, the proposed fix, what the tests showed and, where known, what happened upstream.

2. **What goes wrong today, and for whom?**

   The records describe different problems affecting Qubes users, guest operators and Xen administrators, from failed package installations and hanging Git operations to host crashes. The problem with the existing documentation itself is not stated.

3. **What does the change do?**

   It rewrites the proof READMEs around the observed failures and before-and-after results. It distinguishes live tests from source analysis and test harnesses, links related records, updates upstream status and corrects earlier claims about the Devuan patches. It changes documentation only.

4. **Why this approach?**

   Not stated explicitly. The result tables let me check what changed without reading every test command. The separate coverage sections help me judge how far the results apply to an actual Qubes installation.

5. **What would you check or ask before merging?**

   - The nine-patch Xen overview says every stock build failed and every patched build passed. The RMRR failure was demonstrated in a userspace ASan test. Does the opening accurately distinguish that from a failure on booted Xen?
   - The Xen PoD impact section attributes 51–59 ms to a release-build stubdomain, but the table gives individual release timings for dom0 and only aggregate wall time for the stubdomain. Which log supports that attribution?
   - The Devuan instructions say each scenario sends five blocked packets, but S4 reports three. Which count is correct?
   - The sys-git reverted loop reports one successful clone out of 30, although three calls were excluded because of an unrelated policy failure. Why not put the uncontaminated rerun in the table?
   - Do the dated upstream statuses, links to later records and claims about identical tested trees match their sources?
   - Can the model attribution be given once per page? Some pages have both a detailed table and a paragraph repeating it.

6. **Which sentences would I have skipped?**

   - “Table A has the live runs on Qubes OS 4.3.2.”
   - “The wrapper scripts show the scratch folder of the test host as `/work`.”
   - “The log keeps working.”
   - “The result was the same.”
   - “All temporary VM disk images were deleted after the tests.”
   - “The two xenstored RFC patches mailed on 12 Dec 2026 hold up on a real Xen host.”
   - “Nothing in the sent mail is contradicted.”
   - “The states come from this tracker's [upstream status page].”
   - “The exact output:” (repeated on several pages).
   - “Defensive verification only.”
   - “Review of the final tree on 16 Dec by GPT 6.3 Astra.”
   - “Text of the PR description by Claude Opus 5.5, with three rounds of cut and reader review by GPT 6.3 Astra.”
   - “Text of this page by Claude Opus 5.5, rewritten on 18 Dec by Claude Opus 5.5 with text review by GPT 6.3 Astra.”

7. **Would I open “Testing and verification”?**

   There is no collapsed section with that title in the supplied text. These pages are themselves the verification records. I would open the individual trace sections where a result needs checking, particularly the xenstored traces, and use the linked logs to resolve the discrepancies above.
