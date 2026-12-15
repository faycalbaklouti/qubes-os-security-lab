# QubesOS/qubes-manager: escape untrusted qube text in Qt rich-text widgets

## Commit tested

- Repository: `QubesOS/qubes-manager`
- Base (`main`): `55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b`
- Fix commit (`main`): `8fec450b749a12dd1fc43fa163762f9665d03fde` (tree `46fbec0adac40d762418f3d0b9520c24921ec409`)
- Backport build tested on Qubes OS 4.3.2 (`v4.3.25-1`, `15f8d8e`): `9e7c7593f4101e1d80edb081f759da9c44c3c3f4` (`patches/qubes-manager-r43-escape-rich-text.patch`, built as `qubes-manager-4.3.25-1.1.fc41.noarch.rpm`)

## Environment

- Bare-metal Qubes OS 4.3.2 dom0 (`Xen 4.19.6`, kernel `6.18.64-1.qubes.fc41.x86_64`, `boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da`), real Xorg `:0` XFCE session.
- KSM status: off (`/sys/kernel/mm/ksm/run = 0`, bare metal, no hypervisor below Xen).
- Installed dom0 packages:
  - `qubes-manager-4.3.25-1.fc41.noarch`
  - `qubes-core-admin-client-4.3.36-1.fc41.noarch`
  - `qt6-qtbase-6.8.3-2.fc41.x86_64`
  - `qt6-qtsvg-6.8.3-1.fc41.x86_64`
  - `qt6-qtpdf-6.8.3-1.fc41.x86_64`
  - `python3-pyqt6-6.8.1-1.fc41.x86_64`
- Supporting container runs: Fedora 41 container with the exact same `qt6-qtbase-6.8.3-2.fc41`, `qt6-qtsvg-6.8.3-1.fc41`, `qt6-qtpdf-6.8.3-1.fc41`, and `python3-pyqt6-6.8.1-1.fc41` builds under `valgrind-3.25.1-1.fc41` (KSM on at build host).

## Three-arm bare-metal result (`qvm-template-gui` on `:0`)

| Scenario | Arm 1: stock `4.3.25-1` | Arm 2: patched `4.3.25-1.1` | Arm 3: reverted stock `4.3.25-1` (`rpm -V` 0 lines) |
|---|---|---|---|
| UpdateVM entry with `<img src="data:image/svg+xml;base64,...">` | SVG decoded and drawn in right pane (`screenshots/before-template-svg-decoded.png`) | Literal `<img ...>` text shown, no image decoded (`screenshots/after-template-svg-escaped.png`) | (covered by CVE-2026-6210 revert check) |
| UpdateVM entry with `<img src="data:application/pdf;base64,...">` | PDF decoded by PDFium and drawn in right pane (`screenshots/before-template-pdf-decoded.png`) | Literal `<img ...>` text shown, no PDF decoded (`screenshots/after-template-pdf-escaped.png`) | (covered by CVE-2026-6210 revert check) |
| UpdateVM entry with Qt's public `CVE-2026-6210` SVG | `qvm-template-gui` crashes with `SIGSEGV` (`rc=139`, `screenshots/before-template-cve6210-crashed.png`) | `qvm-template-gui` stays alive (`rc=0`), literal `<img ...>` text shown (`screenshots/after-template-cve6210-escaped.png`) | `qvm-template-gui` crashes with `SIGSEGV` again (`rc=139`) |
| Three-arm unit tests (`test_utils.py`, `test_backup.py`) | 5 failed (`isImageFormat() == True`) | 5 passed (`isImageFormat() == False`, 427/427 full suite pass) | 5 failed |

## "Must keep working" regression list (checked on Arm 2)

1. Installed template display (`debian-13-xfce`): bold HTML labels (`Template name:`, `Version:`, `Repository:`, `License:`, `Installed:`, `Template upgrade available:`, `Download size:`, `Build time:`, `Install time:`) render normally alongside the plain description (`screenshots/after-regression-installed-template.png`).
2. Plain-text descriptions containing `<`, `>`, `&`, `'`, and `"`: displayed literally (`Plain description with <angles> & 'single' and "double" quotes.`) with no raw `&lt;` or `&amp;` visible (`screenshots/after-regression-plain-special-chars.png`).
3. Clean window lifecycle: `qvm-template-gui` opens, refreshes over `qvm-template`, switches rows, and closes cleanly with exit code `0`.
4. Existing unit test suite: all `427` tests in `qubesmanager/tests` pass on `main` (`pylint` `10.00/10`, `black -l88 --check` clean), and all `23` tests in `test_utils.py` and `test_backup.py` pass on `release4.3`.

## Not tested

- Arbitrary code execution was not attempted; only benign SVG/PDF test images and Qt's own public regression inputs (`CVE-2026-6210`, `CVE-2025-10729`, `CVE-2025-10728`) were used.
- `backup.py`, `restore.py`, `TemplateInstallProgressDialog`, `QvmTemplateWindow.refresh`, and `utils.handle_exception` escaping were verified via PyQt6 widget tests (`test_105`, `test_106`, `TestCaseRichTextEscaping`) and Fedora 41 container `QMessageBox` / `QTextEdit` Valgrind and crash runs (`logs/container-qt-sinks.log`, `logs/vg-qmessagebox-cve10729.log`, `logs/vg-qtextedit-cve10729.log`), not through interactive Backup or Restore wizard sessions on `:0`.
- `main` (`4.4`) was not installed directly on R4.3.2 dom0 because `main`'s spec requires `qubes-desktop-linux-common >= 4.4.0`; the live RPM was built from `v4.3.25-1` (`15f8d8e`) plus the backported commit.

## Files

- `logs/bare-metal-3arm-qvm-template-gui.log`: verbatim three-arm bare-metal dom0 GUI log.
- `logs/container-qt-sinks.log`: container test of all `qubes-manager` rich-text sinks.
- `logs/vg-qlabel-cve10729.log`, `logs/vg-qmessagebox-cve10729.log`, `logs/vg-qtextedit-cve10729.log`, `logs/vg-qlabel-benign.log`: Valgrind traces on dom0's Fedora 41 Qt 6.8.3 builds.
- `logs/unit-ci-3arm-and-full-suite.log`: `pylint`, `black`, three-arm unit tests, and 427-test `pytest` output.
- `screenshots/`: eight full-screen `1024x768` bare-metal dom0 `:0` PNG captures.
- `patches/`: git patches for `main` (`55a87fe7`) and `release4.3` (`15f8d8e`).
- `reproducers/`: stand-in `qubes.TemplateSearch` script and Qt sink test scripts.
