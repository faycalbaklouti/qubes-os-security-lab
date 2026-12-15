# RESPONSES, council EXP-U56-F01-WRITER-README round 2 (prose)

Valid critiques: GPT 6.3 Astra (5 blocking), Gemini 4 Neon (8 blocking). Gemini 4 Carbon failed after gateway errors (not counted). The README was rewritten from `README.template.md`; the folds are now generated from the serial logs by `scripts/folds.py` (lines kept byte for byte apart from the trailing carriage returns, `[...]` where lines are skipped).

## GPT 6.3 Astra

| # | Point | Outcome |
|---|---|---|
| B1 | "The swapped build did all of this in both sets" | Fixed: "In both sets, the swapped build passed the one-vCPU, two-vCPU and two-guest tests and the example and selftest tests. The dom0, pv-iopl and xsa-296 tests ran on it only in the second set, and the dom0 test again in the published-steps run." |
| B2 | "Everything ran in Bochs" vs checks on Qubes machines | Fixed: "All FRED tests ran in Bochs"; the unlogged sentence about Qubes systems without FRED is removed (Neon B2). |
| B3 | "records every non-zero %cr2" | Fixed: "It counts every non-zero `%cr2` it gets and records up to 32 distinct values." |
| B4 | "any count above 0 shows the leak" | Fixed: "In the two-guest test, a return that carries the marker of the other guest shows the leak. In the dom0 test, a value inside the mappings that `dom0-victim` prints, or in the dom0 kernel range, shows it." |
| B5 | AMD default and "fully supported" unsourced | Fixed: linked to `docs/misc/xen-command-line.pandoc` lines 1259-1268 at stable-4.22 `0de4c39a865c` (GitHub mirror, checked 200). |
| N1 | Attacker sentence twice | Fixed: the grounds start "The guest needs no privileges, only one vCPU, its own LDT and the iret hypercall." |
| N2 | "By the code" for other event data | Fixed: the opening says the tests showed page-fault addresses only; the other kinds are in "What goes wrong", sourced from the comment on `struct fred_info` (linked, lines 103-113). |
| N3 | "its own target" undefined | Fixed: "Normally a stub domain can reach only the HVM qube it serves." |
| N4 | "today's head" | Fixed: commit 217b999d4264; the tested commit 3ddf525d3708 and where it is recorded are stated. |
| N5 | Comment sentence | Fixed: "The four assignments after the copy follow that direction, but the event-data line copies the other way", with the source linked. |
| N6 | Second-set sentence | Fixed: "The second set rebuilt Xen and the XTF tests itself but reused the dom0 kernel and tools of the first. It also built staging and added the dom0 test." |
| N7 | KSM assurance | Fixed: only "The emulation host had KSM on." |
| N8 | Folds as excerpts, timestamps, links | Fixed: each fold links its full log, says it is an excerpt, keeps the original timestamps and marks skipped lines. |
| N9 | "Seven runs ... back no claim" | Fixed: "Seven runs of the second set are left out of the results", split into five and two (Neon B6). |
| N10 | "Run each arm in under two minutes" | Fixed: "Each run took under two minutes here." |
| N11 | Link the file index | Fixed. |
| Choice | Keep check, workaround, table, emulator limit; fold the rest | Taken. |

## Gemini 4 Neon

| # | Point | Outcome |
|---|---|---|
| B1 | `build/xen-4.22.0.config` missing | Fixed: copied from the first set's records (the R4.4 hypervisor package configuration, 192 lines, CONFIG_PV=y); step 2 says the first set started from the qubes-vmm-xen configuration with olddefconfig. |
| B2 | Unbacked claim about Qubes systems without FRED | Fixed: removed. |
| B3 | "did all of this in both sets" | Fixed as in Astra B1. |
| B4 | Probe hash pointer | Fixed: "Each `meta.txt` of those runs records the hash of the rebuilt dom0 image, which contains the rebuilt probe." |
| B5 | Stripped timestamps, unmarked splices, inconsistent banners | Fixed: folds generated from the logs (see top). |
| B6 | Excluded runs accounting | Fixed: five `dom0v-4.22.0-*` runs (first dom0 program) and two `*-staging-stock-fred1` runs (`Permission denied` from libxl); `dom0v-staging-stock-fred1` "has no end time and is missing from the summary files" (checked: 0 matches in both summary files, no end line in its meta.txt). The run-folder sentence now says "start and end times for runs that finished". |
| B7 | "Am I affected?" overbroad; root | Fixed: `sudo xl dmesg ...`; "If your Xen is one of the affected versions in the table and prints ...". |
| B8 | Steps 2, 3 and 5 don't run as written | Fixed: `mkdir -p arms xtf xdom`; copy into the tests directory of the XTF checkout; where the binaries land; copy `/root/xdom-bundle.tgz` here and unpack it, then pass `xdom-bundle`. |
| N1 | "today's head"; staging commit and package version recorded where | Fixed: staging logs show only "4.23-unstable" and the commit comes from the build record of the second set (said so); the package version appears in the logs' build string as `mockbuild` of Dec 8 and in the hash files. |
| N2 | Stub-domain target; "therefore" | Fixed (Astra N3); "therefore" removed. |
| N3 | "Not run" cell incomplete | Fixed: "real FRED hardware, FRED on AMD (emulated or real), an installed Qubes OS system with FRED". |
| N4 | Scrubbing note incomplete | Fixed: host names, boot IDs and working-directory paths in metadata, configurations and scripts; run labels renamed to XDOM and DOM0V in serial logs and scripts; nothing else. |
| N5 | Precision on lines 5, 11, 56, 67, 69, 73 | Fixed: event-data kinds sourced to the `struct fred_info` comment; 4.21 line 2576 and backport 6ad825078ee9 in the table; the probe's 32-value cap; 409 stock and 206 swapped back labelled; R4.4 counts per set with the extra value 0x22f59000; "the one-vCPU and two-vCPU tests"; "both variants of pv-iopl pass, and so does xsa-296 on two vCPUs". |
| N6 | W12 possessives | Fixed: "the Xen documentation", "one line of Xen", "the XTF example ...", "grub-mkrescue from GRUB", run-folder sentence without two possessives. |
| N7 | W11 identifier density | Fixed where the words carry the meaning (event-data kinds in words, step 3, the fix check); the table cell keeps the function and file names readers search for. |
| N8 | S4 tense, dense grounds paragraph, semicolon in table | Fixed: present tense; the grounds are two paragraphs; the table cell has no semicolon. |

## Gemini 4 Carbon

Failed with gateway errors after 148 s. Not counted.

## Checks on the revised README

style-check --kind issue --sec: 0 failures, 1 warning (S6 on the one-line model disclosure). render_md.py --check: 0 errors, 0 warnings. External links: 4 of 4 answer 200.
