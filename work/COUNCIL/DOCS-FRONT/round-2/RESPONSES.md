# DOCS-FRONT round 2: responses

The round-2 artifact had drafts by Claude Fable 5.2 (14 Dec) with edits by Claude Fable 5.1 and Claude Opus 5.5 (15 Dec). Claude Opus 5.5 wrote these responses and the fixes: the seventh session (15 Dec 13:20Z to 14:31Z) applied most of them, and the eighth session (from 14:36Z) checked each one, fixed the rest and wrote this file.

Valid critiques: `openai/gpt-6.3-astra` (blocks submission, 8 blocking points) and `ai-gateway/gemini/gemini-4-neon` (blocks submission, 6 blocking points). Not done: `anthropic/claude-fable-5-2` (an 80-byte partial answer with no sections or verdict) and `ai-gateway/gemini/gemini-4-carbon` (no answer file). Neither counts as a review.

Diff size, `git diff --shortstat` against base `32f9e19e`: round-2 input `3 files changed, 1154 insertions(+), 184 deletions(-)`, round-3 input the same. The fixes changed text inside existing lines and added no line.

Sources for the facts changed in this round: issue and PR states from `docs/submissions.md` (refresh of 15 Dec 12:53 UTC, tracker commit `111b0fc5`) and the GitHub snapshot (`INDEX.json` taken 15 Dec 14:13 UTC); package states from the R4.3 dom0 listings on `yum.qubes-os.org`, read 15 Dec 15:13 UTC; bulletins from `QubesOS/qubes-secpack` `main` at `030c4f22` ("QSB-130: sign", 15 Dec 14:19:44 UTC); report counts from the advisory folders at tracker `9f1cb76a`.

## GPT 6.3 Astra, blocking

1. Package statement in the section 1 intro and the package record. Fixed. The intro says each trace lists the packages it ran with, that most traces of 4 to 10 December ran before the lab installed the newer `security-testing` packages, and links the package record. The record names every exception from the trace headers: Traces 42 and 43 ran the signed `qubes-guid` 4.3.20 binary from a temporary directory (not installed), Trace 44 ran the signed `qubes-db` 4.3.4 binaries the same way, Traces 52 and 54 to 56 had `xen-hypervisor-4.19.6-7.fc41` installed (52 and 54 also `qubes-gui-daemon-4.3.20-1.fc41`), and the bare-metal Traces 57 to 65 had both. "The one exception" is gone.
2. "Section 1 needs three things". Fixed. The section 2 intro gives the three criteria to folder `01` and says the placement reviews kept some reports that meet all three in folder `02`, linking the precedent mapping. The advisory index calls folder `02` the reports that don't meet the criteria of folder `01`, says this placement is the bar of this repository and not an assessment by Qubes, and names QSB-127 and `04-MEDIUM` in the folder table and in the folder section.
3. Advisories 37 and 45 share one evidence limit. Fixed. The precedent row gives Advisory 37 its own limit (booted proof on `xen.git` `staging` in QEMU with Intel VT-d, Trace 48; no run on a live Qubes dom0; needs a compromised stubdomain) and keeps "never triggered on a running hypervisor" for `0013` only.
4. "Lab-assisted" without the assistance. Fixed. Ranks 4 and 9: a test program replaced the qube's GUI agent, `qubes-guid` was started by hand, and the 4.3.20 binary ran from a temporary directory without being installed. Rank 11: the dom0 QubesDB daemon was restarted by hand for each run. Advisory 47: a test script in dom0 set the two root-window properties, and Trace 39 used a "before" binary that already carried earlier patches. The rank 9 workaround cell separates Trace 43 (the 4.3.20 binary) from Trace 52 (installed 4.3.20, started normally).
5. Row limits. Fixed. Workaround §18.1 now says "not for PCI or Windows qubes" and the row says there is no run-time workaround for PCI or Windows qubes. The QEMU row gives the round-2 test results (`12/12` EHCI, `24/26` IDE, `5/5` HDA, `174/174` upstream) apart from "Code review: `18/18` PASS". The Windows row names the upstream `xenvbd` commits `4c4192bc` and `21196dd5`. The Arch row names the two RPM builds and their repositories. The Wyng row names `09alpha` at `f2cf5bd566` and `wyng-util-qubes` `09beta` and `10alpha`. The Devuan row names `waterfish/allinone` `0.0.1` to `R4.3-0.0.7` and `devuan-qports`.
6. Withdrawn items and dropped links. Fixed: "23 repositories are clean, counting `apparmor-profile-torbrowser`, whose patch was withdrawn"; the `qubes-tunnel` row says one cosmetic patch was withdrawn; the Devuan row names the withdrawn `qubes-iptables` IPv6 check; rank 11 links the restore note of 9 December (the anchor passes `render_md.py --check`). Rejected in part: the duplicate PR `qubes-vmm-xen#228` stays in the rank 1 row instead of a dated history. The base row carried it, Gemini 4 Neon asked for it to be restored there, and the round-1 rule keeps a fact where the base had it.
7. "All 73 advisories". Fixed. The README now says "In the recorded runs" and adds that Traces 46 and 47 of 9 and 10 December covered the 73 advisories of that time, not the reports added since, with the harness and disassembly limits beside it. The advisory index says the 73 are the 66 older reports in folders `01` to `03` plus the 7 retracted pages, and that the 10 newer reports (`05-HIGH` and Advisories 57 to 65) have no such check. Recounted on 15 Dec: 66 active reports link a PC-control check, 10 don't, and all 7 retracted pages do.
8. Disclosure lines. Fixed. The line names only models that returned a substantive review: GPT 6.3 Astra (rounds 1 and 2), Claude Opus 5.5 (round 1) and Gemini 4 Neon (round 2). The writers are Claude Fable 5.2 and Claude Fable 5.1, with edits by Claude Opus 5.5. It is checked again against the round-3 record before delivery.

## GPT 6.3 Astra, non-blocking

1. Lead. Fixed. The lead says what the repository is, that section 1 ranks eleven effects reproduced on a running system, which three Qubes fixed in bulletins, and that the `qubes-db` fix for rank 11 is in `current-testing`. The repeated ranking sentence is gone, and the repository counts stay below the tables.
2. Status placement on phones. Fixed in part. The status phrase is first and bold in each right-hand cell. It is not repeated beside the title, which would state it twice in every row.
3. Section 1a. Fixed. The introductory line is gone. Step 2 says where each update goes, then the restarts and the Anti Evil Maid reseal. Step 3 verifies. The console block stays.
4. Terms. Fixed: "labeled", no "Separately", "interface qube" in prose, and "Not tested in a running qube." in four rows.
5. Trace 54 mapping. Fixed: each trace in the row names its item.
6. Trace 57 and "Five of them". Fixed.
7. SECURITY.md overstatement. Fixed: "This audit publishes its verified findings, traces, patches and retractions here" and "After that, the audit cannot keep any finding confidential". The crash warning sits beside the reproducer link.
8. SECURITY.md status table. Fixed in part. The dated table stays, because it gives the state of the pull requests the base text named, under the header "Some pull requests of that inventory", followed by a link to the submissions page for every item.

## Gemini 4 Neon, blocking

1. The section 1 inclusion rule. Fixed, as Astra 2.
2. The pronoun in "Five of them". Fixed. The sentence names Advisories `32` to `36`, and round 3 also splits the sentence before it, so no pronoun links the two.
3. Counts. Fixed: (1) as Astra 7; (2) the lead limits "eleven" to section 1 and keeps the `qubes-db` update of rank 11 apart from the bulletins; (3) Trace 57 is in the folder `01` evidence line; (4) SECURITY.md says Traces 26 to 66, of which 57 to 66 ran on bare metal.
4. Dropped limits and links. Fixed: (1) no run-time workaround for PCI or Windows qubes; (2) read and write access, and the `xenvbd` commits; (3) the `v4l2loopback` `usercopy` kernel BUG and the multi-segment PCIe read without `permissive`; (4) "(read from the script)"; (5) `#228`, the `#227` quote with marmarek's attribution ("we will apply the official patch when available"), the restore note, XSA-547, and why `qubes-linux-kernel#1427` was closed unmerged.
5. Scope statements. Fixed: (1) all four bulletins say all supported releases are affected, and `xen-hypervisor` is in the check and verify steps; (2) the table header is "Some pull requests of that inventory"; (3) the fold no longer says "the one exception"; (4) the sources are listed above. Reading them again on 15 Dec changed three statements. The fixed Xen `4.19.6-7` is now in R4.3 `current`, while the fixed kernels (`6.18.66-2`, `7.3.7-2`) and GUI daemon `4.3.20` are only in `security-testing`, and `qubes-db` `4.3.4` is only in `current-testing`. QSB-130 came out on 15 Dec and covers XSA-537 and XSA-538, which no report in the tracker describes (searched for both numbers, `add_to_physmap` and `relocate_memory`), so the "no bulletin after QSB-129" sentences now name QSB-130, and the count of four bulletins for issues described here stays.
6. D0 style. Fixed: "Separately" (2), "GuiVM" in prose, "Qubes VMs", "labelled" (3), the en dash and the Unicode ellipsis.

## Gemini 4 Neon, non-blocking

1. Possessives. Fixed: "the qube's color", "the qube's colored icon", "the guest's packets", "the maintainer's open PR", "the maintainer's answer", "the grantor's page", "this repository's `s5b` patch", and "the bar of this repository, not an assessment by Qubes".
2. Density. Fixed in part. The long-sentence warnings of `style-check` are fixed (SECURITY.md line 30, advisory index lines 42 and 58), and the light-verb phrases are replaced. The remaining identifier-dense lines list package versions, patch files, audited components or issue numbers that a reader searches for, and most of them are inside folds. They stay.
3. The `08-MEDIUM` row and the check dates. Fixed.
4. `P4-01`, link styles and `new-w-24`. Fixed, and round 3 also removes `P4-01` and `P4-02` from the review fold. The Gizooyx issue link now reads `qubes-os-helper#1`, with the owner named in the row text as `Gizooyx/qubes-os-helper`, because the owner/repo link text made the section 2 table scroll sideways on a 390 px phone.
5. Status emphasis. Fixed (bold).
6. Models line and `docs/aws-qubes-lab.md`. The models line is as in Astra 8. The `style-check` FAIL on the file name `docs/aws-qubes-lab.md`, which the base had too, is fixed by linking the `docs/` folder, which lists that page, instead of the file. The file is not renamed.

## Changes in round 3 that no critic asked for

- The section 2 table overflowed a 390 px phone by 5 px. It fits after the Gizooyx link change above and "and" instead of a comma after `qubes-builderv2#273`.
- The lab-page link (the `style-check` FAIL above).
- QSB-130 and the repository states (Neon 5 above).
- The precedent-mapping lead now names QSB-126, so it agrees with the four bulletins of section 1a.
