# Template Manager and backup tools: dom0 decodes images that other qubes put in their text

Security grounds: an attacker who has compromised the UpdateVM, or a qube that stores backups, can make dom0 decode images of its choice. The UpdateVM writes the template descriptions and the error output of template operations, and a backup qube writes the error output of backups and restores. The Template Manager and the backup and restore tools in dom0 lay out this text as Qt rich text. An `<img>` tag with a `data:` URL in it makes dom0 decode the image with Qt's image plugins, among them Qt SVG 6.8.3 and Qt PDF 6.8.3. Both lack published fixes for memory-safety bugs, and Fedora 41, the base of dom0, gets no more updates. So the attacker can attempt to exploit these bugs across the boundary between a qube and dom0.

This works in a default installation, where the UpdateVM is `sys-firewall`. The user has to select a template in the Template Manager, or see a template operation, a backup or a restore fail. On Qubes OS 4.3.2, dom0 drew SVG and PDF images from a stand-in UpdateVM and SVG images from a stand-in backup qube. On bare metal, an SVG from Qt's own tests crashed the Template Manager. Nobody tried to run code in dom0.

Until a fixed `qubes-manager` is released, install templates and handle backups with the command-line tools ([Workaround](#workaround)). The fix shows the text from other qubes as plain text ([Fix state](#fix-state)).

| | |
|---|---|
| **Classification** | Folder `02`, MEDIUM (`sec:mid`): data from a qube reaches image decoders in dom0 that have known, unfixed memory-corruption bugs. Under valgrind, with the Qt builds of dom0, one of them showed a use-after-free with invalid writes. That makes it more than a denial of service. Only a crash was shown in dom0, so it falls below the QSB bar of this tracker. |
| **Affected version** | Qubes OS 4.3.2 with `qubes-manager` 4.3.25-1, tested. Upstream `main` and `release4.3` had the same code on 16 December 2026. |
| **How it was proven** | The submitted patch ran live in a virtual machine: official package, patched build, official package again. A draft of the fix had the same three runs on bare metal. Qt's test inputs: under valgrind in a container with the Qt builds of dom0. |
| **Verified fix** | One commit in `qubes-manager` that shows text from other qubes as plain text in all seven places. |
| **Upstream** | Pull request [QubesOS/qubes-manager#488][pr488], closed without being merged on 15 December 2026. |

See the [audit logs][audit], the [fix and its test logs][fix] and the [audit notes][notes].

## Impact

When the user selects a template, Qt lays out the bold labels from dom0 and the description from the UpdateVM as rich text. For an `<img>` tag with a `data:` URL, Qt decodes the embedded data with the first image plugin that recognizes it. Qt in dom0 lists 16 image format names, among them PDF, SVG, PNG, JPEG and GIF ([log][formats]). `python3-pyqt6`, which the Qubes tools use, requires Qt PDF, so the PDF plugin is always installed. Fonts in such a PDF go to FreeType.

Six more places show text from a qube the same way. The [end-to-end test][fix] counted magenta pixels after a stand-in qube embedded a test image in each place:

| Place | Text from | Official package | With the fix |
|---|---|---|---|
| Template description | UpdateVM | SVG and PDF image drawn | text |
| Output of a failed template installation | UpdateVM | image drawn | text |
| "Failed to fetch template list" box | UpdateVM | text | text |
| "Backup error" box | backup qube | image drawn | text |
| "Restore error!" box | backup qube | image drawn | text |
| "Restore qubes" result box | backup qube | image drawn | text |
| Restore log | backup qube | image drawn | text |

The "Failed to fetch template list" box shows plain text with the official package too. Qt guesses the format of a message box from its first line, which dom0 writes there.

The decoders lack these published fixes:

| Code in dom0 | Fix it lacks | Shown here |
|---|---|---|
| Qt SVG 6.8.3 | CVE-2026-6210: type confusion and heap overflow | the Template Manager crashed with SIGSEGV |
| Qt SVG 6.8.3 | CVE-2025-10729: use-after-free | writes into freed memory under valgrind, in a label, a message box and a text view |
| Qt SVG 6.8.3 | CVE-2025-10728: stack overflow | crash in the container |
| Qt PDF 6.8.3 (PDFium with Chromium's security patches up to 134.0.6998.89) | CVE-2026-2648, CVE-2026-6305, CVE-2026-121113, CVE-2026-4455, CVE-2026-118345: overflows and bad writes in its OpenJPEG, Little CMS, JPEG and glyph code | the code before the fix is in Qt's copy; not tested |

The audit lists [eight more untested CVEs on this path][reach]. The crash on bare metal shows that an image from the qube reaches these decoders, and the container run shows a use-after-free with invalid writes in the same build of Qt SVG. Effects beyond a crash in dom0 weren't tested.

## Am I affected?

In dom0:

```sh
rpm -q qubes-manager qt6-qtsvg qt6-qtpdf
```

On Qubes OS 4.3.2 this prints:

```text
qubes-manager-4.3.25-1.fc41.noarch
qt6-qtsvg-6.8.3-1.fc41.x86_64
qt6-qtpdf-6.8.3-1.fc41.x86_64
```

No `qubes-manager` release has the fix yet, so with these packages the Template Manager and the backup and restore tools decode such images.

## Workaround

Use the command-line tools in a dom0 terminal instead of the Template Manager and the backup and restore tools. For templates use `qvm-template`. For backups use `qvm-backup` and `qvm-backup-restore`. For example:

```sh
qvm-template list --available
qvm-template install <TEMPLATE_NAME>
```

They print the same text in the terminal, where no image decoder runs. Going by the code, qrexec also filters escape characters from the output of the UpdateVM before it reaches the terminal. The workaround wasn't tested separately.

## Verify the fix

With the patch, the Template Manager shows an `<img>` tag in a description as text instead of drawing the image. On a test system, the [scripts][fix] install stand-in services with a harmless image in the UpdateVM and a backup qube, then compare the screen with both packages.

## Fix state

[QubesOS/qubes-manager#488][pr488] shows the text from other qubes as plain text in all seven places. It was opened on 15 December 2026 and closed the same day without being merged, with a request for a much shorter description. On 16 December 2026 upstream `main` and `release4.3` still had the old code. The [proof folder][fix] has the patch for `main`, its backport to 4.3.25-1, the CI runs and the live test with the official, patched and official packages in that order.

[Advisory 36][a36] covers formatting and link spoofing in the same places.

## Technical details

The links point at `qubes-manager` v4.3.25-1, the version in Qubes OS 4.3.2, which is also the head of `release4.3`.

| What happens | Code |
|---|---|
| The Template Manager appends the description from the UpdateVM to the rich text of a template | `Template.description`, [qvm_template_gui.py, line 214][desc]; shown with `setText()` at [line 740][desc2] |
| A failed template operation shows its output as HTML | [qvm_template_gui.py, lines 624-626][inst] |
| The "Failed to fetch template list" box adds the error output to a line that dom0 writes | [qvm_template_gui.py, lines 819-823][fetch] |
| The backup tool shows errors in a message box | [backup.py, lines 451-454][backup] |
| The restore tool shows backup read errors in the "Restore error!" box | [restore.py, lines 204-205][rerr] |
| It joins restore errors with `<br />` and shows them in the "Restore qubes" box and its log | [restore.py, lines 72-80][rmsg], [lines 266-267][rres] |
| The restore log appends each record as rich text | [restore.py, lines 280-290][rlog] |

## What was not tested

- Code execution in dom0.
- The PDFium bugs, which have no public test inputs.
- Image formats other than SVG and PDF.
- The fix for `main` on a live system. It ran only in CI because it requires Qubes OS 4.4 packages.

[pr488]: https://github.com/QubesOS/qubes-manager/pull/488
[audit]: ../../proofs/QubesOS__dom0__fedora41-third-party-fix-gaps/README.md
[fix]: ../../proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/README.md
[notes]: ../../docs/audits/exp-u38-2026-12-14.md
[formats]: ../../proofs/QubesOS__dom0__fedora41-third-party-fix-gaps/evidence/live/live-transport.log
[reach]: ../../proofs/QubesOS__dom0__fedora41-third-party-fix-gaps/README.md#reachable-and-unfixed
[a36]: 36-LOW-qubes-manager-richtext-escaping-and-firewall-editor-fixes.md
[desc]: https://github.com/QubesOS/qubes-manager/blob/15f8d8e193098c703ccc703bbf59cc2861ac139f/qubesmanager/qvm_template_gui.py#L214
[desc2]: https://github.com/QubesOS/qubes-manager/blob/15f8d8e193098c703ccc703bbf59cc2861ac139f/qubesmanager/qvm_template_gui.py#L740
[inst]: https://github.com/QubesOS/qubes-manager/blob/15f8d8e193098c703ccc703bbf59cc2861ac139f/qubesmanager/qvm_template_gui.py#L624-L626
[fetch]: https://github.com/QubesOS/qubes-manager/blob/15f8d8e193098c703ccc703bbf59cc2861ac139f/qubesmanager/qvm_template_gui.py#L819-L823
[backup]: https://github.com/QubesOS/qubes-manager/blob/15f8d8e193098c703ccc703bbf59cc2861ac139f/qubesmanager/backup.py#L451-L454
[rmsg]: https://github.com/QubesOS/qubes-manager/blob/15f8d8e193098c703ccc703bbf59cc2861ac139f/qubesmanager/restore.py#L72-L80
[rerr]: https://github.com/QubesOS/qubes-manager/blob/15f8d8e193098c703ccc703bbf59cc2861ac139f/qubesmanager/restore.py#L204-L205
[rres]: https://github.com/QubesOS/qubes-manager/blob/15f8d8e193098c703ccc703bbf59cc2861ac139f/qubesmanager/restore.py#L266-L267
[rlog]: https://github.com/QubesOS/qubes-manager/blob/15f8d8e193098c703ccc703bbf59cc2861ac139f/qubesmanager/restore.py#L280-L290

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Gemini 4 Carbon, patch by Claude Fable 5.2, review of the patch by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Opus 5.5, review of this text by GPT 6.3 Astra.

Written with AI assistance.
