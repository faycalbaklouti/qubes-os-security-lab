# Round 2 (prose) responses, FINDINGS-EXP-U38

Author of the revision: Claude Opus 5.5 (`anthropic/claude-opus-5-5`), running as the refusal fallback after Claude Fable 5.1 declined the turn; the writer gate also lists Opus 5.5 as the writer that answers. Pages written on 14 December by Claude Fable 5.2 and Claude Opus 5.5; Claude Fable 5.1 changed one date in the advisory on 15 December.

Outcome codes: A = accepted and fixed in the page, P = partly accepted (what was not taken and why), R = rejected with reason and evidence.

New evidence since round 2 (15 December 2026, bare metal, KSM off, stock packages with `rpm -V` clean):
- `qvm-template list` and `qvm-template info` with a throwaway qube as UpdateVM for each call (`--updatevm`): all four test descriptions printed as text, every call exit 0, global UpdateVM unchanged, qube removed. Script and log in `proofs/QubesOS__qubes-manager__rich-text-image-decoding/bare-metal/qvm-template-cli-check.sh` and `qvm-template-cli.log`.
- Package queries on both bare-metal dom0s: `qubes-manager` requires `python3-pyqt6`, which requires `libQt6Svg.so.6` and `libQt6Pdf.so.6`; `qt6-qtsvg` and `qt6-qtpdf` provide them and own both image plugins. Logs `package-dependencies-host-a.log`, `package-dependencies-host-b.log` in the same folder.
- Installer: the default `qubes` group in `comps/comps-dom0.xml` (qubes-qubes-release, release4.3 at ed67a9f) lists `qubes-manager` as mandatory.
- `qubes-manager-4.3.25-1` is the newest package in the R4.3 `current` repository (yum.qubes-os.org, 15 December 2026).

Size: the six pages went from 9107 to 10471 words. All of the growth is facts the critics asked for (the command-line run, the dependency evidence, the mode table, the lvm2 correction, the CVE-count qualifiers, the test-build description, the P09 and P14 details).

## openai_gpt-6.3-astra

| # | Point | Outcome |
|---|---|---|
| B1 | Pango proof lead, title and U38-02 claim more than ran | A. Title "Pango 1.56.3 in dom0 aborts on one markup span (shown in a GTK label and in zenity)". Lead: where it aborted (GTK label in a container, zenity on bare metal) and "Neither Qubes place was run end to end with this text, and only a crash was shown." Same distinction in the U38-02 row and the lead of the audit notes. |
| B2 | "Covered by #11384 and its fix, PR 366", "Both places are already reported" | A. The U38-02 row splits the places: device names are qubes-issues#11384 and PR 366; the file-copy box is finding 03 of the tracker note (linked), not reported upstream. The sentence that the fixes remove the crash is replaced by what was shown: zenity with `--no-markup` didn't abort, and PR 366 shows names as plain text but was not tested with this span (audit notes and Pango proof). |
| B3 | "no unfixed CVE that a qube can reach", "Two of them carry the findings" | P. The intro now says P10 carries U38-01, P08 and P17 carry U38-02, the P11 restore error text belongs to U38-01, and "no further demonstrated security impact"; it names the denial-of-service, opt-in and unassessed records and points to the counts. P09 separates the signature check (CVE-2026-2625 and two undescribed rpm-sequoia records) from parsing after the check; P14 names CVE-2026-35189 and CVE-2026-7383. Not taken: removing the path count. Gemini B1 asked to keep it and explain the 18 rows, and the count matches `classification.tsv`. |
| B4 | 1799 records vs 1777 IDs; "the other 27 have none"; CPython and glibc subsets | A. "1799 rows, one per package and CVE, with 1777 distinct CVE IDs" on the audit notes and the data README; "no rows for the other 27, which doesn't show that they have no CVEs", with a pointer to the `basis` column. P07: "The 75 unfixed CPython rows and the 41 unfixed glibc rows ... The other rows of both packages are fixed or not affected." Data README: "75 of its 81 CPython rows". |
| B5 | "a default install" as precondition; "Every dom0 with qubes-manager has the PDF plugin" | A. Precondition: "normal use ... No setting has to change from the defaults." Lead: "The default configuration of Qubes OS 4.3.2 is affected." The universal sentence is replaced by the package dependencies shown on both bare-metal dom0s (new logs) and the installer's mandatory package; "Both bare-metal dom0s checked had them." The local check stays. |
| B6 | "decodes nothing", "can't send control sequences" untested | A. Tested now: `list` and `info` on bare metal with the test entries (new script and log); the page says `install` was not run. The filter sentence states what qrexec does (bytes outside printable ASCII become `_`, except tab, newline, carriage return, backspace and bell) and that it rests on reading the code. The placeholder line: "Replace `<template>` with a name from the list, without the angle brackets." |
| N1 | Notice wording and order | A. "What to do" follows the lead; the notice and the older verdict come after it. Notice: "This is an independent advisory, not an official Qubes Security Bulletin." It still says why the page is in folder 02 (round-1 decision). |
| N2 | Crash and memory corruption sentence | A. "The tool crashed on bare metal, and the log doesn't show why. In a container with the same Qt SVG build, the CVE-2025-10729 input made Qt SVG write into freed memory. Nobody tested whether either bug can lead to code execution." |
| N3 | "No fixed package exists yet" twice; caption | A. Once, dated, under "Am I affected?". Caption: "The same entry with a test build that escapes the text. The test build is not the fix." |
| N4 | Audit lead; IDs in prose | P. The lead opens with the finding and qualifies the Pango result. The IDs stay in the findings table and in a few cross-references, because the brief asks for a table of every finding and other pages cite them. |
| N5 | Review-process narration | A. "Verification changed three things"; item 3 now says what was confirmed and where. Data README: "Verification corrected four rows." The corrections section stays, because the brief requires the pages to say where verification corrected the finder. |
| N6 | "one real qvm-template call"; machine labels | A. "two machine-readable `qvm-template` queries", one per run, on the audit notes and in the proof. "What was audited" names the inventoried systems (machine 1 and the KVM install) and machine 2 for the window and zenity tests. |
| N7 | Inventory proof lead; original counts | A. The lead gives the counts (893, 82, 55, 1799 rows) and links the findings and the corrections. Both count tables are labeled "as published, before the corrections". |
| N8 | `out/SHA256SUMS` coverage | A. "Checked from `container-run/`, it matches the 22 logs of `run_tests.sh`. The PDF log came from a separate command and is listed only in the `SHA256SUMS` of this folder." |
| N9 | Pango "Not tested" vs a test that ran | A. The CVE-2026-147322 regression test is a row of the result table with its two logs. "Not tested" keeps only whether markup can produce the attribute range it needs. The unsaved-input and cut-output limits stay right after the results. |
| N10 | Test-build sentences | P. Rewritten, but not to "escaping the description alone": the test build applied a six-file patch (Gemini B3). The paragraph says what the build is and that the proposed fix is a different commit with its own proof. |
| N11 | "The harmless route"; test system | A. "Use a test system for these steps, not the dom0 you work in." The first route is described by what it shows. The failed restore attempt and the missing driver script stay explicit. |
| N12 | Firmware proof lead | A. Title "Refuted claim: firmware updates in dom0 reach two unfixed OpenSSL PKCS#7 bugs"; the lead states the result first. |
| N13 | Models lines | A. Text models from the record (Fable 5.2 and Opus 5.5; Fable 5.1 on the advisory, whose date it changed), "command-line check by Claude Opus 5.5", the test build on every page that reports it, and the review models of rounds 1 to 3. |

## ai-gateway_gemini_gemini-4-neon

| # | Point | Outcome |
|---|---|---|
| B1 | Paths intro against its own table and the CVE counts | A. "The table has 18 rows, because window titles are split into the default ASCII case and the opt-in UTF-8 case." Paths per finding and the P11 note as in GPT B3. The clean statement is narrowed to "no further demonstrated security impact", and the unfixed records that stop at a denial of service, need an opt-in setup or were not assessed are pointed to. |
| B2 | lvm2: a retracted fix cited as closing CVE-2026-19617 | P. P13 and the LVM sentence now say that stock LVM installs keep the devices file, that the row names file-reflink and Btrfs pools without that file, and that U2 retracted its lvm finding as a lab artifact and its patch didn't build (coverage page). The data README has a paragraph on the stale row. Not taken: stating as fact that the CVE applies only to non-default layouts; which installs lack the file was not rechecked, and the page says so. |
| B3 | Test build described as a one-line change | A. The proof says the build is tag v4.3.25-1 with the early six-file escaping patch from verification: the description through `html.escape()`, and other qube text in the Template Manager and in the backup and restore windows. The advisory caption says "a test build that escapes the text". |
| B4 | `cve6210` mode missing from the window steps | A. Step 2 points to a table of the four modes (`svg`, `pdf`, `cve6210`, no file) with the result for the official package and for a fixed build. The advisory's check names the four entries and the crash. Both pages say to use a test system. |
| B5 | Self-check implies both plugins; issue repository | A. "If the second command lists `libqsvg.so`, dom0 can decode SVG from a description. `libqpdf.so` does the same for PDF." Both plugins come with `qubes-manager` (package queries). Fix state: "no issue in `QubesOS/qubes-issues` and no pull request in `QubesOS/qubes-manager` covered it." |
| B6 | Names table count, `build-host`; `upstream-sources/` overclaim | A. "with these names replaced", `build-host` removed from the Template Manager table (`host-a` added for the new logs) and added to the data README's names table. The audit notes point the PDFium build options to the two excerpts in `upstream-sources/`, the Markdown row to code reading, and the ICNS plugin to `image-plugins-bare-metal.txt`. |
| N1 | Cleft; bare metal vs Valgrind | P. Fixed as GPT N2. Not taken: calling CVE-2026-6210 a heap overflow on the advisory. The proof's "Not tested" already says that the log doesn't show that the crash is the heap overflow the CVE describes. |
| N2 | Light verb | A. "The proof of the fix checks the backup and restore windows the same way." |
| N3 | Bare "It" | A. Advisory caption, proof test-build paragraph and firmware lead rewritten with the noun repeated. |
| N4 | Heavy subjects, elliptical "were", "a letter spacing" | A. Notice ("The advisory is in this folder because ..."), Proof section, audit limits ("Nobody tested ...", "The backup and restore windows were tested on a running system only by the test of the fix"), proof lead ("The fix has its own proof, which also shows ..."), Pango lead ("a `letter_spacing` attribute"). |
| N5 | British spellings; State column | A. license, center, labeled; a scan of the six pages finds no British spellings. The State cells are all lowercase fragments. |
| N6 | Precision gaps | A. Checksum coverage, the `qt_pdf_tests.py` command, "the released libvirt packages, version 10.5.0-3.fc41", the `cvedata/` path note, machine labels on the audit notes, and `live-benign.log` with `live_benign_dom0.py` described in the proof. |
| N7 | Models consistency; S6 note | A. The test build is on the audit notes' Models line. The S6 warning on the one-sentence disclosure line is explained in NOTES.md. |

## anthropic_claude-opus-5-5

| # | Point | Outcome |
|---|---|---|
| B1 | OpenSSL title reads as the opposite | A. "# Refuted claim: firmware updates in dom0 reach two unfixed OpenSSL PKCS#7 bugs" (the second wording offered), and the lead's first sentence is the result. |
| N1 | Issues are off in qubes-manager | A. As Gemini B5. |
| N2 | "passes the description on unchecked" vs the filter | A. "passes the description on without checking its content"; the byte filter is described in "What to do" and in the proof. |
| N3 | Crash cause | A. As GPT N2. |
| N4 | Qt SVG not traced to a dependency | A. It is now: `python3-pyqt6` requires `libQt6Svg.so.6` too, shown on both bare-metal dom0s. The suggested caveat for a dom0 without `qt6-qtsvg` is no longer needed; the check names each plugin separately. |
| N5 | "the same line" | A. "The upstream `main` branch, at `55a87fe7`, appends the description the same way." |
| N6 | "This page replaces an earlier verdict." | A. "... call this text handling formatting without demonstrated harm. That verdict, from 12 December 2026, no longer holds." |
| N7 | Notice wording | P. "The issue is inside the Qubes threat model. The advisory is in this folder because one of the two independent reviews needed for the threat-model folder is still missing." Without "only": the folder-01 bar also asks for a realistic exploit, which this page doesn't claim. |
| N8 | Possessive avoidance | P. Used where W12 allows ("the UpdateVM's reply", "the tool's signature check"). On program names (Qt, Qube Manager) W12 forbids `'s`, so those were rephrased instead ("the Qt image plugins", "the backup and restore windows in Qube Manager"). |
| N9 | licence | A. |
| N10 | Wrong machine for the OpenSSL log | A. The environment section now cites the package queries of machine 1 and machine 2 by name; the OpenSSL log is no longer used there. |
| N11 | U22 not public | A. "Basis: reading, and a fuzzing run of the GUI daemon that is not published yet." |
| N12 | "gain a crash" | A. "An unfixed Pango bug adds a crash to two known markup bugs: Pango aborted in a GTK label in a container, and in zenity on bare metal." |
| N13 | Pango lead overstates | A. As GPT B1. |
| N14 | "taking different code" | A. "the two commands take different code paths". |
| N15 | How to copy into dom0 | A. Link to "Copying to dom0" in the Qubes OS documentation, with its warning. |
| N16 | Models lines | A. As GPT N13. |

## Checks after the revision

- style-check `--kind issue` on the six pages: 0 failures; one WARN each, S6 on the one-sentence `Models used:` line (the required disclosure form).
- `render_md.py --check` on the six pages: 0 errors, 0 warnings. The advisory and the Template Manager proof were rendered at desktop and phone widths and looked at.
- Tracker `check_index.py`: PASS. Scrub scan of the five new files: no lab host, qube or path names. `SHA256SUMS` of the Template Manager folder regenerated (33 entries, all verify).
