# RESPONSES, council EXP-U56-F01-WRITER-README round 4 (prose)

Valid critiques: GPT 6.3 Astra (3 blocking), Gemini 4 Neon (4 blocking), Gemini 4 Carbon (0 blocking, "ready after the non-blocking changes"). Round 4 is the last regular round; the revised page (sha256 63c41650378d45302e7f0ad55bf096c18bb7b0c561f56f1936479fd84551fde0) goes to the one arbiter round. The main table and the folds now use the second set, which has all four tests on all four builds; the first set is described in prose.

## GPT 6.3 Astra

| # | Point | Outcome |
|---|---|---|
| B1 | "The guest needs no privileges" | Fixed: "The attacker needs one vCPU, its own LDT and the iret hypercall, and no privileges in Xen." |
| B2 | AMD default reads as release-wide | Fixed: "In Xen 4.22, FRED is on by default on AMD CPUs that have it ... In 4.21 it is off by default." |
| B3 | "the FRED arms differ only in one line" | Fixed: "the three Xen 4.22.0 builds used for the comparison differ only in that assignment. So that line decides the result." |
| N1 | Repeated limitation | Fixed: "The tests showed page-fault addresses only" removed from the grounds; "Only page-fault addresses were observed" stays in "What goes wrong". |
| N2 | Move the affected-code row | Rejected: the scope table is what a reader checks first against the installed version, and the affected-code row gives the versions; it stays with "Run on" and "Not run". |
| N3 | "should cover every reader" | Fixed: replaced by the code fact "In the code, `entry_from_pv()` is reached only through `entry_FRED_R3`: after a hardware event from ring 3, which writes the slot itself, or after this redirect." |
| N4 | "It also built staging" | Fixed: "The second set also included a staging build and the dom0 test." |
| N5 | Fold the secondary counts | Rejected: they back the staging and R4.4 claims made at the top of the page; four short paragraphs stay visible. |
| N6 | Past tense for the R4.4 fred=0 result | Fixed. |
| N7 | Heading name | Fixed: "Run records, image hashes and exclusions". |
| N8 | One name for the rerun | Fixed: "the dom0 rerun" in prose; directory names unchanged in links. |
| N9 | Repeated hash pointer | Fixed: removed from "Reproduce". |
| N10 | Model line | Kept. |

## Gemini 4 Neon

| # | Point | Outcome |
|---|---|---|
| B1 | "It rewrites the guest frame so that the fault reaches the guest" misstates the handler | Fixed: "The function rewrites the guest frame and hands the fault on as if the guest had taken it. The handler for guest faults then either maps the LDT page and retries the return, or reflects the fault to the guest." |
| B2 | Stub domains: device-model compromise is not kernel control | Fixed (also in the mail): "With control of the kernel of a PV qube or of a stub domain, an attacker could receive ... From an HVM qube, that first needs an escape from the device model into its stub domain and control of the stub domain kernel." |
| B3 | Fix-completeness conclusion | Fixed as in Astra N3. |
| B4 | Arm names differ between scripts | Fixed: "`candidate` in place of `stock` in steps 4 and 5, and `4.22.0-candidate` in step 6." |
| N1 | Restrict to reflected faults; event data vs event; ring 3 | Fixed: "Each faulting return that Xen reflects to the guest hands it stale event data. The data comes from the last ring-3 entry into Xen by a PV vCPU on that physical CPU, and 64-bit PV kernels run in ring 3 too." |
| N2 | Pin the stable branches; source-only versions | Fixed: stable-4.22 at 0de4c39a865c, stable-4.21 at ae2d74419311; "4.22.1 and the 4.21 releases were checked by reading the code only". |
| N3 | Title names only 4.22 | Rejected: Gemini 4 Carbon notes that the 4.22 focus, where FRED is on by default and supported, with 4.21 in the scope table, is the trade-off the project uses (SECURITY-WRITING.md sections 1 and 3). |
| N4 | Tense for recorded runs | Fixed: past tense for runs, present for behaviour. |
| N5 | Pronoun and subject in the dom0 test item | Fixed: "`dom0-victim` keeps faulting ..."; "The probe `pv-fred-leak-probe` runs in one unprivileged PV guest with one vCPU. It makes the same read-only LDT return 250,000 times ...". |
| N6 | "It is an address ..." and the pseudo-cleft | Fixed: "The value is an address of another domain when ..."; "So that line decides the result." |
| N7 | Unmapped page qualifier; where fred=0 ran | Fixed: "A return to an LDT code segment whose page Xen hasn't mapped yet faults even when the LDT is valid"; "All tests, including the runs with fred=0, ran in Bochs". |
| N8 | Earlier probe in the excluded runs | Fixed: "used a first version of the dom0 program and an earlier probe with 40,000 returns". |
| N9 | Step 3 name, placeholder, regressions, files table | Fixed: `tests/dom0-victim`; `$XTF` placeholder; regression tests point to `verification/scripts/run_all_matrix.sh`; the logs row names `xdom-stock-fred1-published-steps/`. |
| N10 | Heavy subjects, three identifiers | Fixed in the sentences named (fronted "With control of ...", "Some names were replaced ...", "the run labels `XDOM` and `DOM0V` replace ...", staging sentence split). |

## Gemini 4 Carbon

| # | Point | Outcome |
|---|---|---|
| N1 | Qubes defaults, stub-domain boundary, which package has the bug | Fixed: "Its qubes run in PVH or HVM mode unless a user switches one to PV"; the "can reach only the HVM qube" sentence is gone; "The emulator showed the leak with the R4.4 development hypervisor, with the R4.4 dom0 kernel as the victim." |
| N2 | PV-only slot in the grounds; event data vs event | Fixed as in Neon N1. |
| N3 | "the faulty line swapped" undefined at first use | Fixed: "With the copy direction reversed in a test-only build, or with `fred=0`, the guest received none." |
| N4 | Two staging commits | Fixed: the table says "read at 217b999d4264 and run at 3ddf525d3708, which has the same function". |
| N5 | Empty `xl dmesg` output | Fixed: "No output means a Xen older than 4.21, such as 4.19 in Qubes OS R4.3, or a boot log that has left the buffer. In that case `xl info \| grep xen_version` shows the version." (checked: the "Using FRED/IDT event delivery" printk exists from RELEASE-4.21.0, not in 4.19 or 4.20). |
| N6 | Frame terms | Fixed: `regs` is the fault frame and `gregs` the guest frame, bound once; "fault frame" and "guest frame" used throughout. |
| N7 | One primary set in the main text | Fixed: second set in the table and folds, first set in prose. |
| N8 | Arm names; work-directory claim | Fixed as in Neon B4; "The scripts in `scripts/` use it as their work directory, and the dom0 script needs it on its line 3 (step 6)." |
| N9 | D0 subjects and dangling phrases | Fixed: "Reading the code suggests the same path on AMD"; heavy subjects shortened as in Neon N10. |

## Checks

style-check --kind issue --sec: 0 failures, 3 warnings (W11 in step 3 and in the fix check, which name what the reader types; S6 on the one-line model disclosure). render_md.py --check: 0 errors, 0 warnings. Folds generated from the second-set logs, 0 blank lines inside them.
