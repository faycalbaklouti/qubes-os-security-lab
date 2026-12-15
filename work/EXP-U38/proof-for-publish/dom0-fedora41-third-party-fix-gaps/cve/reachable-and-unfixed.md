# Reachable and unfixed: the short list

Third-party code in dom0 that a qube can reach with data it controls, where the installed Fedora 41 build lacks a published fix. Proposed action per entry. All other unfixed CVEs are in `cve-table.tsv` with the reason they do not apply.

## 1. Qubes Template Manager: Qt SVG and Qt PDF (PDFium) decode images that the UpdateVM writes (finding-01)

Path P10. The Template Manager (qvm-template-gui) shows the template description from `qubes.TemplateSearch` in a QLabel as rich text. A description containing `<img src="data:...">` makes dom0 decode that image with whatever Qt image plugin claims it. On R4.3.2 dom0 that includes Qt SVG 6.8.3 and Qt PDF 6.8.3 (PDFium), because `python3-pyqt6` pulls in `qt6-qtpdf`.

| Package (installed) | CVE | Upstream impact | Evidence here |
|---|---|---|---|
| qt6-qtsvg 6.8.3-1 | CVE-2026-6210 | type confusion, heap buffer overflow | live, nested dom0: upstream input through the real qvm-template transport and the installed Template class, SIGSEGV of the rendering process; container: SIGSEGV |
| qt6-qtsvg 6.8.3-1 | CVE-2025-10729 | use-after-free | container with dom0 builds: valgrind invalid reads and writes, also through a QLabel data: URL |
| qt6-qtsvg 6.8.3-1 | CVE-2025-10728 | stack overflow (DoS) | container: SIGSEGV directly and through a QLabel |
| qt6-qtsvg 6.8.3-1 | CVE-2026-8168 | stack exhaustion (DoS) | by reading the Qt advisory; not tested |
| qt6-qtpdf 6.8.3-1 (PDFium, Chromium patch level 134.0.6998.89) | CVE-2026-2648, CVE-2026-6305, CVE-2026-121113, CVE-2026-4455, CVE-2026-118345 | heap overflows in bundled OpenJPEG and Little CMS, JPEG repair, glyph mask | pre-fix code present in the Qt 6.8.3 PDFium snapshot (source comparison); benign PDF renders through PDFium live in the nested dom0 and in the container; no public test inputs, not triggered |
| qt6-qtbase 6.8.3-2 | CVE-2025-5992, CVE-2026-16762, CVE-2026-131915 | ICC and XML DoS, XML state reset | by reading; not tested |
| freetype 2.13.3-1, brotli 1.1.0-5 | CVE-2026-23865, CVE-2026-49919, CVE-2026-95512, CVE-2026-111497 | font parsing bugs | fonts embedded in a PDF reach the system FreeType through QtPdf (ldd); not tested |

Attacker: a compromised UpdateVM (sys-firewall by default). Victim: the dom0 process that shows the Template Manager, running as the dom0 user. Trigger: the user opens Qubes Template Manager and clicks a template. Not shown: code execution.

Proposed action: send the one-line fix that already sits unsent in tracker advisory 36 (`qubesmanager/qvm_template_gui.py`: `text += html.escape(self._description)`), now with the demonstrated reachability, as its own small qubes-manager PR. The same patch also escapes the backup and restore dialogs (advisory 36), which give a backup-holding qube the same Qt image path. Separately, tell Qubes that dom0 Qt 6.8.3 (QtSvg, QtPdf) and FreeType will get no Fedora fixes, so the escaping is the only barrier (qubes-issues#1919 tracks the dom0 base OS).

## 2. Pango 1.56.3: CVE-2026-147323 stack overflow from markup (finding-02, duplicate)

Paths P08 and P17. Device names in qui-devices and qubes-device-agent (qubes-issues#11384) and file-copy error text in zenity (tracker Finding 03) are parsed as Pango markup. One `<span>` with about 30 font_features and a letter_spacing attribute overflows a stack array in Pango 1.56.3. Container: upstream test #902 and the same markup in Gtk.Label.set_markup() abort with "stack smashing detected". Impact shown: crash of the GTK program (tray widget, prompt or error dialog).

Proposed action: none new. The fixes that escape the markup already exist: QubesOS/qubes-desktop-linux-manager#366 (open) and the tracker patch for Finding 03. They also close this crash.

## 3. Reachable, but no new action

| Package | CVE | Why no action |
|---|---|---|
| rust-rpm-sequoia 1.7.0-5 | CVE-2026-2625 | a crafted RPM signature makes rpm exit during verification; the update then fails closed, which a compromised UpdateVM can already cause by withholding updates |
| lvm2 2.03.25-4 | CVE-2026-19617 | recursion in the LVM metadata parser; reachable only where an earlier audit lane applies, and that fix (filter qube devices) closes it |
| qt6-qtbase 6.8.3-2 | CVE-2025-5455 | reachable data: URL assertion; no effect in Fedora's release build |
| openssl 3.2.6-2 | CVE-2026-22796, CVE-2026-45447, CVE-2026-35189 | PKCS#7 verification bugs on the opt-in firmware path (qubes-fwupdmgr, an earlier audit lane); not tested; worth a note to the an earlier audit lane owner |

## 4. Unfixed, but not reachable from a qube (hygiene only)

The Qubes rebuild of the X server is 21.1.23 and lacks the 21 X.Org fixes of 21.1.24 to 21.1.26; all need a malicious X client or monitor, and qubes-guid sends a fixed, checked request set. GLib 2.82.5 lacks 24 fixes, none on a qube path. Details: `cve-table.md`.
