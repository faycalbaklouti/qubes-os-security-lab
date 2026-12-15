# EXP-U38: dom0's Fedora 41 base, which third-party packages see qube data, and which fixes they lack

dom0 in Qubes OS 4.3.2 runs Fedora 41, which stopped receiving updates on 15 December 2025. For most third-party code that handles qube data that does not matter: it gets only checked, simple data, or authenticated data. One path is open. The Qubes Template Manager shows the template description from the UpdateVM as Qt rich text, so a compromised UpdateVM can make dom0 decode its own SVG and PDF images with Qt SVG 6.8.3 and Qt PDF 6.8.3 (PDFium). Both carry published, unfixed memory-safety bugs. In the nested lab, Qt's own public regression input for CVE-2026-6210 crashed the dom0 process that renders the description (SIGSEGV), sent through the real `qvm-template` transport from a qube.

A one-line fix for the caller already exists in our tracker (advisory 36) and was never sent, because it then showed "formatting but no demonstrated harm". This lane supplies the harm.

## Findings

| ID | Proposed tag | What | Boundary | Default? | Evidence tier | Result |
|---|---|---|---|---|---|---|
| EXP-U38-01 | `sec:mid` (judge decides) | Template Manager hands UpdateVM-controlled HTML to Qt; `data:` images reach Qt SVG 6.8.3 and PDFium (Chromium patch level 134.0.6998.89) | UpdateVM to dom0 | yes; user opens Template Manager and clicks the template | live nested dom0 + container with dom0 builds + source comparison | live: upstream CVE-2026-6210 input, SIGSEGV of the rendering process; container: valgrind use-after-free (CVE-2025-10729); PDFium: pre-fix code of 5 CVEs present |
| EXP-U38-02 | none (duplicate) | dom0 Pango 1.56.3 CVE-2026-147323 makes the known device-name and file-copy markup bugs a crash | qube to dom0 | yes | container with dom0 builds | stack smashing abort; duplicate of [QubesOS/qubes-issues#11384](https://github.com/QubesOS/qubes-issues/issues/11384), [QubesOS/qubes-desktop-linux-manager#366](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366) and tracker Finding 03 |
| EXP-U38-03 | none (tracker-only) | the EOL base itself; unfixed code that qubes cannot reach (X server 21.1.23 without 21.1.24-21.1.26, GLib, OpenSSL) | none crossed | yes | package metadata and reading | context; [QubesOS/qubes-issues#1919](https://github.com/QubesOS/qubes-issues/issues/1919) tracks the dom0 base OS |

## The four deliverables the brief asked for

1. Package list with hashes: `inventory/` (bare-metal perf3bm and the aws4 nested dom0, both R4.3.2; `rpm-qa` with SHA-256, signers, repositories, host differences). Fedora 41 status and the 25 Fedora packages Qubes rebuilds: `inventory/fedora41-eol-and-qubes-rebuilds.md`.
2. Classification of all 893 source packages: `classification/classification.md` and `.tsv`, with the 17 data paths in `classification/paths.md`. Class a: 61, class b: 21, authenticated-only (c*): 34, never (c): 736, Qubes-owned: 38, covered by other lanes: 3.
3. CVE table for classes a and b: `cve/cve-table.tsv` (1799 rows, each with evidence) and `cve/cve-table.md`. 1185 are fixed in the installed build, 92 do not affect it, 483 are unfixed but not applicable or not reachable.
4. Reachable and unfixed: `cve/reachable-and-unfixed.md`. Tested and reachable: Qt SVG CVE-2025-10729, CVE-2025-10728, CVE-2026-6210 (Template Manager) and Pango CVE-2026-147323 (known markup bugs). Reachable in principle, untested: 13 rows, all on the Template Manager path (PDFium CVE-2026-2648, 6305, 121113, 4455, 118345; Qt SVG CVE-2026-8168; Qt CVE-2025-5992, CVE-2026-16762, CVE-2026-131915; FreeType CVE-2026-23865, 49919, 95512; brotli CVE-2026-111497). Escaping the description closes all of them at once.

## Proposed actions

- EXP-U38-01: send the existing advisory-36 `qvm_template_gui.py` fix (`finding-01/patch/`, with the `utils.py` helper from the same tracker patch) as its own small qubes-manager PR, after the usual priority, clarity and maintainer-view reviews and an end-to-end before/after run (the live scripts in `evidence/live/` are ready for that). The same tracker patch also covers the backup and restore dialogs, which give a backup-holding qube the same Qt image path.
- EXP-U38-02: nothing new. #366 and the tracker's `--no-markup` patch also close the crash.
- EXP-U38-03: nothing to file. If finding-01 goes out, its text can say that dom0's Qt SVG, Qt PDF and FreeType get no Fedora fixes, so the escaping is the only barrier.
- For the EXP-U3 owner: OpenSSL 3.2.6 in dom0 lacks the PKCS#7 verification fixes CVE-2026-22796 and CVE-2026-45447, which the opt-in `qubes-fwupdmgr` path reaches (not tested).

## Duplicate checks

- EXP-U38-01: tracker advisory 36 has the patch (unsent, `docs/not-sent-accounting-2026-12-12.md` row 36); `docs/submissions.md` has no qubes-manager rich-text PR; anonymous GitHub search of QubesOS/qubes-manager and qubes-issues found no issue or PR about escaping the template description; current upstream `main` and `release4.3` are unfixed; no judge-queue item.
- EXP-U38-02: duplicate of https://github.com/QubesOS/qubes-issues/issues/11384 and https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366, and of tracker `audit/tcb/historical-qsb-gap-components.md` Finding 03.
- Base release: QubesOS/qubes-issues#1919 (open), #1086 and #6982 (closed); #9965 is about the Qubes release EOL widget.

## Evidence and hosts

| Where | What ran | boot_id | KSM |
|---|---|---|---|
| perf3bm (bare metal, read-only) | inventory, linked libraries, changelogs, strings on librpm_sequoia and libQt6Pdf | 3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d | off |
| aws4 nested dom0 (Qubes 4.3.2) | inventory; benign Qt/Pango checks; two live chain runs with throwaway qube `e2e-exp-u38-upd` (created and removed each time; global updatevm untouched) | 67a87fa9-1d40-4abe-a6a0-7488be1aa60a | dom0 off, KSM on at L0 |
| aws2 (podman, Fedora 41 image with dom0's exact package versions) | upstream Qt SVG and Pango regression inputs under valgrind; benign PDF | e8ad5338-df7d-4ce8-b79d-67546ebeb636 | on |

Package versions in every log. perf3bm had another lane's libvirt test build installed during the inventory; libvirt is class c, and the nested dom0 has the stock build (`inventory/host-differences.md`).

## Limits

- No code execution was attempted or shown; no new exploit work. Only upstream's public regression inputs and benign images were used.
- The full Template Manager window was not started, because that needs the global updatevm changed on a shared lab. The live runs used the installed `Template` class and a QLabel, as `template_selected()` does.
- PDFium fixes have no public test inputs, so those five rows rest on source comparison and the live benign PDF render. Their CVE-to-commit mapping comes from NVD references and `pdfium` history (`cve/pdfium-fix-commits.txt`).
- CPython rows: Debian tracks no fix for its python3.13 package, so their fixed status in 3.13.9 was not determined. None is on a qube data path.
- Five rows have no public description (`not assessed` in the table).

## Files

`SUMMARY.md`, `findings.json`, `covered-clean.md`, `inventory/`, `classification/`, `cve/`, `evidence/` (container, live, upstream-sources, collection scripts), `finding-01/` (report, poc, patch reference), `finding-02/`, `finding-03/`, `proof-for-publish/dom0-fedora41-third-party-fix-gaps/` (scrubbed copy for the judge to publish), `STATUS`.

Nothing was posted, pushed or mailed. No subagents were used.
