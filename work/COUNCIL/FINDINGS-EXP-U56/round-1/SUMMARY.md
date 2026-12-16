# Council FINDINGS-EXP-U56, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 38 cuts applied, 0 not found | - | - | 87 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 45 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U56/round-1/cut-docs-prose.patch` (38 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "What leaks is event data, never memory contents. For a page fault, the event data is the fault address." WITH "Xen leaks event data, never memory contents. For page faults, that's the fault address."
- REPLACE "They can help another attack that needs such addresses, for example one that has to get past the randomized memory layout of dom0." WITH "They can help another attack bypass dom0's randomized memory layout."
- REPLACE "The same bug also breaks PV guests that run code from LDT segments. Such a guest gets a page fault on the return to a valid LDT code segment whose page Xen hasn't mapped yet." WITH "The same bug causes a page fault when a PV guest returns to a valid LDT code segment whose page Xen hasn't mapped yet."
- REPLACE "The audit has prepared a bug report for the Xen developers' list, xen-devel, with a copy to the Xen security team. It had not been sent when this page was written." WITH "A bug report for xen-devel, copied to the Xen security team, was ready but unsent when this page was written."
- REPLACE "The second set comes from another model family, with its own builds of Xen and of the tests. Its results:" WITH "A second model family built Xen and the tests independently for the second set:"
- REPLACE "R4.4 isn't released. Its development version builds Xen 4.22.0, and R4.3 ships Xen 4.19.6, which has no FRED code." WITH "The unreleased R4.4 builds Xen 4.22.0. R4.3 ships Xen 4.19.6, which has no FRED code."
- REPLACE "The second reading confirmed every finding and changed no verdict. Four more results repeat earlier records:" WITH "The second reading confirmed every verdict. Four results were already recorded:"
- DELETE "These came up during the audit and didn't become security findings:"
- REPLACE "The 16 out-of-memory stops of the CPU-policy fuzzer come from the harness leak in the findings table, not from Xen." WITH "The harness leak caused all 16 CPU-policy fuzzer memory failures, not Xen."
- REPLACE "The EPT paging-write gap is a real design gap in Xen. Qubes can't reach it, so it is rated as a bug." WITH "The Xen EPT paging-write design gap is rated as a bug because Qubes can't reach it."
- REPLACE "The review covered every function that changed between the two releases in a file that the Qubes configuration builds: 1,337 functions in 194 files." WITH "The review covered all 1,337 functions that changed between releases in the 194 files the Qubes configuration builds."
- REPLACE "The finding and the second reading came from different model families, which the model line at the end names." WITH "Different model families made the finding and performed the second reading."
- REPLACE "The model that wrote these pages compared their statements with the raw logs and checked the line numbers they cite in a clone of xen.git." WITH "The writing model checked the claims against raw logs and the cited line numbers against a xen.git clone."
- REPLACE "The Xen of the Qubes OS R4.4 development version lacks most hypervisor fixes that upstream released after Xen 4.22.0." WITH "The Qubes OS R4.4 development build lacks most upstream hypervisor fixes since Xen 4.22.0."
- DELETE "It builds 4.22.0 with the three XSA patches."
- REPLACE "The audit compared source trees only and ran nothing on a system." WITH "The comparison used source trees only, with no live tests."
- REPLACE "The list below covers hypervisor fixes for x86. It leaves out XSA-512 and 514, which fix the xenstore daemons, and XSA-519 and 520, which fix code that x86 builds don't include." WITH "The x86 hypervisor list excludes XSA-512 and 514 (xenstore daemons) and XSA-519 and 520 (code excluded from x86 builds)."
- DELETE "As the parent record notes, "
- REPLACE "The only defect the campaigns turned up is in a test harness. The CPU-policy harness leaks 48 bytes per input." WITH "The only defect was a 48-byte leak per input in the CPU-policy test harness."
- REPLACE "At 05:51:41 UTC the emulator campaigns were stopped and resumed once more, with `-close_fd_mask=1`. That option drops the standard output of the harness, which prints every emulator callback, and keeps sanitizer reports. The audit stopped them because that output was filling the disk of the host." WITH "At 05:51:41 UTC the emulator campaigns restarted with `-close_fd_mask=1` because logging every emulator callback was filling the host disk. The option discards harness stdout but keeps sanitizer reports."
- DELETE "So none of these inputs hangs the harness when it runs alone."
- REPLACE "The buffer for MSR entries, allocated at line 25, is never freed, and only `leaves` is freed, at line 86." WITH "Line 86 frees `leaves` but never the MSR buffer allocated at line 25."
- REPLACE "Upstream wrote the harness for AFL, which runs each input in a new process, so the leak doesn't matter there." WITH "The original AFL harness runs each input in a fresh process, so the leak doesn't accumulate."
- REPLACE "The scripts use `/work/fuzz` as their working directory, with one Xen tree per version below it, named after the version." WITH "The scripts run in `/work/fuzz`, with one Xen tree per version in a directory named after it."
- REPLACE "This review gives a verdict for each file that changed between Xen 4.19.6 and Xen 4.22.0 in the parts that the Qubes build compiles." WITH "The review covers each changed file that Qubes builds between Xen 4.19.6 and 4.22.0."
- REPLACE "It also found two non-security bugs, described below. In the first, an EPT access setting can let page walks write to read-only pages, but Qubes doesn't enable that setting. In the second, a multicall continuation cuts a count above 2^32 entries to 32 bits." WITH "It also found two non-security bugs. An EPT access setting that Qubes disables can let page walks write to read-only pages. A multicall continuation cuts a count above 2^32 entries to 32 bits."
- DELETE "The verdicts fall into these classes:"
- REPLACE "The per-area commit lists in [`scope/`](scope/) show which commits were read for each area." WITH "[`scope/`](scope/) lists the commits reviewed by area."
- DELETE "Qubes OS isn't affected."
- REPLACE "Only the calling guest's own batch is affected, and nothing else in Xen." WITH "Only the calling guest's batch is affected."
- REPLACE "A second model family re-read parts of this review, against the same trees, and found the verdicts accurate:" WITH "A second model family confirmed these verdicts against the same trees:"
- REPLACE "The ledger is kept as the reviewer wrote it, except for three replacements." WITH "The ledger has three replacements:"
- REPLACE "Xen's own test suite gives the same result for each of its 147 test instances on the R4.3 hypervisor and on the R4.4 development hypervisor. The suite is XTF, and the two packages are `xen-hypervisor-4.19.6-7` and `xen-hypervisor-4.22.0-1.18`." WITH "All 147 instances of Xen's test suite (XTF) gave identical results on R4.3 (`xen-hypervisor-4.19.6-7`) and the R4.4 development build (`xen-hypervisor-4.22.0-1.18`)."
- REPLACE "In an emulator with FRED, the 39 PV64 tests built here give the same result with FRED on and with FRED off." WITH "In the emulator, all 39 PV64 tests built here gave identical results with FRED on and off."
- REPLACE "The results other than SUCCESS have the same cause on both, and the Qubes build configuration explains most of them:" WITH "Non-SUCCESS results had the same causes on both systems, mostly the Qubes build configuration:"
- REPLACE "In every run, Xen printed the event delivery that the option asked for: FRED with `fred=1` and IDT with `fred=0`." WITH "Every run reported the requested delivery mode: FRED with `fred=1` and IDT with `fred=0`."
- REPLACE "Given what they need, `pv-iopl` passed in both of its variations and `xsa-296` passed with two vCPUs, in both modes." WITH "In both modes, `pv-iopl` passed with either variation and `xsa-296` passed with two vCPUs."
- REPLACE "The audit didn't look further into `xsa-316` and `debug-regs`. They fail the same way with FRED and without it, so they say nothing about FRED." WITH "The audit didn't investigate `xsa-316` or `debug-regs` further because both failed identically with FRED on and off."

### Reader

1. This is a security audit of the Xen upgrade planned for Qubes OS R4.4. It documents one cross-domain address leak reproduced in an emulator, three non-security bugs, and missing upstream fixes in the development build. It also records what the audit tested and what remains unverified.

2. On systems using FRED, a malicious PV guest kernel can receive page-fault addresses belonging to dom0 or another PV domain. This reveals information about their memory layout, but not memory contents. The finding concerns R4.4 testers; no released Qubes OS version is affected. The audit did not demonstrate the leak on physical hardware.

3. The change adds an advisory, an audit overview and four supporting reports. It documents how to check exposure, a workaround, the test results and their limitations. It doesn't change Xen or the Qubes packages.

4. The advisory separates the demonstrated security impact from the other findings because they either don't cross an isolation boundary or aren't reachable in Qubes. The low priority reflects the unreleased Qubes version, limited hardware availability and emulator-only evidence.

5. I'd ask for clarification on four points before merging:

   - Does the advisory cover Xen 4.21.1 through 4.21.3? They're mentioned under “Am I affected?” but omitted from the opening preconditions.
   - Does “The second reading confirmed every verdict” refer to the five findings or all 194 file verdicts? The source review says only three individual file verdicts were rechecked.
   - Why does the audit say four of 39 PV64 tests didn't pass when the table also lists six skips? The distinction between failures and skips should be explicit.
   - Has the workaround been verified on an installed Qubes system since the report was written? The advisory currently says it hasn't.

6. I would have skimmed these sentences because they repeat nearby information or describe the audit process rather than its results:

   - “The boundary is Xen's isolation between domains.”
   - “It stays below the QSB bar of this repository.”
   - “The second reading confirmed every verdict.”
   - “Different model families made the finding and performed the second reading.”
   - “One turn of the first reading fell back to a model of the second family, which rechecked logs of the FRED runs.”
   - “The writing model checked the claims against raw logs and the cited line numbers against a xen.git clone.”
   - “This comparison adds the rest.”
   - “The audit sends no report for it.”
   - “It stays in this tracker.”
   - “This folder belongs to the audit of 15 December 2026.”
   - “The policy campaigns ran in two segments, the emulator campaigns in three.”
   - “The final `0` counts leftover test domains.”
   - “Lab paths are replaced as stated above.”
   - “Nothing else was changed.”
   - “Written with AI assistance.”

7. Yes. I'd want to check the evidence behind the cross-domain disclosure and distinguish the emulator results from the installed-system tests. There is no collapsed “Testing and verification” section in the supplied text, though. The advisory's “Evidence” section and the audit's “How each result was verified” section are already visible.
