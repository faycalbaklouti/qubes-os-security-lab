Escape untrusted UpdateVM and backup-qube strings before passing them to Qt rich-text widgets (`QLabel`, `QMessageBox`, `QTextEdit`) in Qubes Template Manager and the Backup and Restore dialogs.

This is a security fix across the UpdateVM-to-dom0 and backup-qube-to-dom0 boundaries. Qubes treats the UpdateVM (`sys-firewall` by default) and any backup-holding qube (such as `sys-usb`) as untrusted. Today, `qvm-template-gui` appends the UpdateVM's `qubes.TemplateSearch` description unescaped to HTML (`qvm_template_gui.py:214`) and passes failed install output to `QTextEdit.setHtml()` (`qvm_template_gui.py:623`). `backup.py` and `restore.py` likewise pass unescaped `qubes.Backup` and `qubes.Restore` stderr into `QMessageBox.warning` and `QTextEdit.append()`. When a user opens Qubes Template Manager on a default Qubes OS 4.3.2 install and selects a template entry (or hits a backup or restore error), an `<img src="data:...">` tag in that text makes dom0 decode attacker-chosen SVG and PDF bytes through `qt6-qtsvg-6.8.3-1.fc41` and `qt6-qtpdf-6.8.3-1.fc41` (PDFium, pulled in by `python3-pyqt6`). Because dom0 runs Fedora 41 (end of life since December 2025), those decoders do not receive Fedora updates for published memory-safety bugs, including Qt SVG `CVE-2026-6210` (marker type confusion and heap buffer overflow) and `CVE-2025-10729` (use-after-free), as well as PDFium heap overflows (`CVE-2026-2648`, `CVE-2026-6305`, `CVE-2026-121113`). On a bare-metal Qubes OS 4.3.2 dom0, benign SVG and PDF `data:` images from a stand-in UpdateVM rendered inside Qubes Template Manager, and Qt's public regression input for `CVE-2026-6210` crashed `qvm-template-gui` with `SIGSEGV`. Under Valgrind in a Fedora 41 container with dom0's exact builds, `CVE-2025-10729` triggered invalid heap reads and writes across `QLabel`, `QMessageBox`, and `QTextEdit`. Code execution was not attempted.

`Template.description` now escapes `self._description` with `html.escape()` so word wrapping in the narrow info pane stays unchanged while HTML and `data:` tags display literally. `utils.escape_for_rich_text()` and `utils.plain_text_as_rich_text()` escape untrusted error and log strings in `TemplateInstallProgressDialog`, `QvmTemplateWindow.refresh()`, `BackupVMsWindow`, `RestoreThread`, `RestoreVMsWindow`, and `utils.handle_exception()`, wrapping `AutoText` dialog strings in `<p>` so `<`, `>`, and `&` render as plain characters rather than `&lt;` or markup.

Qubes OS 4.3 (`release4.3`) is affected. The change merges cleanly with all 13 active open PRs on `main` (`#458` through `#487`) and backports to `release4.3` (`v4.3.25-1`) with two one-line context adjustments (`except exc.QubesException` in `restore.py` and the `palette` argument in `TemplateInstallProgressDialog`).

### Verification

Tested on a bare-metal Qubes OS 4.3.2 system (`Xen 4.19.6`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, KSM off in dom0: `/sys/kernel/mm/ksm/run = 0`, `qubes-core-admin-client-4.3.36-1.fc41`, `qt6-qtbase-6.8.3-2.fc41`, `qt6-qtsvg-6.8.3-1.fc41`, `qt6-qtpdf-6.8.3-1.fc41`, `python3-pyqt6-6.8.1-1.fc41`). Across a three-arm RPM test on `:0` (stock `qubes-manager-4.3.25-1.fc41`, patched `4.3.25-1.1`, and stock `4.3.25-1` restored with `rpm -V` clean), selecting UpdateVM entries in `qvm-template-gui` decoded benign SVG and PDF `data:` images and crashed with `SIGSEGV` (exit `139`) on Qt's public `CVE-2026-6210` SVG before the fix, rendered all three literally as text without crashing (`exit 0`) with the fix, and crashed with `SIGSEGV` (`exit 139`) again when reverted. Full logs, screenshots, and container Valgrind traces: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/README.md)

| Input from UpdateVM in `qvm-template-gui` | Stock `4.3.25-1` (Arm 1) | With fix `4.3.25-1.1` (Arm 2) | Reverted `4.3.25-1` (Arm 3) |
|---|---|---|---|
| `<img src="data:image/svg+xml;base64,...">` | Decoded and rendered in dom0 | Shown literally as text (`exit 0`) | - |
| `<img src="data:application/pdf;base64,...">` | Decoded by PDFium and rendered in dom0 | Shown literally as text (`exit 0`) | - |
| Qt public `CVE-2026-6210` SVG | `SIGSEGV` (`exit 139`) | Shown literally as text (`exit 0`) | `SIGSEGV` (`exit 139`) |
| Installed `debian-13-xfce` & plain `<angles> & "quotes"` | Normal | Bold labels intact; `<`, `>`, `&`, quotes shown literally | - |

Not tested live on `:0`: interactive Backup and Restore wizard sessions (their `QMessageBox` and `QTextEdit` paths were tested via PyQt6 widget unit tests `test_105`, `test_106`, `TestCaseRichTextEscaping` and Fedora 41 container Valgrind/crash runs), and `main` installed directly on R4.3.2 (`main` requires `qubes-desktop-linux-common >= 4.4.0`). Code execution was not attempted.

Before (`qubes-manager-4.3.25-1.fc41`, UpdateVM SVG and PDF decoded in dom0):

![Before: UpdateVM SVG decoded inside Qubes Template Manager](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/screenshots/before-template-svg-decoded.png)

![Before: UpdateVM PDF decoded by PDFium inside Qubes Template Manager](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/screenshots/before-template-pdf-decoded.png)

After (`qubes-manager-4.3.25-1.1.fc41`, `CVE-2026-6210` SVG and plain special characters shown literally without crashing, and installed template regression):

![After: CVE-2026-6210 SVG shown literally as text without crashing](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/screenshots/after-template-cve6210-escaped.png)

![After: plain special characters and installed template rendering](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/screenshots/after-regression-plain-special-chars.png)

![After: installed debian-13-xfce template info](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/screenshots/after-regression-installed-template.png)

<details>
<summary>Bare-metal Qubes OS 4.3.2 dom0 (:0, KSM off): three-arm RPM test on qvm-template-gui (before, after, regression, and revert)</summary>

```text
=== ENV ===
date=2026-12-14T11:36:17Z host=dom0 boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da ksm_run=0 (bare-metal bare-metal-dom0, KSM off)
6.18.64-1.qubes.fc41.x86_64
host                   : dom0
xen_version            : 4.19.6
qubes-manager-4.3.25-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qt6-qtbase-6.8.3-2.fc41.x86_64
qt6-qtsvg-6.8.3-1.fc41.x86_64
qt6-qtpdf-6.8.3-1.fc41.x86_64
python3-pyqt6-6.8.1-1.fc41.x86_64
pango-1.56.3-1.fc41.x86_64
zenity-4.0.5-1.fc41.x86_64
orig_updatevm=''
test_updatevm=test-updatevm
=== ARM 1: STOCK qubes-manager-4.3.25-1.fc41.noarch ===
qubes-manager-4.3.25-1.fc41.noarch
SHOT arm1-before-template-svg: 67258 bytes
TPL_GUI arm=arm1 mode=svg alive_after_select=True clean_close_rc=0
SHOT arm1-before-template-pdf: 63356 bytes
TPL_GUI arm=arm1 mode=pdf alive_after_select=True clean_close_rc=0
SHOT arm1-before-template-cve6210: 35447 bytes
TPL_GUI arm=arm1 mode=cve6210 alive_after_select=False crashed_rc=139 stderr=Segmentation fault (core dumped)
=== ARM 2: PATCHED qubes-manager-4.3.25-1.1.u38v.fc41.noarch ===
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-manager-4.3.25-1.1.u38v.fc41    ########################################
Cleaning up / removing...
qubes-manager-4.3.25-1.fc41           ########################################
qubes-manager-4.3.25-1.1.u38v.fc41.noarch
SHOT arm2-regression-installed-template: 73744 bytes
SHOT arm2-after-template-svg: 69762 bytes
TPL_GUI arm=arm2 mode=svg alive_after_select=True clean_close_rc=0
SHOT arm2-after-template-pdf: 70887 bytes
TPL_GUI arm=arm2 mode=pdf alive_after_select=True clean_close_rc=0
SHOT arm2-after-template-cve6210: 71608 bytes
TPL_GUI arm=arm2 mode=cve6210 alive_after_select=True clean_close_rc=0
SHOT arm2-regression-plain-chars: 64279 bytes
TPL_GUI arm=arm2 mode=plain alive_after_select=True clean_close_rc=0
=== ARM 3: REVERTED TO OFFICIAL SIGNED qubes-manager-4.3.25-1.fc41.noarch ===
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-manager-4.3.25-1.fc41           ########################################
Cleaning up / removing...
qubes-manager-4.3.25-1.1.u38v.fc41    ########################################
qubes-manager-4.3.25-1.fc41.noarch
rpm_V_after_revert_lines=0
TPL_GUI arm=arm3 mode=cve6210 alive_after_select=False crashed_rc=139 stderr=Segmentation fault (core dumped)
=== DONE 3-ARM RUN ===
total 696K
-rw------- 1 root root 35K Dec 14 11:31 arm1-before-template-cve6210.png
-rw------- 1 root root 63K Dec 14 11:31 arm1-before-template-pdf.png
-rw------- 1 root root 65K Dec 14 11:30 arm1-before-template-svg.png
-rw------- 1 root root 70K Dec 14 11:33 arm2-after-template-cve6210.png
-rw------- 1 root root 69K Dec 14 11:33 arm2-after-template-pdf.png
-rw------- 1 root root 68K Dec 14 11:32 arm2-after-template-svg.png
-rw------- 1 root root 72K Dec 14 11:32 arm2-regression-installed-template.png
-rw------- 1 root root 64K Dec 14 11:33 arm2-regression-plain-chars.png
FINAL_EXIT=0
```
</details>

<details>
<summary>Fedora 41 container (dom0 Qt 6.8.3 builds): all qubes-manager rich-text sinks against benign SVG, benign PDF, and CVE-2026-6210</summary>

```text
qvm_template_desc                    plain    rc=   0 qvm_template_desc: sizeHint=105x51
qvm_template_desc                    svg      rc=   0 qvm_template_desc: sizeHint=152x115
qvm_template_desc                    pdf      rc=   0 qvm_template_desc: sizeHint=173x110
qvm_template_desc                    cve6210  rc= -11 
qvm_template_install_err             plain    rc=   0 qvm_template_install_err: docSize=298.0x59.0
qvm_template_install_err             svg      rc=   0 qvm_template_install_err: docSize=298.0x122.0
qvm_template_install_err             pdf      rc=   0 qvm_template_install_err: docSize=298.0x117.0
qvm_template_install_err             cve6210  rc= -11 
qvm_template_refresh_err_newline     plain    rc=   0 qvm_template_refresh_err_newline: sizeHint=248x76
qvm_template_refresh_err_newline     svg      rc=   0 qvm_template_refresh_err_newline: sizeHint=1419x76
qvm_template_refresh_err_newline     pdf      rc=   0 qvm_template_refresh_err_newline: sizeHint=4914x76
qvm_template_refresh_err_newline     cve6210  rc=   0 qvm_template_refresh_err_newline: sizeHint=1053x76
qvm_template_refresh_err_firstline   plain    rc=   0 qvm_template_refresh_err_firstline: sizeHint=283x76
qvm_template_refresh_err_firstline   svg      rc=   0 qvm_template_refresh_err_firstline: sizeHint=245x128
qvm_template_refresh_err_firstline   pdf      rc=   0 qvm_template_refresh_err_firstline: sizeHint=245x123
qvm_template_refresh_err_firstline   cve6210  rc= -11 
backup_err                           plain    rc=   0 backup_err: sizeHint=251x76
backup_err                           svg      rc=   0 backup_err: sizeHint=339x115
backup_err                           pdf      rc=   0 backup_err: sizeHint=233x123
backup_err                           cve6210  rc= -11 
restore_header_err                   plain    rc=   0 restore_header_err: sizeHint=369x76
restore_header_err                   svg      rc=   0 restore_header_err: sizeHint=332x128
restore_header_err                   pdf      rc=   0 restore_header_err: sizeHint=332x123
restore_header_err                   cve6210  rc= -11 
restore_thread_msg                   plain    rc=   0 restore_thread_msg: sizeHint=214x76
restore_thread_msg                   svg      rc=   0 restore_thread_msg: sizeHint=214x128
restore_thread_msg                   pdf      rc=   0 restore_thread_msg: sizeHint=233x123
restore_thread_msg                   cve6210  rc= -11 
restore_log_append                   plain    rc=   0 restore_log_append: docSize=298.0x25.0
restore_log_append                   svg      rc=   0 restore_log_append: docSize=298.0x85.0
restore_log_append                   pdf      rc=   0 restore_log_append: docSize=298.0x80.0
restore_log_append                   cve6210  rc= -11 
restore_log_plain_append             plain    rc=   0 restore_log_plain_append: docSize=298.0x25.0
restore_log_plain_append             svg      rc=   0 restore_log_plain_append: docSize=298.0x89.0
restore_log_plain_append             pdf      rc=   0 restore_log_plain_append: docSize=298.0x84.0
restore_log_plain_append             cve6210  rc= -11
```
</details>

<details>
<summary>Fedora 41 container (dom0 Qt 6.8.3 builds): Valgrind CVE-2025-10729 use-after-free through QLabel data: URL</summary>

```text
==7== Memcheck, a memory error detector
==7== Copyright (C) 2002-2024, and GNU GPL'd, by Julian Seward et al.
==7== Using Valgrind-3.25.1 and LibVEX; rerun with -h for copyright info
==7== Command: python3 /work/vg_qt_runner.py qlabel cve10729
==7== 
==7== Invalid read of size 4
==7==    at 0xD69B967: QSvgPattern::patternImage(QPainter*, QSvgExtraStates&, QSvgNode const*) (in /usr/lib64/libQt6Svg.so.6.8.3)
==7==    by 0xD69BB82: QSvgPatternStyle::brush(QPainter*, QSvgNode const*, QSvgExtraStates&) (in /usr/lib64/libQt6Svg.so.6.8.3)
==7==    by 0xD6921E7: QSvgFillStyle::apply(QPainter*, QSvgNode const*, QSvgExtraStates&) (in /usr/lib64/libQt6Svg.so.6.8.3)
==7==    by 0xD69C504: QSvgStyle::apply(QPainter*, QSvgNode const*, QSvgExtraStates&) (in /usr/lib64/libQt6Svg.so.6.8.3)
==7==    by 0xD68AAC9: QSvgNode::bounds(QPainter*, QSvgExtraStates&) const (in /usr/lib64/libQt6Svg.so.6.8.3)
==7==    by 0xD69B25D: QSvgStructureNode::internalBounds(QPainter*, QSvgExtraStates&) const (in /usr/lib64/libQt6Svg.so.6.8.3)
==7==    by 0xD68AADB: QSvgNode::bounds(QPainter*, QSvgExtraStates&) const (in /usr/lib64/libQt6Svg.so.6.8.3)
==7==    by 0xD68F8D2: QSvgNode::bounds() const (in /usr/lib64/libQt6Svg.so.6.8.3)
==7==    by 0xD68FAA9: ??? (in /usr/lib64/libQt6Svg.so.6.8.3)
==7==    by 0xD68FFFF: QSvgRenderer::load(QByteArray const&) (in /usr/lib64/libQt6Svg.so.6.8.3)
==7==    by 0xC507FD8: ??? (in /usr/lib64/qt6/plugins/imageformats/libqsvg.so)
==7==    by 0xC5083E2: ??? (in /usr/lib64/qt6/plugins/imageformats/libqsvg.so)
==7==    by 0x6EBB5F7: ??? (in /usr/lib64/libQt6Gui.so.6.8.3)
==7==    by 0x6EBC457: QImageReader::read() (in /usr/lib64/libQt6Gui.so.6.8.3)
==7==    by 0x6ED12D6: QRasterPlatformPixmap::fromData(unsigned char const*, unsigned int, char const*, QFlags<Qt::ImageConversionFlag>) (in /usr/lib64/libQt6Gui.so.6.8.3)
==7==    by 0x6ECCC30: QPixmap::loadFromData(unsigned char const*, unsigned int, char const*, QFlags<Qt::ImageConversionFlag>) (in /usr/lib64/libQt6Gui.so.6.8.3)
==7==    by 0x7244524: QTextDocument::loadResource(int, QUrl const&) (in /usr/lib64/libQt6Gui.so.6.8.3)
==7==    by 0x7236D92: QTextDocument::resource(int, QUrl const&) const (in /usr/lib64/libQt6Gui.so.6.8.3)
==7==    by 0x72BC51D: ??? (in /usr/lib64/libQt6Gui.so.6.8.3)
==7==    by 0x72BD918: QTextImageHandler::intrinsicSize(QTextDocument*, int, QTextFormat const&) (in /usr/lib64/libQt6Gui.so.6.8.3)
==7==  Address 0xc116cb8 is 712 bytes inside a block of size 800 free'd
==7==    at 0x484ABB8: operator delete(void*, unsigned long) (vg_replace_malloc.c:1181)
==7==    by 0xD67F748: QSvgHandler::startElement(QString const&, QXmlStreamAttributes const&) (in /usr/lib64/libQt6Svg.so.6.8.3)
==7==    by 0xD681FE3: QSvgHandler::parse() (in /usr/lib64/libQt6Svg.so.6.8.3)
==7==    by 0xD6A771C: QSvgTinyDocument::load(QByteArray const&, QFlags<QtSvg::Option>) (in /usr/lib64/libQt6Svg.so.6.8.3)
==7==    by 0xD68FFEE: QSvgRenderer::load(QByteArray const&) (in /usr/lib64/libQt6Svg.so.6.8.3)
==7==    by 0xC507FD8: ??? (in /usr/lib64/qt6/plugins/imageformats/libqsvg.so)
==7==    by 0xC5083E2: ??? (in /usr/lib64/qt6/plugins/imageformats/libqsvg.so)
==7==    by 0x6EBB5F7: ??? (in /usr/lib64/libQt6Gui.so.6.8.3)
==7==    by 0x6EBC457: QImageReader::read() (in /usr/lib64/libQt6Gui.so.6.8.3)
==7==    by 0x6ED12D6: QRasterPlatformPixmap::fromData(unsigned char const*, unsigned int, char const*, QFlags<Qt::ImageConversionFlag>) (in /usr/lib64/libQt6Gui.so.6.8.3)
==7==    by 0x6ECCC30: QPixmap::loadFromData(unsigned char const*, unsigned int, char const*, QFlags<Qt::ImageConversionFlag>) (in /usr/lib64/libQt6Gui.so.6.8.3)
==7==    by 0x7244524: QTextDocument::loadResource(int, QUrl const&) (in /usr/lib64/libQt6Gui.so.6.8.3)
==7==    by 0x7236D92: QTextDocument::resource(int, QUrl const&) const (in /usr/lib64/libQt6Gui.so.6.8.3)
==7==    by 0x72BC51D: ??? (in /usr/lib64/libQt6Gui.so.6.8.3)
==7==    by 0x72BD918: QTextImageHandler::intrinsicSize(QTextDocument*, int, QTextFormat const&) (in /usr/lib64/libQt6Gui.so.6.8.3)
==7==    by 0x72603C1: QTextDocumentLayout::resizeInlineObject(QTextInlineObject, int, QTextFormat const&) (in /usr/lib64/libQt6Gui.so.6.8.3)
==7==    by 0x72912CE: QTextEngine::shape(int) const (in /usr/lib64/libQt6Gui.so.6.8.3)
==7==    by 0x72C0DE5: QTextLine::layout_helper(int) (in /usr/lib64/libQt6Gui.so.6.8.3)
...
==7==   total heap usage: 112,817 allocs, 96,787 frees, 18,254,703 bytes allocated
==7== 
==7== LEAK SUMMARY:
==7==    definitely lost: 251,147 bytes in 4,600 blocks
==7==    indirectly lost: 22 bytes in 1 blocks
==7==      possibly lost: 1,031,529 bytes in 7,681 blocks
==7==    still reachable: 783,743 bytes in 3,727 blocks
==7==         suppressed: 0 bytes in 0 blocks
==7== Rerun with --leak-check=full to see details of leaked memory
==7== 
==7== For lists of detected and suppressed errors, rerun with: -s
==7== ERROR SUMMARY: 1550 errors from 50 contexts (suppressed: 0 from 0)
```
</details>

<details>
<summary>Unit and CI checks on main (55a87fe7 + 8fec450b): pylint 10.00/10, black, three-arm unit tests, and 427-test pytest suite</summary>

```text
=== 1. PYLINT ===


------------------------------------
Your code has been rated at 10.00/10

=== 2. BLACK ON test_utils.py ===
=== 3. THREE-ARM UNIT TEST CHECK ===
--- Arm 1: Baseline (unmodified origin/main production code + new tests) ---
============================= test session starts ==============================
platform linux -- Python 3.13.9, pytest-8.3.4, pluggy-1.5.0 -- /usr/bin/python3
cachedir: .pytest_cache
PyQt6 6.8.1 -- Qt runtime 6.8.3 -- Qt compiled 6.8.3
rootdir: /work/src/qubes-manager
plugins: xvfb-3.0.0, qt-4.5.0, asyncio-0.24.0, mock-3.14.0
asyncio: mode=Mode.STRICT, default_loop_scope=None
collecting ... collected 24 items / 19 deselected / 5 selected

qubesmanager/tests/test_utils.py::TestCaseRichTextEscaping::test_00_plain_text_as_rich_text_blocks_images FAILED [ 20%]
qubesmanager/tests/test_utils.py::TestCaseRichTextEscaping::test_01_handle_exception_escapes_value FAILED [ 40%]
qubesmanager/tests/test_backup.py::test_104_template_description_escapes_rich_text FAILED [ 60%]
qubesmanager/tests/test_backup.py::test_105_template_install_error_escapes_rich_text FAILED [ 80%]
qubesmanager/tests/test_backup.py::test_106_backup_and_restore_escape_rich_text_errors FAILED [100%]

=================================== FAILURES ===================================
____ TestCaseRichTextEscaping.test_00_plain_text_as_rich_text_blocks_images ____

self = <qubesmanager.tests.test_utils.TestCaseRichTextEscaping testMethod=test_00_plain_text_as_rich_text_blocks_images>

    def test_00_plain_text_as_rich_text_blocks_images(self):
        raw = f"Disk & error\n{self.img_tag}"
>       rendered = utils.plain_text_as_rich_text(raw)
E       AttributeError: module 'qubesmanager.utils' has no attribute 'plain_text_as_rich_text'

qubesmanager/tests/test_utils.py:93: AttributeError
_______ TestCaseRichTextEscaping.test_01_handle_exception_escapes_value ________

self = <qubesmanager.tests.test_utils.TestCaseRichTextEscaping testMethod=test_01_handle_exception_escapes_value>

    def test_01_handle_exception_escapes_value(self):
        captured = []
    
        def fake_exec(msg_box):
            captured.append(msg_box.text())
            return 0
    
        try:
            raise RuntimeError(self.img_tag)
        except RuntimeError:
            exc_info = sys.exc_info()
    
        with mock.patch.object(QtWidgets.QMessageBox, "exec", fake_exec):
            utils.handle_exception(*exc_info)
    
        self.assertEqual(len(captured), 1)
        doc = QtGui.QTextDocument()
        doc.setHtml(captured[0])
>       self.assertFalse(any(f.isImageFormat() for f in doc.allFormats()))
E       AssertionError: True is not false

qubesmanager/tests/test_utils.py:117: AssertionError
_______________ test_104_template_description_escapes_rich_text ________________

qapp = <PyQt6.QtWidgets.QApplication object at 0x7073ad8a5630>

    def test_104_template_description_escapes_rich_text(qapp):
        img = _benign_svg_img_tag()
        entry = {
            "status": "available",
            "name": "debian-13-xfce",
            "buildtime": "2026-11-01 10:00:00",
            "installtime": "",
            "epoch": "0",
            "version": "4.3.0",
            "release": "202611010000",
            "reponame": "qubes-templates-itl",
            "size": "1048576000",
            "license": "GPLv3+",
            "description": f"Template info & details {img}",
        }
        tpl = qvm_template_gui.Template(entry)
        doc = QtGui.QTextDocument()
        doc.setHtml(tpl.description)
>       assert not any(fmt.isImageFormat() for fmt in doc.allFormats())
E       assert not True
E        +  where True = any(<generator object test_104_template_description_escapes_rich_text.<locals>.<genexpr> at 0x7073ad8a20c0>)

qubesmanager/tests/test_backup.py:528: AssertionError
______________ test_105_template_install_error_escapes_rich_text _______________

qapp = <PyQt6.QtWidgets.QApplication object at 0x7073ad8a5630>

    def test_105_template_install_error_escapes_rich_text(qapp):
        img = _benign_svg_img_tag()
        cmd = [
            sys.executable,
            "-c",
            f"import sys; sys.stdout.write({img!r} + '\\n'); sys.exit(1)",
        ]
        dlg = qvm_template_gui.TemplateInstallProgressDialog(cmd, "Installing...")
    
        async def _run():
            dlg.install()
            tasks = [t for t in asyncio.all_tasks() if t is not asyncio.current_task()]
            await asyncio.gather(*tasks)
    
        asyncio.run(_run())
        doc = dlg.textEdit.document()
>       assert not any(fmt.isImageFormat() for fmt in doc.allFormats())
E       assert not True
E        +  where True = any(<generator object test_105_template_install_error_escapes_rich_text.<locals>.<genexpr> at 0x7073ad8a3440>)

qubesmanager/tests/test_backup.py:550: AssertionError
_____________ test_106_backup_and_restore_escape_rich_text_errors ______________

backup_dlg = <qubesmanager.backup.BackupVMsWindow object at 0x7073ad747cf0>
test_qubes_app = <qubesadmin.tests.mock_app.MockQubesComplete object at 0x7073ad73d400>
qapp = <PyQt6.QtWidgets.QApplication object at 0x7073ad8a5630>

    def test_106_backup_and_restore_escape_rich_text_errors(
        backup_dlg, test_qubes_app, qapp
    ):
        img = _benign_svg_img_tag()
        backup_dlg.thread = unittest.mock.Mock(msg=f"remote error {img}")
        with mock.patch("PyQt6.QtWidgets.QMessageBox.warning") as mock_warn:
            backup_dlg.backup_finished()
        assert mock_warn.call_count == 1
        warn_html = mock_warn.call_args[0][2]
        warn_doc = QtGui.QTextDocument()
        warn_doc.setHtml(warn_html)
>       assert not any(fmt.isImageFormat() for fmt in warn_doc.allFormats())
E       assert not True
E        +  where True = any(<generator object test_106_backup_and_restore_escape_rich_text_errors.<locals>.<genexpr> at 0x7073ad8a1ff0>)

qubesmanager/tests/test_backup.py:566: AssertionError
=========================== short test summary info ============================
FAILED qubesmanager/tests/test_utils.py::TestCaseRichTextEscaping::test_00_plain_text_as_rich_text_blocks_images - AttributeError: module 'qubesmanager.utils' has no attribute 'plain_text_as_rich_text'
FAILED qubesmanager/tests/test_utils.py::TestCaseRichTextEscaping::test_01_handle_exception_escapes_value - AssertionError: True is not false
FAILED qubesmanager/tests/test_backup.py::test_104_template_description_escapes_rich_text - assert not True
 +  where True = any(<generator object test_104_template_description_escapes_rich_text.<locals>.<genexpr> at 0x7073ad8a20c0>)
FAILED qubesmanager/tests/test_backup.py::test_105_template_install_error_escapes_rich_text - assert not True
 +  where True = any(<generator object test_105_template_install_error_escapes_rich_text.<locals>.<genexpr> at 0x7073ad8a3440>)
FAILED qubesmanager/tests/test_backup.py::test_106_backup_and_restore_escape_rich_text_errors - assert not True
 +  where True = any(<generator object test_106_backup_and_restore_escape_rich_text_errors.<locals>.<genexpr> at 0x7073ad8a1ff0>)
======================= 5 failed, 19 deselected in 0.47s =======================
ARM_1_BASELINE_RC=1
--- Arm 2: Patched (with fix applied) ---
============================= test session starts ==============================
platform linux -- Python 3.13.9, pytest-8.3.4, pluggy-1.5.0 -- /usr/bin/python3
cachedir: .pytest_cache
PyQt6 6.8.1 -- Qt runtime 6.8.3 -- Qt compiled 6.8.3
rootdir: /work/src/qubes-manager
plugins: xvfb-3.0.0, qt-4.5.0, asyncio-0.24.0, mock-3.14.0
asyncio: mode=Mode.STRICT, default_loop_scope=None
collecting ... collected 24 items / 19 deselected / 5 selected

qubesmanager/tests/test_utils.py::TestCaseRichTextEscaping::test_00_plain_text_as_rich_text_blocks_images PASSED [ 20%]
qubesmanager/tests/test_utils.py::TestCaseRichTextEscaping::test_01_handle_exception_escapes_value PASSED [ 40%]
qubesmanager/tests/test_backup.py::test_104_template_description_escapes_rich_text PASSED [ 60%]
qubesmanager/tests/test_backup.py::test_105_template_install_error_escapes_rich_text PASSED [ 80%]
qubesmanager/tests/test_backup.py::test_106_backup_and_restore_escape_rich_text_errors PASSED [100%]

======================= 5 passed, 19 deselected in 0.45s =======================
ARM_2_PATCHED_RC=0
--- Arm 3: Reverted (production fix stashed again) ---
FFFFF                                                                    [100%]
=================================== FAILURES ===================================
____ TestCaseRichTextEscaping.test_00_plain_text_as_rich_text_blocks_images ____

self = <qubesmanager.tests.test_utils.TestCaseRichTextEscaping testMethod=test_00_plain_text_as_rich_text_blocks_images>

    def test_00_plain_text_as_rich_text_blocks_images(self):
        raw = f"Disk & error\n{self.img_tag}"
>       rendered = utils.plain_text_as_rich_text(raw)
E       AttributeError: module 'qubesmanager.utils' has no attribute 'plain_text_as_rich_text'

qubesmanager/tests/test_utils.py:93: AttributeError
_______ TestCaseRichTextEscaping.test_01_handle_exception_escapes_value ________

self = <qubesmanager.tests.test_utils.TestCaseRichTextEscaping testMethod=test_01_handle_exception_escapes_value>

    def test_01_handle_exception_escapes_value(self):
        captured = []
    
        def fake_exec(msg_box):
            captured.append(msg_box.text())
            return 0
    
        try:
            raise RuntimeError(self.img_tag)
        except RuntimeError:
            exc_info = sys.exc_info()
    
        with mock.patch.object(QtWidgets.QMessageBox, "exec", fake_exec):
            utils.handle_exception(*exc_info)
    
        self.assertEqual(len(captured), 1)
        doc = QtGui.QTextDocument()
        doc.setHtml(captured[0])
>       self.assertFalse(any(f.isImageFormat() for f in doc.allFormats()))
E       AssertionError: True is not false

qubesmanager/tests/test_utils.py:117: AssertionError
_______________ test_104_template_description_escapes_rich_text ________________

qapp = <PyQt6.QtWidgets.QApplication object at 0x799100174370>

    def test_104_template_description_escapes_rich_text(qapp):
        img = _benign_svg_img_tag()
        entry = {
            "status": "available",
            "name": "debian-13-xfce",
            "buildtime": "2026-11-01 10:00:00",
            "installtime": "",
            "epoch": "0",
            "version": "4.3.0",
            "release": "202611010000",
            "reponame": "qubes-templates-itl",
            "size": "1048576000",
            "license": "GPLv3+",
            "description": f"Template info & details {img}",
        }
        tpl = qvm_template_gui.Template(entry)
        doc = QtGui.QTextDocument()
        doc.setHtml(tpl.description)
>       assert not any(fmt.isImageFormat() for fmt in doc.allFormats())
E       assert not True
E        +  where True = any(<generator object test_104_template_description_escapes_rich_text.<locals>.<genexpr> at 0x79910017e400>)

qubesmanager/tests/test_backup.py:528: AssertionError
______________ test_105_template_install_error_escapes_rich_text _______________

qapp = <PyQt6.QtWidgets.QApplication object at 0x799100174370>

    def test_105_template_install_error_escapes_rich_text(qapp):
        img = _benign_svg_img_tag()
        cmd = [
            sys.executable,
            "-c",
            f"import sys; sys.stdout.write({img!r} + '\\n'); sys.exit(1)",
        ]
        dlg = qvm_template_gui.TemplateInstallProgressDialog(cmd, "Installing...")
    
        async def _run():
            dlg.install()
            tasks = [t for t in asyncio.all_tasks() if t is not asyncio.current_task()]
            await asyncio.gather(*tasks)
    
        asyncio.run(_run())
        doc = dlg.textEdit.document()
>       assert not any(fmt.isImageFormat() for fmt in doc.allFormats())
E       assert not True
E        +  where True = any(<generator object test_105_template_install_error_escapes_rich_text.<locals>.<genexpr> at 0x79910017f6b0>)

qubesmanager/tests/test_backup.py:550: AssertionError
_____________ test_106_backup_and_restore_escape_rich_text_errors ______________

backup_dlg = <qubesmanager.backup.BackupVMsWindow object at 0x7991001745f0>
test_qubes_app = <qubesadmin.tests.mock_app.MockQubesComplete object at 0x7991001ba660>
qapp = <PyQt6.QtWidgets.QApplication object at 0x799100174370>

    def test_106_backup_and_restore_escape_rich_text_errors(
        backup_dlg, test_qubes_app, qapp
    ):
        img = _benign_svg_img_tag()
        backup_dlg.thread = unittest.mock.Mock(msg=f"remote error {img}")
        with mock.patch("PyQt6.QtWidgets.QMessageBox.warning") as mock_warn:
            backup_dlg.backup_finished()
        assert mock_warn.call_count == 1
        warn_html = mock_warn.call_args[0][2]
        warn_doc = QtGui.QTextDocument()
        warn_doc.setHtml(warn_html)
>       assert not any(fmt.isImageFormat() for fmt in warn_doc.allFormats())
E       assert not True
E        +  where True = any(<generator object test_106_backup_and_restore_escape_rich_text_errors.<locals>.<genexpr> at 0x7991001b4450>)

qubesmanager/tests/test_backup.py:566: AssertionError
=========================== short test summary info ============================
FAILED qubesmanager/tests/test_utils.py::TestCaseRichTextEscaping::test_00_plain_text_as_rich_text_blocks_images
FAILED qubesmanager/tests/test_utils.py::TestCaseRichTextEscaping::test_01_handle_exception_escapes_value
FAILED qubesmanager/tests/test_backup.py::test_104_template_description_escapes_rich_text
FAILED qubesmanager/tests/test_backup.py::test_105_template_install_error_escapes_rich_text
FAILED qubesmanager/tests/test_backup.py::test_106_backup_and_restore_escape_rich_text_errors
5 failed, 19 deselected in 0.47s
ARM_3_REVERTED_RC=1
=== 4. FULL PYTEST SUITE WITH FIX ===
........................................................................ [ 16%]
........................................................................ [ 33%]
........................................................................ [ 50%]
........................................................................ [ 67%]
........................................................................ [ 84%]
...................................................................      [100%]
=============================== warnings summary ===============================
../qubes-core-admin-client/qubesadmin/tools/__init__.py:367
../qubes-core-admin-client/qubesadmin/tools/__init__.py:367
../qubes-core-admin-client/qubesadmin/tools/__init__.py:367
  /work/src/qubes-core-admin-client/qubesadmin/tools/__init__.py:367: DeprecationWarning: Implicit None on return values is deprecated and will raise KeyErrors.
    _metadata_["summary"],

../qubes-core-admin-client/qubesadmin/tools/__init__.py:376
../qubes-core-admin-client/qubesadmin/tools/__init__.py:376
../qubes-core-admin-client/qubesadmin/tools/__init__.py:376
  /work/src/qubes-core-admin-client/qubesadmin/tools/__init__.py:376: DeprecationWarning: Implicit None on return values is deprecated and will raise KeyErrors.
    _metadata_["Author-email"]

../qubes-core-admin-client/qubesadmin/tools/__init__.py:378
../qubes-core-admin-client/qubesadmin/tools/__init__.py:378
../qubes-core-admin-client/qubesadmin/tools/__init__.py:378
  /work/src/qubes-core-admin-client/qubesadmin/tools/__init__.py:378: DeprecationWarning: Implicit None on return values is deprecated and will raise KeyErrors.
    self.version += '\nLicense: {}'.format(_metadata_['license'])

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
427 passed, 9 warnings in 45.65s
```
</details>

Written with AI assistance.
