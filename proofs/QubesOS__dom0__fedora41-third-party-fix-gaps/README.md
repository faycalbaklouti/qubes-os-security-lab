# dom0 on Fedora 41: third-party code that handles qube data, and the fixes it lacks

dom0 in Qubes OS 4.3.2 runs Fedora 41, which has had no updates since 15 December 2025, so some third-party code in dom0 lacks published fixes. On two paths, such code fails on text that a qube can send. Both start in a Qubes tool that passes text from the qube to a markup parser.

The Template Manager and the backup and restore tools show text from the UpdateVM or from a backup qube as Qt rich text. So dom0 decodes an image that the qube embeds in that text, with Qt SVG 6.8.3 or Qt PDF 6.8.3, which lack published fixes for memory-safety bugs. With the official package, the SVG from Qt's own regression test for CVE-2026-6210 crashed the Template Manager with SIGSEGV on bare metal. This is a security issue. See the [user advisory][adv] and the [patch and its end-to-end test][fix].

Known markup bugs let a qube crash the Qubes Devices widget or the file-copy error dialog through Pango 1.56.3. See the [denial-of-service proof][pango].

Most other third-party code on the paths from qubes into dom0 gets only checked, simple data (pixels, printable ASCII, display-safe text, audio samples) or data that dom0 authenticates first. The [audit notes][notes] list the other reachable bugs, which are only a denial of service, opt-in or without effect, and the checks that passed.

## What ran, and the result

| Run | Where | Result |
|---|---|---|
| The whole Template Manager (`qvm-template-gui`) with a stand-in UpdateVM and the official `qubes-manager` 4.3.25-1: a template with an SVG image, one with a PDF image, and one with Qt's test SVG for CVE-2026-6210 | bare metal | stays open for the SVG and the PDF; killed by SIGSEGV (exit 139) for the test SVG |
| The same steps with a draft of the fix | bare metal | stays open for all three |
| The same steps with the official package again, `rpm -V` clean | bare metal | killed by SIGSEGV (exit 139) for the test SVG |
| `qvm-template` with a stand-in UpdateVM, then the installed `Template` class and a label, as the Template Manager shows a description | Qubes OS in a virtual machine | the harmless SVG and PDF are laid out as images; the test SVG kills the process (signal 11) |
| Qt's test SVGs in the widgets these tools use, with the Qt builds of dom0 | container | CVE-2026-6210: SIGSEGV in a label, a message box and a text view; CVE-2025-10729: no crash, but writes into freed memory under valgrind in all three; CVE-2025-10728: SIGSEGV in a label |
| The firmware update path against OpenSSL's PKCS#7 bugs | bare metal | the path verifies with `openssl cms -verify`, so the PKCS#7 bugs aren't on it |

In the virtual machine, a description with an image makes the label as tall as the image, which shows that Qt decoded it. The harmless SVG grew the label from 211x187 to 260x251 pixels, the PDF from 212x187 to 281x246.

Bare-metal tests used a draft written during verification. The submitted patch ran live in a virtual machine with the official, patched and official packages ([proof][fix]). The bare-metal log omits a restore test from the same session that showed no result and listed other test qubes.

## Decisive lines

The whole Template Manager on bare metal ([log](evidence/verification/bare-metal-3arm-qvm-template-gui.log)):

```text
=== ARM 1: STOCK qubes-manager-4.3.25-1.fc41.noarch ===
[...]
TPL_GUI arm=arm1 mode=svg alive_after_select=True clean_close_rc=0
[...]
TPL_GUI arm=arm1 mode=pdf alive_after_select=True clean_close_rc=0
[...]
TPL_GUI arm=arm1 mode=cve6210 alive_after_select=False crashed_rc=139 stderr=Segmentation fault (core dumped)
=== ARM 2: PATCHED qubes-manager-4.3.25-1.1.test.fc41.noarch ===
[...]
TPL_GUI arm=arm2 mode=cve6210 alive_after_select=True clean_close_rc=0
[...]
=== ARM 3: REVERTED TO OFFICIAL SIGNED qubes-manager-4.3.25-1.fc41.noarch ===
[...]
rpm_V_after_revert_lines=0
TPL_GUI arm=arm3 mode=cve6210 alive_after_select=False crashed_rc=139 stderr=Segmentation fault (core dumped)
```

The description from the stand-in UpdateVM, through the real `qvm-template`, in the virtual machine ([log](evidence/live/live-upstream-input.log)):

```text
global updatevm (unchanged): sys-firewall
[...]
qvm-template exit 0
entry test-control-svg description chars 208
  child exit 0 (negative = killed by that signal) | QLabel sizeHint 219 251
entry test-qtsvg-cve-2026-6210 description chars 156
  child exit -11 (negative = killed by that signal) |
```

Qt's test SVG for CVE-2025-10729 in a label, under valgrind in the container ([log](evidence/verification/vg-qlabel-cve10729.log)):

```text
==7== Invalid write of size 8
==7==    at 0x716DD5D: QTransform::reset() (in /usr/lib64/libQt6Gui.so.6.8.3)
==7==    by 0xD6934E6: QSvgPattern::calculateAppliedTransform(QTransform&, QRectF, QSize) (in /usr/lib64/libQt6Svg.so.6.8.3)
[...]
==7==  Address 0xc116cb8 is 712 bytes inside a block of size 800 free'd
==7==    at 0x484ABB8: operator delete(void*, unsigned long) (vg_replace_malloc.c:1181)
==7==    by 0xD67F748: QSvgHandler::startElement(QString const&, QXmlStreamAttributes const&) (in /usr/lib64/libQt6Svg.so.6.8.3)
[...]
==7== ERROR SUMMARY: 1550 errors from 50 contexts (suppressed: 0 from 0)
```

The message box and the text view give the same kinds of invalid reads and writes ([message box](evidence/verification/vg-qmessagebox-cve10729.log), [text view](evidence/verification/vg-qtextedit-cve10729.log)). A harmless SVG gives none ([log](evidence/verification/vg-qlabel-benign.log)).

## Setup

| Machine | Qubes OS | dom0 kernel | Xen | KSM | Used for |
|---|---|---|---|---|---|
| Bare metal, first machine | 4.3.2 | 6.18.66-2 | 4.19.6 | off | inventory, changelogs, linked libraries, the OpenSSL check |
| Bare metal, second machine | 4.3.2 | 6.18.64-1 | 4.19.6 | off | the Template Manager runs |
| Virtual machine under KVM | 4.3.2 | 6.18.66-2 | 4.19.6 | off in dom0, on at the host | inventory, the `qvm-template` runs |
| Container: Fedora 41 with dom0's package versions | | | | on at the host | Qt test inputs, valgrind |

All three dom0s used these builds. The container matched their Qt and PyQt6 builds.

| Package | Version |
|---|---|
| qubes-manager | 4.3.25-1.fc41 |
| qubes-core-admin-client | 4.3.36-1.fc41 |
| qt6-qtbase | 6.8.3-2.fc41 |
| qt6-qtsvg | 6.8.3-1.fc41 |
| qt6-qtpdf | 6.8.3-1.fc41 |
| python3-pyqt6 | 6.8.1-1.fc41 |

The [first bare-metal machine](inventory/facts-bare-metal-dom0.txt) has 1372 packages, the [virtual machine](inventory/facts-nested-dom0.txt) 1369, and 1346 versions are the same on both ([differences](inventory/host-differences.md)). Another test had installed its own libvirt build on the first machine, and libvirt never sees qube data.

The stand-in UpdateVM was a throwaway qube whose `qubes.TemplateSearch` service returned test templates. In the virtual machine only `qvm-template --updatevm` used it, the system's UpdateVM stayed `sys-firewall`, and the qube was removed after each run. On bare metal it was set as the UpdateVM for the run. Nothing in this audit measures time or memory, so KSM doesn't affect the results.

## How the audit worked

The inventory lists every installed package with its hash, signer and repository ([`inventory/`](inventory)). The archived Fedora 41 updates repository was last changed on 15 December 2025, and Qubes rebuilds 24 Fedora packages for dom0, none of them Qt, Pango or FreeType ([Fedora 41 status](inventory/fedora41-eol-and-qubes-rebuilds.md)).

The audit [classified 893 source packages](classification) by how they handle qube data. [`paths.md`](classification/paths.md) lists the paths into dom0 and their triggers.

| Class | Meaning | Packages |
|---|---|---|
| a | parses or renders data that a qube controls, in a default setup | 61 |
| b | the same, only in an opt-in setup or a rarely used action | 21 |
| c* | sees data from a qube only after Qubes authenticated it | 34 |
| c | never sees qube data | 736 |
| qubes | Qubes code, audited elsewhere | 38 |
| covered | Xen, the dom0 kernel, the stubdomain and fwupd-qubes, covered by other audits | 3 |

For the 82 packages in classes a and b, the audit checked every CVE that the Debian security tracker, the Fedora update notices, the Qt list of vulnerabilities or the Chromium records give. The [CVE table](cve/cve-table.tsv) gives evidence for all 1799 rows. See the [summary](cve/cve-table.md).

| Verdict | Rows |
|---|---|
| fixed in the installed build | 1185 |
| not affected | 92 |
| not fixed, but not used the way the bug needs | 458 |
| not fixed, not reachable from a qube | 27 |
| not fixed, reachability unclear or not shown, or no public description | 16 |
| not fixed, reachable, but only a denial of service, an opt-in setup, or no effect in this build | 4 |
| not fixed, reachable in principle, not tested | 13 |
| not fixed, reachable, tested | 4 |

## Reachable and unfixed

| Package in dom0 | CVE | Kind of bug | Here |
|---|---|---|---|
| Qt SVG 6.8.3 | CVE-2026-6210 | type confusion, heap overflow | tested: crash on bare metal, in the virtual machine and in the container |
| Qt SVG 6.8.3 | CVE-2025-10729 | use-after-free | tested: writes into freed memory under valgrind |
| Qt SVG 6.8.3 | CVE-2025-10728 | stack overflow | tested: crash in the container |
| Pango 1.56.3 | CVE-2026-147323 | stack buffer overflow | tested: abort; see [its own folder][pango] |
| Qt PDF 6.8.3 (PDFium with Chromium's security patches up to 134.0.6998.89) | CVE-2026-2648, CVE-2026-6305, CVE-2026-121113, CVE-2026-4455, CVE-2026-118345 | overflows and bad writes in PDFium's copies of OpenJPEG and Little CMS, its JPEG and its glyph code | the code before the fix is in Qt's copy; not tested |
| Qt SVG 6.8.3, Qt 6.8.3 | CVE-2026-8168, CVE-2025-5992, CVE-2026-16762, CVE-2026-131915 | stack exhaustion, denial of service, XML reader state | not tested |
| FreeType 2.13.3, brotli 1.1.0 | CVE-2026-23865, CVE-2026-49919, CVE-2026-95512, CVE-2026-111497 | font parsing, for fonts embedded in a PDF | not tested |

All rows but Pango sit on the path of the Template Manager and the backup and restore tools, so showing that text as plain text closes them at once. Pango is on the markup path of the Qubes Devices widget and of the file-copy error dialog, which have their own fixes.

## Corrections after verification

- The first run listed OpenSSL CVE-2026-22796 and CVE-2026-45447 as reachable on the opt-in firmware update path. That path verifies files with `openssl cms -verify` ([log](evidence/verification/openssl-cms-check-bare-metal-dom0.log)). Both bugs are in OpenSSL's PKCS#7 code. The advisory of [27 January 2026][ossl-jan] puts CVE-2026-22796 in `PKCS7_digest_from_attributes()`, and the one of [9 June 2026][ossl-jun] says that the CMS APIs are not affected by CVE-2026-45447. The tables now list both as not applicable. CVE-2026-35189, about certificates in such a file, stays listed as reachable in that opt-in setup, as a denial of service, not tested.
- The first run swapped the two Pango 1.58.3 commits. 8aa2f8e9 fixes CVE-2026-147323 in `pango-item.c`, and 25f693e3 fixes CVE-2026-147322 in `break.c`, as the [two diffs](evidence/upstream-sources) show.

## What was not tested

- No one tried to run code in dom0. The runs used only the public regression inputs of Qt and Pango and harmless images.
- The PDFium bugs have no public test inputs. Their rows rely on source comparison and a harmless PDF rendered by PDFium in both the virtual machine and the container.
- The runs in the virtual machine used the installed `Template` class and a label, not the whole Template Manager window, which ran on bare metal.
- Whether Python 3.13.9 fixes the 75 CPython rows is unknown. None involves code that handles qube data.
- Sixteen rows have an unclear or unshown reachability, or no public description.

## How to repeat

Use a test system. The scripts are in [`evidence/`](evidence).

- [`inv.sh`](evidence/inv.sh) reads the package inventory of dom0 without changing it.
- [`ldd.sh`](evidence/ldd.sh) lists the libraries of the dom0 programs that handle qube data.
- [`repometa.py`](evidence/repometa.py) downloads repository metadata for comparison with the inventory.
- [`container/Containerfile`](evidence/container/Containerfile) builds the Fedora 41 container with the Qt and Pango builds of dom0.
- [`container/run_tests.sh`](evidence/container/run_tests.sh) runs the Qt tests in the container. The Pango test sources are in [its folder][pango].
- [`live/run_transport_check.sh`](evidence/live/run_transport_check.sh) runs in dom0. It creates a throwaway qube with a stand-in template service and harmless images, runs `qvm-template` against it and removes the qube.
- [`live/run_upstream_input_check.sh`](evidence/live/run_upstream_input_check.sh) does the same with Qt's test SVG.
- [`verification/reproducers/`](evidence/verification/reproducers) has the stand-in service of the bare-metal run and the container scripts of the verification.

Neither dom0 script changes the system's UpdateVM. Only test labels changed for publication in the two `evidence/live/` stand-in services. The logs record the hashes of the originals.

## Files

| Path | Content |
|---|---|
| `inventory/` | packages with hashes, signers and repositories on both dom0s; the Fedora 41 status and the Qubes rebuilds |
| `classification/` | the class of each source package, and the paths that carry qube data |
| `cve/` | every CVE row with its verdict and evidence, and the PDFium fix commits |
| `evidence/live/` | the runs in the virtual machine, with their scripts |
| `evidence/container/` | the container runs of the first audit |
| `evidence/verification/` | the bare-metal runs, the container runs under valgrind and the OpenSSL check of the verification |
| `evidence/upstream-sources/` | the upstream source excerpts that the tables cite |

[adv]: ../../advisories/02-outside-threat-model-worth-fixing/83-MEDIUM-qubes-manager-qube-text-images-decoded-in-dom0.md
[fix]: ../QubesOS__qubes-manager__escape-rich-text-qube-strings/README.md
[notes]: ../../docs/audits/exp-u38-2026-12-14.md
[pango]: ../QubesOS__dom0__pango-markup-stack-overflow/README.md
[ossl-jan]: https://openssl-library.org/news/secadv/20260127.txt
[ossl-jun]: https://openssl-library.org/news/secadv/20260609.txt

Models used: finding (inventory, classification, CVE table, tests in the virtual machine and the container) by Claude Opus 5.5, with Gemini 4 Neon in some turns of a first attempt, verification and the bare-metal tests by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5, review of this text by GPT 6.3 Astra.

Written with AI assistance.
