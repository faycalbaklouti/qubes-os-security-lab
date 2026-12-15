# finding-01: the Template Manager makes dom0 decode SVG and PDF images chosen by the UpdateVM, with Qt SVG 6.8.3 and PDFium that miss public security fixes

**Proposed tag (the priority judge decides):** `[sec:mid]`. Component: `qubes-manager` (`qvm-template-gui`), with third-party `qt6-qtsvg-6.8.3-1.fc41` and `qt6-qtpdf-6.8.3-1.fc41` in dom0.

## What breaks

The Qubes Template Manager shows each template's description as Qt rich text. The description comes from the UpdateVM's `qubes.TemplateSearch` answer and is not checked. A description that contains `<img src="data:image/svg+xml;base64,...">` or `<img src="data:application/pdf;base64,...">` makes dom0 decode that image when the user clicks the template. Fedora 41 reached end of life on 2025-12-15, so dom0's Qt SVG 6.8.3 and Qt PDF 6.8.3 (PDFium with Chromium security patches up to 134.0.6998.89) will not get the published fixes for their memory-safety bugs.

## Why this is a security question, and what was shown

| | |
|---|---|
| Attacker | a compromised UpdateVM (sys-firewall by default). Qubes treats the UpdateVM as untrusted; dom0 verifies everything it downloads |
| Boundary | UpdateVM to dom0 (the dom0 user session, which controls the whole system) |
| Precondition | the user opens Qubes Template Manager and clicks the template entry. That is normal use when installing or upgrading templates. Default R4.3.2 install: `qt6-qtpdf` is pulled in because `python3-pyqt6` requires `libQt6Pdf.so.6` |
| Shown live (nested Qubes 4.3.2 dom0, installed packages) | a throwaway qube answered one `qvm-template --updatevm` call; the real `qvm-template` passed the `data:` URLs through unchanged; the installed `qubesmanager.qvm_template_gui.Template` rendered in a QLabel, as `template_selected()` does, decoded a benign SVG and a benign PDF; with Qt's own public regression input for CVE-2026-6210 the rendering process died with SIGSEGV |
| Shown in a container with dom0's exact builds | CVE-2025-10729 (use-after-free in Qt SVG): valgrind reports invalid reads and writes through a QLabel `data:` URL; CVE-2025-10728 and CVE-2026-6210 crash with SIGSEGV |
| Shown by source comparison | the pre-fix code of PDFium CVE-2026-2648 (OpenJPEG), CVE-2026-6305 (Little CMS), CVE-2026-121113 (JPEG repair) and CVE-2026-118345 is in the PDFium snapshot that Qt 6.8.3 ships |
| Not shown | code execution; a crash of the full GUI window (the GUI was not started, because that needs a changed global updatevm on a shared lab) |

## Key lines

Live, nested dom0, boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a, 14 Dec 2026 (`../evidence/live/live-upstream-input.log`):

```
global updatevm (unchanged): sys-firewall
$ qvm-template --updatevm e2e-exp-u38-upd info --machine-readable-json --installed --available --upgrades --extras
qvm-template exit 0
entry exp-u38-control-svg description chars 208
  child exit 0 (negative = killed by that signal) | QLabel sizeHint 219 251
entry exp-u38-qtsvg-cve-2026-6210 description chars 156
  child exit -11 (negative = killed by that signal) | 
removed: 0 qubes named e2e-exp-u38-upd remain; global updatevm: sys-firewall
```

Live, benign PDF and SVG through the same chain (`../evidence/live/live-transport.log`):

```
qt 6.8.3 image formats ['bmp', 'cur', 'gif', 'ico', 'jfif', 'jpeg', 'jpg', 'pbm', 'pdf', 'pgm', 'png', 'ppm', 'svg', 'svgz', 'xbm', 'xpm']
entry exp-u38-benign-pdf repo qubes-templates-itl description chars 677 starts 'Benign test description. <img src="data:application/pdf;base'
  QLabel without-image sizeHint 212 187
  QLabel as-shown-by-template_selected sizeHint 281 246
entry exp-u38-benign-svg repo qubes-templates-itl description chars 215 starts 'Benign test description. <img src="data:image/svg+xml;base64'
  QLabel without-image sizeHint 211 187
  QLabel as-shown-by-template_selected sizeHint 260 251
```

Container (Fedora 41 with dom0's qt6-qtbase-6.8.3-2, qt6-qtsvg-6.8.3-1, qt6-qtpdf-6.8.3-1, python3-pyqt6-6.8.1-1), benign PDF (`../evidence/container/out/qt-pdf-benign.log`):

```
===== qt-pdf-direct
auto-detected format pdf
QImage.fromData null False size 144 72 pixel(10,10) 0xff008000
===== qt-pdf-label-control
label sizeHint 105 34
===== qt-pdf-label
label sizeHint 144 89
```

Container, upstream CVE-2025-10729 input in a QLabel `data:` URL under valgrind (first lines; full log `../evidence/container/out/qt-label-cve-2025-10729-valgrind.log`):

```
==51== Memcheck, a memory error detector
==51== Copyright (C) 2002-2024, and GNU GPL'd, by Julian Seward et al.
==51== Using Valgrind-3.25.1 and LibVEX; rerun with -h for copyright info
==51== Command: python3 qt_tests.py label cve-2025-10729-misplaced-pattern
==51== 
==51== Invalid read of size 4
==51==    at 0xAEE9967: QSvgPattern::patternImage(QPainter*, QSvgExtraStates&, QSvgNode const*) (in /usr/lib64/libQt6Svg.so.6.8.3)
==51==    by 0xAEE9B82: QSvgPatternStyle::brush(QPainter*, QSvgNode const*, QSvgExtraStates&) (in /usr/lib64/libQt6Svg.so.6.8.3)
==51==    by 0xAEE01E7: QSvgFillStyle::apply(QPainter*, QSvgNode const*, QSvgExtraStates&) (in /usr/lib64/libQt6Svg.so.6.8.3)
==51==    by 0xAEEA504: QSvgStyle::apply(QPainter*, QSvgNode const*, QSvgExtraStates&) (in /usr/lib64/libQt6Svg.so.6.8.3)
==51==    by 0xAED8AC9: QSvgNode::bounds(QPainter*, QSvgExtraStates&) const (in /usr/lib64/libQt6Svg.so.6.8.3)
==51==    by 0xAEE925D: QSvgStructureNode::internalBounds(QPainter*, QSvgExtraStates&) const (in /usr/lib64/libQt6Svg.so.6.8.3)
==51==    by 0xAED8ADB: QSvgNode::bounds(QPainter*, QSvgExtraStates&) const (in /usr/lib64/libQt6Svg.so.6.8.3)
==51==    by 0xAEDD8D2: QSvgNode::bounds() const (in /usr/lib64/libQt6Svg.so.6.8.3)
==51==    by 0xAEDDAA9: ??? (in /usr/lib64/libQt6Svg.so.6.8.3)
==51==    by 0xAEDDFFF: QSvgRenderer::load(QByteArray const&) (in /usr/lib64/libQt6Svg.so.6.8.3)
...
==51== ERROR SUMMARY: 1550 errors from 50 contexts (suppressed: 0 from 0)
```

## Unfixed CVEs that this one path reaches

| Package | CVEs | Status in the installed build |
|---|---|---|
| qt6-qtsvg 6.8.3-1 | CVE-2025-10729 (use-after-free), CVE-2026-6210 (heap overflow), CVE-2025-10728, CVE-2026-8168 (stack exhaustion) | not fixed (Qt fixed them in 6.8.5 to 6.8.9 LTS and 6.9.3 to 6.11.2) |
| qt6-qtpdf 6.8.3-1 (PDFium) | CVE-2026-2648, CVE-2026-6305, CVE-2026-121113, CVE-2026-4455, CVE-2026-118345 | not fixed; Chrome fixed them in 145 to 157 |
| qt6-qtbase 6.8.3-2 | CVE-2025-5992 (ICC), CVE-2026-16762 and CVE-2026-131915 (XML reader used by Qt SVG) | not fixed (Qt 6.8.4 to 6.11.2) |
| freetype 2.13.3-1, brotli 1.1.0-5 | CVE-2026-23865, CVE-2026-49919, CVE-2026-95512, CVE-2026-111497 (fonts embedded in the PDF reach the system FreeType through QtPdf) | not fixed |
| libpng 1.6.40-4 | CVE-2026-33416 (not shown reachable), CVE-2026-46675 (no public description) | not fixed |

Every row with its evidence is in `../cve/cve-table.tsv`.

## Fix

The fix already exists and was never sent: tracker advisory 36 escapes the description (`text += html.escape(self._description)`) and the install-error dialog that quotes UpdateVM stderr. The `qvm_template_gui.py` hunks for `main` and `release4.3` are in `patch/`. The other fields in that label (name, version, repository, licence) are already limited by `qvm-template`'s regular expressions, so escaping the description closes the image path. Advisory 36 was held back because it showed "formatting but no demonstrated harm". This lane supplies the harm.

Long term the fix in the caller is the only barrier: dom0's Qt SVG, Qt PDF and FreeType will get no Fedora fixes. QubesOS/qubes-issues#1919 ("Change the OS used in dom0") tracks the base distribution question.

## Upstream state (14 Dec 2026)

Current `main` and `release4.3` of QubesOS/qubes-manager still append the description unescaped (`qvm_template_gui.py:214`, `text += self._description`) and show it with `self.template_info.setText(item.description)` (line 725 on main, 740 on release4.3); raw files fetched from GitHub.

## Duplicate check (14 Dec 2026)

- Tracker: advisory `02-outside-threat-model-worth-fixing/36-LOW-qubes-manager-richtext-escaping-and-firewall-editor-fixes.md` has the patch; `docs/not-sent-accounting-2026-12-12.md` row 36 says it was not sent. `docs/submissions.md` lists no qubes-manager PR for rich text (only #484, #485, #486).
- Upstream: anonymous GitHub search of QubesOS/qubes-manager (escape, html, rich, description) found no open or closed PR that escapes the template description; qubes-issues searches found no report of it.
- Judge queue: no item for qubes-manager rich text or Qt image decoding.

## Evidence tiers

Live nested Qubes 4.3.2 lab (KSM on at L0, dom0 ksm_run=0); container on aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636, KSM on) with dom0's exact package versions; source comparison with the Qt 6.8.3 PDFium snapshot (qtwebengine-chromium 55749ed0). No run on bare metal.
