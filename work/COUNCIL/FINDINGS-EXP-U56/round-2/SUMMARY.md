# Council FINDINGS-EXP-U56, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose-r2.patch: openai/gpt-6.3-astra | 37 cuts applied, 0 not found | - | - | 64 s |
| reader docs-prose-r2.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose-r2.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U56/round-2/cut-docs-prose-r2.patch` (37 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This was shown only in an emulator, because no test system here has a CPU with FRED." WITH "Only an emulator showed this; no test CPU had FRED."
- REPLACE "So which addresses arrive depends on timing." WITH "Which addresses arrive depends on timing."
- REPLACE "Page-fault addresses of dom0 show where its kernel keeps data and where its processes have memory, including mappings that were placed at random." WITH "Page-fault addresses reveal where dom0 stores kernel data and maps process memory, including randomized mappings."
- REPLACE "The tests triggered the leak only from a PV guest kernel, and didn't check whether user space in a PV guest can reach it." WITH "Only a PV guest kernel triggered the leak in tests. User space wasn't tested."
- REPLACE "No output is inconclusive, because the boot messages may have left the buffer." WITH "No output is inconclusive: the boot messages may have expired."
- REPLACE "In the emulator, stock Xen 4.22.0 with `fred=0` passed all four tests of the proof folder." WITH "In the emulator, stock Xen 4.22.0 with `fred=0` passed all four tests."
- REPLACE "A bug report for xen-devel, copied to the Xen security team, was ready but unsent when this page was written." WITH "A report for xen-devel, copied to the Xen security team, was ready but unsent at publication."
- REPLACE "The rest of the audit is on the [audit page](../../docs/audits/exp-u56-2026-12-15.md)." WITH "See the [full audit](../../docs/audits/exp-u56-2026-12-15.md)."
- REPLACE "R4.4 isn't released. Its development version builds Xen 4.22.0, and R4.3 ships Xen 4.19.6, which has no FRED code." WITH "The unreleased R4.4 builds Xen 4.22.0. R4.3 ships Xen 4.19.6, which has no FRED code."
- DELETE "- The harness leak caused all 16 CPU-policy fuzzer memory failures, not Xen."
- DELETE "- The Xen EPT paging-write design gap is rated as a bug because Qubes can't reach it."
- DELETE "- The multicall count is cut only for the calling guest's own batch, so it is rated as a bug."
- REPLACE "The review covered every changed function in the parts of Xen that qubes and stub domains can reach and that the Qubes configuration builds: 1,337 functions in 194 files." WITH "The review covered all 1,337 changed functions in 194 files that Qubes builds and qubes or stub domains can reach."
- DELETE "- Different model families made the finding and performed the second reading."
- REPLACE "The 14 MSI, MSI-X and IOMMU files. An earlier audit read them, and this one didn't read them again." WITH "The 14 MSI, MSI-X and IOMMU files covered by an earlier audit."
- REPLACE "Moving the packaging to 4.22.1 brings in most of what is missing." WITH "Updating to 4.22.1 supplies most missing fixes."
- REPLACE "The comparison used source trees only, with no live tests." WITH "Only source trees were compared. No live tests ran."
- REPLACE "The list covers x86 hypervisor fixes. It leaves out XSA-512 and 514, which fix the xenstore daemons, and XSA-519 and 520, whose code x86 builds don't include." WITH "The list covers x86 hypervisor fixes, excluding XSA-512 and 514 (xenstore daemons) and XSA-519 and 520 (code absent from x86 builds)."
- REPLACE "That holds for Xen 4.19.6, which Qubes OS R4.3 ships, and for Xen 4.22.0, which the R4.4 development version builds." WITH "Qubes OS R4.3 ships Xen 4.19.6, and the R4.4 development build uses Xen 4.22.0."
- REPLACE "Both policy campaigns saved the same out-of-memory artifact, which is the empty input." WITH "Both policy campaigns saved the empty input as their out-of-memory artifact."
- REPLACE "The timeouts probably came from load on the host while the jobs ran in parallel." WITH "Parallel jobs probably caused the timeouts through host load."
- REPLACE "That's where the 16 out-of-memory stops came from." WITH "This caused all 16 out-of-memory stops."
- REPLACE "The review covers each file that changed between Xen 4.19.6 and 4.22.0 in the parts of the Qubes build that qubes and stub domains can reach." WITH "The review covers every changed file reachable by qubes or stub domains in the Qubes build."
- REPLACE "Qubes OS R4.3 ships the first, and the R4.4 development version builds the second." WITH "Qubes OS R4.3 ships 4.19.6; R4.4 development builds use 4.22.0."
- REPLACE "It also found two non-security bugs." WITH "It also found two bugs without security impact."
- REPLACE "Holds. The new condition is equivalent to the old one." WITH "Holds. The conditions are equivalent."
- REPLACE "The audit sends no report about it. Xen bugs without a Qubes security impact stay in this tracker, and the Xen project asks for a reproducer with each report, which no test system here could run." WITH "This stays in the tracker because it has no Qubes security impact. Xen also asks for a reproducer, which no test system here could run."
- REPLACE "The commit itself calls such counts bogus." WITH "The commit calls such counts bogus."
- REPLACE "It reads the list of built files from the build of 4.22.0 with the Qubes configuration." WITH "It takes the file list from the Qubes-configured 4.22.0 build."
- REPLACE "The 14 MSI, MSI-X and IOMMU files, which this review didn't read again." WITH "The 14 MSI, MSI-X and IOMMU files from the earlier audit."
- REPLACE "Xen's own test suite gives the same result for each of its 147 test instances on the R4.3 hypervisor and on the R4.4 development hypervisor." WITH "All 147 Xen test instances gave identical results on the R4.3 and R4.4 development hypervisors."
- REPLACE "The suite is XTF, and the two packages are `xen-hypervisor-4.19.6-7` and `xen-hypervisor-4.22.0-1.18`." WITH "XTF ran on `xen-hypervisor-4.19.6-7` and `xen-hypervisor-4.22.0-1.18`."
- REPLACE "KSM was on at each host, which matters only for timing and memory results, not for these functional tests." WITH "KSM was on at each host. It affects timing and memory results, not these functional tests."
- REPLACE "It tests whether the forced-emulation prefix is available, and it isn't (`CONFIG_HVM_FEP` is off)." WITH "The forced-emulation prefix is unavailable (`CONFIG_HVM_FEP` is off)."
- REPLACE "Every run reported the requested delivery mode: FRED with `fred=1` and IDT with `fred=0`." WITH "Every run confirmed FRED with `fred=1` or IDT with `fred=0`."
- REPLACE "Four tests failed in both modes:" WITH "Failures in both modes:"
- REPLACE "Both scripts use `/work/bochs` as their working directory. That path replaces the lab path, and the Bochs configurations in `runs/` show the same replacement." WITH "Both scripts run in `/work/bochs`, which replaces the lab path here and in the Bochs configurations in `runs/`."

### Reader

1. This is an audit of the Xen upgrade planned for Qubes OS R4.4. It reports one security issue reproduced in an emulator, three non-security bugs and a gap between the development package and upstream fixes.

2. With FRED enabled, a compromised PV guest kernel can receive page-fault addresses belonging to dom0 or another PV domain. Those addresses can undermine memory layout randomization, but they don't expose memory contents. This concerns R4.4 testers; no released Qubes OS version is affected.

3. The change adds an advisory, an audit report and supporting evidence. It documents how to check whether a system is affected and how to disable FRED. It doesn't change Xen or the Qubes package.

4. Disabling FRED avoids the affected event delivery path and passed all four tests in the emulator. The advisory gives this workaround because no upstream fix was available on 15 December. The audit keeps the other findings in the tracker because they have no demonstrated security impact in Qubes.

5. I'd check four things before merging:

   - The audit says all 194 files are reachable, but the source review classifies 36 as unreachable and 14 as covered by an earlier audit. Which files count toward the 1,337 functions?
   - The packaging report says moving to 4.22.1 is the fix, although it lists six XSA fixes and five other fixes that came later. Which update closes the entire gap?
   - The fuzzing table counts seven timeouts, but the text describes 13 saved timeout artifacts. How do those counts relate?
   - What supports the claim that KSM doesn't change what a fuzzer finds, especially when the report attributes timeouts to host load?

6. I would have skimmed these sentences:

   - “The second reading confirmed each of these findings.”
   - “This folder belongs to the audit of 15 December 2026.” (Repeated across three proof pages.)
   - “It stays in this tracker.”
   - “All four campaigns started at 02:48:29 UTC on 15 December 2026.”
   - “Each campaign's `meta-*.txt` files record its segments, binary hash and options.”
   - “The feature came with ff10aa9d8f ("x86: Add Support for Paging-Write Feature").”
   - “The ledger has three replacements: A label of the earlier IOMMU audit became "an earlier audit of the MSI and IOMMU code", in 14 rows.”
   - “A queue label in the `time.c` row became a link to the stime2tsc() record.”
   - “In the `traps.c` row, "finding-01, held private for the Xen security team" became "the FRED finding of this audit (advisory 77)", because the finding is now public.”
   - “Nothing else was changed.”
   - “Written with AI assistance.”

7. Yes, but there's no collapsed “Testing and verification” section in the supplied text. I'd open the linked evidence to check how the emulator results were attributed to dom0 and how the report distinguishes those results from tests on installed Qubes systems.
