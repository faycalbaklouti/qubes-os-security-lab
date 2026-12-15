# dom0 on an end-of-life Fedora 41: which third-party code sees qube data, and which fixes it lacks

Qubes OS 4.3.2 runs dom0 on Fedora 41, which stopped receiving updates on 15 December 2025. Most third-party code in dom0 that handles qube data only gets checked, simple data (pixels, printable text, raw audio samples) or data that Qubes has already authenticated, so the missing Fedora fixes do not reach it.

One path is open. Qubes Template Manager shows the template description that the UpdateVM returns as Qt rich text. A description with an `<img src="data:...">` tag makes dom0 decode that image with Qt SVG 6.8.3 or Qt PDF 6.8.3 (PDFium). Both have published memory-safety bugs that Fedora 41 will never fix. On a Qubes 4.3.2 dom0, Qt's own public regression input for CVE-2026-6210, sent through the real `qvm-template` call from a stand-in UpdateVM, crashed the process that renders the description with SIGSEGV.

## What is in this folder

| File | What it shows |
|---|---|
| `template-manager-finding.md` | the open path: attacker, precondition, verbatim results, the CVEs it reaches, the existing fix |
| `how-to-reproduce.md` | exact commands for the container checks and the dom0 checks |
| `existing-fix/` | the `qvm_template_gui.py` change that escapes the description (already written, not yet sent upstream) |
| `cve/reachable-and-unfixed.md` | the short list: what a qube can reach that is not fixed, with a proposed action each |
| `cve/cve-table.tsv`, `cve/cve-table.md` | 1799 CVE rows for the packages that see qube data, each with the evidence for "fixed", "not affected" or the reason it does not apply |
| `classification/` | all 893 source packages in dom0, sorted into: sees qube data by default, only in opt-in setups, only after authentication, never |
| `inventory/` | the installed package lists of two Qubes 4.3.2 dom0s with SHA-256, and Fedora 41's end-of-life status |
| `evidence/` | container scripts and logs, dom0 scripts and logs, and the upstream source lines the verdicts cite |

## How it was tested

| Where | What |
|---|---|
| Qubes OS 4.3.2 dom0 in a nested lab (installed packages: qubes-manager 4.3.25-1, qt6-qtsvg 6.8.3-1, qt6-qtpdf 6.8.3-1, python3-pyqt6 6.8.1-1) | a throwaway qube answered one `qvm-template --updatevm` call; the installed Template Manager code rendered the result in a QLabel; benign SVG and PDF images were decoded; the upstream CVE-2026-6210 input ended the rendering process with signal 11; the throwaway qube was removed and no global setting changed |
| Fedora 41 container with dom0's exact package versions | upstream Qt SVG regression inputs (CVE-2025-10729 under valgrind: invalid reads and writes; CVE-2025-10728 and CVE-2026-6210: SIGSEGV), Pango's upstream test for CVE-2026-147323 (stack smashing detected), a benign PDF decoded through PDFium |
| Source comparison | the vulnerable code of PDFium CVE-2026-2648, CVE-2026-6305, CVE-2026-121113 and CVE-2026-118345 is present in the PDFium snapshot that Qt 6.8.3 ships |
| Bare-metal Qubes OS 4.3.2 dom0, read-only | package list, linked libraries, RPM changelogs |

Not tested: code execution (no exploit work was done; only upstream's public regression inputs and benign images were used), and the full Template Manager window (it would need the global UpdateVM setting changed on a shared test system).

## The fix

Escaping the description in `qubesmanager/qvm_template_gui.py` (`text += html.escape(self._description)`) closes this path for every image decoder at once. The other fields in that label are already limited by `qvm-template`'s checks. Current upstream `main` and `release4.3` still append the description unescaped (line 214).
