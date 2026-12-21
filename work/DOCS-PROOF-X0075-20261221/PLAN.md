# PLAN: proof page for Xen finding X44-0075-01

Problem: a report to the Xen security team will link a public page that says what was shown about the x87 page-table write crash, on which builds, and which model did each step. No such page exists, and the lab logs are not in the tracker: `.gitignore` line 14 (`*.log`) kept `work/XL-009/logs/` out, although the fact sheet and both reviews say they are on origin/main.

Reader: a Xen security team member first (wants the trigger class, the versions, the shown effect and the decisive console lines), then a Qubes maintainer (wants who in Qubes can reach it and that it is denial of service under the Qubes threat model).

## Options

A. Page plus all 16 logs in the proof folder. Serial logs (pure console output) unchanged; run logs scrubbed: lab host name with a private IP, our lane and finding names in the run banner, test titles and paths, the lab tool name, and the objdump fragment of the test binary removed. A `SHA256SUMS` lists the published copies. The fold quotes serial-log lines byte for byte. Matches the sibling page `xenproject__xen__pae-pdpt-page-overrun` (logs inside the folder, scrubbing stated in one sentence) and `!proofs/**/*.log` in `.gitignore`.
B. Page with serial logs only. Smaller, no scrubbing needed, but then KSM state, normal-use results and version lines (all only in the run logs) have no public source, which breaks the rule that every claim is visible on the page or behind its link.
C. Page linking `work/XL-009/LAB.md` for details. LAB.md is Gemini-written, quotes logs with `...` gaps, contains reproduction commands and test-source paths. Rejected: exploit steps out, and the brief wants the fold from the logs.

Choice: A. Evidence of maintainers' preference: the sibling Xen proof page of the same day, written for the same team, keeps logs in `logs/` and says in one sentence what was replaced; Xen's own guide asks for a short description and a reproducer, but our rule keeps exploit code out, so the trigger stays one sentence.

## Layout (same order as the sibling page)

1. Title: `Xen: a PV guest kernel can crash the host with an x87 store to its own page table`.
2. Lead: what breaks (NULL hook call, host stops), who can trigger it (64-bit PV guest kernel; in Qubes: stub domains after a QEMU compromise, or a qube switched to PV), the result in one sentence (8 of 8 boots on 4.22.0 and 4.19.6 builds), no fix yet. Qubes framing: denial of service only, the Qubes threat model doesn't count it as security; Xen's policy does.
3. Results table: build x instruction x boots x result (4 rows). Then one fold with decisive lines: boot 1 of 4.22.0 fsts (version, build-id, register line with cr4, call trace, page walk L1, panic lines) and boot 1 of 4.19.6 fsts (version, build-id, call trace, panic lines), each with file name and line numbers; plus normal-use lines from the run log.
4. Test setup table: builds (not the shipped RPMs), dom0 Debian 13 + xl, CPU, SMEP/SMAP on, CET-IBT not exposed, KSM off host and dom0, guest XTF PV64 with address 0 unmapped, one vCPU, boot IDs.
5. Why it happens: four short paragraphs from the fact sheet, function names only, introducing commit abf5fb62f7.
6. Affected versions table: staging, stable-4.22, stable-4.19 heads (rechecked with git ls-remote today), R4.4 and R4.3, introduced in 4.11.0, branches between not checked.
7. What a fix has to do: one paragraph in words, from the fact sheet; no fix yet.
8. Not tested: no-SMEP, a page mapped at 0, CET-IBT, 32-bit PV, shadow paging, the 4.19 MMIO path, shipped packages, Qubes dom0, a real stub domain.
9. Steps and models: fold with table (finding, verification, second verification, lab test, triage, two reviews, this page).
10. Disclosure sentence.

Leave out: reporting status (mail being written), exploit steps, test source, lab names, lane IDs in visible text, LAB.md link.
