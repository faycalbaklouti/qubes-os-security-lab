# Council FINDINGS-EXP-U56, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose-r3.patch: openai/gpt-6.3-astra | 36 cuts applied, 0 not found | - | - | 65 s |
| reader docs-prose-r3.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 52 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose-r3.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U56/round-3/cut-docs-prose-r3.patch` (36 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Qubes OS R4.4, which is still in development, runs dom0 and the stub domains in PV mode." WITH "The Qubes OS R4.4 development build runs dom0 and stub domains in PV mode."
- REPLACE "This was shown only in an emulator, because no test system here has a CPU with FRED." WITH "Only an emulator demonstrated this because no test CPU has FRED."
- REPLACE "Kind and priority: `sec:low`, below the QSB bar of this repository." WITH "Rating: `sec:low`, below this repository's QSB bar."
- REPLACE "Xen leaks event data, never memory contents. For page faults, that's the fault address." WITH "Xen leaks event data (the fault address for page faults), never memory contents."
- REPLACE "After the reboot, run this in dom0:" WITH "After rebooting, run in dom0:"
- REPLACE "As of 15 December 2026 there is no upstream fix." WITH "No upstream fix exists as of 15 December 2026."
- REPLACE "A bug report for xen-devel, copied to the Xen security team, was ready but unsent when this page was written." WITH "At publication, a report for xen-devel with the Xen security team copied was ready but unsent."
- REPLACE "The [proof folder](../../proofs/xen__x86-fred-eretu-event-leak/README.md) has the tests, the scripts and the logs of every run, in two sets." WITH "The [proof folder](../../proofs/xen__x86-fred-eretu-event-leak/README.md) contains two sets of tests, scripts and logs for every run."
- REPLACE "The Xen 4.22 code that Qubes OS R4.4 will ship has one new security issue on the paths that qubes and stub domains reach." WITH "Xen 4.22 for Qubes OS R4.4 has one new security issue reachable from qubes and stub domains."
- REPLACE "The audit also found two non-security bugs in Xen and one in a Xen test harness, and that the R4.4 development build lacks fixes that upstream released after Xen 4.22.0." WITH "The audit also found two non-security bugs in Xen, one in a Xen test harness and missing upstream fixes after Xen 4.22.0 in the R4.4 development build."
- REPLACE "Four results were already recorded:" WITH "Four earlier results:"
- REPLACE "It found 36 of these files not reachable in the Qubes build." WITH "Of these, 36 are unreachable in the Qubes build."
- REPLACE "It considered HVM, PVH and PV qubes as attackers, and a stub domain, which runs the device model of an HVM qube." WITH "It considered HVM, PVH and PV qubes and an HVM qube's stub domain as attackers."
- REPLACE "No CPU here has FRED, so the FRED results come from Bochs, which emulates it." WITH "Bochs emulated FRED because no test CPU has it."
- REPLACE "This is a non-security bug report for a version in development, rated `bug:low`." WITH "This development release has a non-security bug rated `bug:low`."
- REPLACE "Only source trees were compared. No live tests ran." WITH "The comparison used only source trees, with no live tests."
- REPLACE "The list covers x86 hypervisor fixes. It leaves out" WITH "The x86 hypervisor list excludes"
- REPLACE "That holds for Xen 4.19.6, which Qubes OS R4.3 ships, and for Xen 4.22.0, which the R4.4 development version builds." WITH "Qubes OS R4.3 ships Xen 4.19.6 and the R4.4 development build uses Xen 4.22.0."
- REPLACE "All four campaigns ran on one KVM host. KSM was on there, which can change timing, and so the timeouts below, but not what the harness computes for an input." WITH "All four campaigns ran on one KVM host with KSM on. KSM can affect timing and timeouts but not the harness result for an input."
- REPLACE "The emulator campaigns kept 5 and 8 timeout artifacts across their segments. That is more than the timeout column, which sums the counts in the last status line of each segment." WITH "The emulator campaigns saved 5 and 8 timeout artifacts, more than the table reports because it sums only each segment's final status counts."
- REPLACE "The original AFL harness runs each input in a fresh process, so the leak doesn't accumulate." WITH "AFL runs each input in a fresh process, so the leak doesn't accumulate."
- REPLACE "A fix would free that buffer as well, next to `free(leaves)`." WITH "A fix would free that buffer next to `free(leaves)`."
- REPLACE "The review gives a verdict for each of the 194 files that changed from Xen 4.19.6 to 4.22.0 in the areas of the Qubes build that qubes and stub domains may reach." WITH "The review covers 194 changed files in potentially reachable parts of the Qubes build, with a verdict for each."
- REPLACE "It also found two bugs without security impact." WITH "It also found two non-security bugs."
- REPLACE "HVM, PVH and PV qubes, and a stub domain, which runs the device model of an HVM qube" WITH "HVM, PVH and PV qubes, and an HVM qube's stub domain"
- REPLACE "Holds. The conditions are equivalent." WITH "Holds."
- REPLACE "This is a non-security bug, rated `bug:low`. It stays in this tracker." WITH "Rated `bug:low`. It stays in this tracker."
- REPLACE "A second model family confirmed these verdicts against the same trees:" WITH "A second model family checked the same trees and confirmed:"
- REPLACE "All 147 test instances of Xen's test suite gave the same results on the R4.3 hypervisor and the R4.4 development hypervisor." WITH "All 147 Xen test instances gave identical results on the R4.3 and R4.4 development hypervisors."
- DELETE "XTF ran on `xen-hypervisor-4.19.6-7` and `xen-hypervisor-4.22.0-1.18`."
- REPLACE "KSM was on at each host, which matters only for timing and memory results, not for these functional tests." WITH "Both hosts used KSM, which affects timing and memory results but not these functional tests."
- REPLACE "The Xen image of the third row is the stock image of the [FRED proof folder](../xen__x86-fred-eretu-event-leak/README.md), and the metadata of each run records its hash." WITH "The PV64 runs used the stock image from the [FRED proof folder](../xen__x86-fred-eretu-event-leak/README.md). Each run's metadata records its hash."
- REPLACE "Every instance has the same result on both systems" WITH "Per-instance results match"
- REPLACE "Every test gave the same result in both modes" WITH "All results matched"
- REPLACE "The audit didn't investigate `xsa-316` or `debug-regs` further because both failed identically with FRED on and off." WITH "Neither `xsa-316` nor `debug-regs` was investigated further because both failed identically in both modes."
- REPLACE "XTF on a Qubes system: copy an XTF build and `xtf-run.py` to dom0, then run the line below. It creates and destroys test domains, so use a test system." WITH "On a Qubes test system, copy an XTF build and `xtf-run.py` to dom0. This command creates and destroys test domains:"

### Reader

1. This is an audit of Xen 4.22 for the Qubes OS R4.4 development build. It reports one security issue demonstrated in an emulator, three other bugs and a gap in upstream fixes. It also documents the tests and their limits.

2. With FRED enabled, an attacker controlling a 64-bit PV guest kernel can receive page-fault addresses from another PV domain, including dom0. This can reveal randomized memory addresses, but it doesn't expose memory contents. The issue concerns R4.4 testers and users of affected Xen versions. No released Qubes OS version is affected.

3. The change adds an advisory, an audit report and four supporting documents. It explains how to check whether FRED is active, disable it and verify the workaround. It doesn't patch Xen.

4. Disabling FRED avoids the affected code path and passed all four tests in the emulator. The documentation distinguishes the demonstrated leak from findings based on source review alone. The missing upstream fixes are left to Xen point releases, following Qubes maintainers' practice.

5. I'd check three things before merging:
   - The advisory accounts for 11 of the 12 reported dom0 addresses. What was the twelfth?
   - The audit says 36 functions are unreachable, but the source review counts 36 files. Which is correct?
   - Does the evidence support calling the issue reachable from stub domains when the tests required control of a PV kernel and didn't test user space? I'd want that distinction clear in the audit's opening sentence.

6. I would have skipped these sentences:

   > The second reading confirmed each of these findings.

   > This folder belongs to the audit of 15 December 2026.

   That sentence appears in three supporting documents.

   > The first segment of every campaign ended at 03:20 or 03:21 UTC, after 1,921 to 1,959 seconds of fuzzing.

   > At 03:40:21 UTC the campaigns resumed from their saved corpora, for the rest of their six hours, with each temporary directory inside its run directory.

   > The ledger has three replacements: A label of the earlier IOMMU audit became "an earlier audit of the MSI and IOMMU code", in 14 rows.

   > A queue label in the `time.c` row became a link to the stime2tsc() record.

   > In the `traps.c` row, "finding-01, held private for the Xen security team" became "the FRED finding of this audit (advisory 77)", because the finding is now public.

7. Yes, but there's no collapsed section called “Testing and verification” in the supplied text. I'd read the advisory's Evidence section and open the linked proof because the distinction between emulation and hardware testing matters to the security claim.
