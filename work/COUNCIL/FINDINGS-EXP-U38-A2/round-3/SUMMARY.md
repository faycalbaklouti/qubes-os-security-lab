# Council FINDINGS-EXP-U38-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 35 cuts applied, 1 not found | - | - | 64 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U38-A2/round-3/cut-docs-prose.patch` (35 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "dom0 also decodes images in that text with Qt SVG and Qt PDF. [Advisory 83](83-MEDIUM-qubes-manager-qube-text-images-decoded-in-dom0.md) describes that." WITH "dom0 also decodes images in that text with Qt SVG and Qt PDF ([Advisory 83](83-MEDIUM-qubes-manager-qube-text-images-decoded-in-dom0.md))."
- REPLACE "The UpdateVM writes the template descriptions and the error output of template operations, and a backup qube writes the error output of backups and restores." WITH "The UpdateVM supplies template descriptions and template operation errors. A backup qube supplies backup and restore errors."
- REPLACE "An `<img>` tag with a `data:` URL in it makes dom0 decode the image with Qt's image plugins, among them Qt SVG 6.8.3 and Qt PDF 6.8.3." WITH "An `<img>` tag with a `data:` URL makes dom0 decode the image with Qt plugins including Qt SVG 6.8.3 and Qt PDF 6.8.3."
- REPLACE "This works in a default installation, where the UpdateVM is `sys-firewall`." WITH "This works with the default UpdateVM, `sys-firewall`."
- REPLACE "A draft of the fix had the same three runs on bare metal." WITH "A draft underwent the same three runs on bare metal."
- REPLACE "Six more places show text from a qube the same way. The [end-to-end test][fix] counted magenta pixels after a stand-in qube embedded a test image in each place:" WITH "The [end-to-end test][fix] counted magenta pixels after a stand-in qube embedded a test image in each of seven places:"
- DELETE "The decoders lack these published fixes:"
- REPLACE "The crash on bare metal shows that an image from the qube reaches these decoders, and the container run shows a use-after-free with invalid writes in the same build of Qt SVG." WITH "The bare-metal crash confirms that the qube reaches the decoders. The container showed invalid writes to freed memory in the same Qt SVG build."
- REPLACE "Use the command-line tools in a dom0 terminal instead of the Template Manager and the backup and restore tools. For templates use `qvm-template`. For backups use `qvm-backup` and `qvm-backup-restore`." WITH "In a dom0 terminal, use `qvm-template` for templates instead of the Template Manager. Use `qvm-backup` and `qvm-backup-restore` instead of the graphical backup and restore tools."
- REPLACE "Going by the code, qrexec also filters escape characters from the output of the UpdateVM before it reaches the terminal." WITH "The code shows that qrexec also filters escape characters from UpdateVM output before it reaches the terminal."
- REPLACE "The links point at `qubes-manager` v4.3.25-1, the version in Qubes OS 4.3.2, which is also the head of `release4.3`." WITH "The links point to `qubes-manager` v4.3.25-1, shipped in Qubes OS 4.3.2 and at the head of `release4.3`."
- REPLACE "It holds for most of that code, with two exceptions, where code without fixes fails on text that a qube can send. In both, a Qubes tool passes text from a qube to a markup parser." WITH "It holds for most of that code. In two cases, a Qubes tool passes qube text to an unfixed markup parser that fails on it."
- REPLACE "Both bugs already have fixes, an open pull request for one and a patch in this tracker for the other." WITH "One fix is an open pull request, the other a patch in this tracker."
- DELETE "The verification refuted the first run's claim about OpenSSL on the firmware update path."
- REPLACE "The Pango crash. The overflow writes fixed values, and the stack protector stops the program, so only a crash was shown." WITH "The Pango overflow writes fixed values. The stack protector stops the program, so only a crash was shown."
- REPLACE "A compromised UpdateVM can stop updates anyway, by holding them back." WITH "A compromised UpdateVM can already withhold updates."
- REPLACE "The verification also found the same rich text in the output of failed template operations and in the backup and restore tools." WITH "Verification also found rich text in failed template operations and the backup and restore tools."
- REPLACE "The first run tested the installed `Template` class with a label in a virtual machine. The second ran the whole Template Manager on bare metal: the official package, a patched build, then the official package again." WITH "The first run tested the installed `Template` class and a label in a virtual machine. The second ran the whole Template Manager on bare metal with the official, patched and official packages in order."
- REPLACE "The verification reproduced the container crash on bare metal with `zenity`, as the file-copy error dialog calls it." WITH "The same `zenity` call used by the file-copy error dialog reproduced the container crash on bare metal."
- REPLACE "Xen, the dom0 kernel, the stubdomain and the code of Qubes itself, which other audits cover." WITH "Xen, the dom0 kernel, the stubdomain and Qubes code, covered by other audits."
- REPLACE "On two paths, such code fails on text that a qube can send. Both start in a Qubes tool that passes text from the qube to a markup parser." WITH "On two paths, such code fails when a Qubes tool passes qube text to a markup parser."
- REPLACE "The Template Manager and the backup and restore tools show text from the UpdateVM or from a backup qube as Qt rich text." WITH "The Template Manager and the backup and restore tools show text from the UpdateVM or a backup qube as Qt rich text."
- REPLACE "In the virtual machine, a description with an image makes the label as tall as the image, which shows that Qt decoded it." WITH "In the virtual machine, the label grew to the image height, showing that Qt decoded it."
- REPLACE "Bare-metal tests used a draft written during verification." WITH "Bare-metal tests used a draft."
- REPLACE "The message box and the text view give the same kinds of invalid reads and writes" WITH "The message box and text view show similar invalid reads and writes"
- REPLACE "The archived Fedora 41 updates repository was last changed on 15 December 2025, and Qubes rebuilds 24 Fedora packages for dom0, none of them Qt, Pango or FreeType" WITH "The Fedora 41 updates archive last changed on 15 December 2025. Qubes rebuilds 24 Fedora packages for dom0, excluding Qt, Pango and FreeType"
- REPLACE "For the 82 packages in classes a and b, the audit checked every CVE that the Debian security tracker, the Fedora update notices, the Qt list of vulnerabilities or the Chromium records give." WITH "For the 82 packages in classes a and b, the audit checked every CVE listed by the Debian security tracker, Fedora update notices, Qt vulnerability list or Chromium records."
- REPLACE "Pango is on the markup path of the Qubes Devices widget and of the file-copy error dialog, which have their own fixes." WITH "The Qubes Devices widget and file-copy error dialog use Pango for markup and have separate fixes."
- REPLACE "Sixteen rows have an unclear or unshown reachability, or no public description." WITH "Sixteen rows lack clear evidence of reachability or a public description."
- REPLACE "The Pango test sources are in [its folder][pango]." WITH "See the [Pango test sources][pango]."
- REPLACE "Two known bugs in Qubes code pass text from a qube to Pango as markup. One is in the Qubes Devices widget, which shows the names of USB devices that way" WITH "Two known Qubes bugs pass qube text to Pango as markup. The Qubes Devices widget does this with USB device names"
- REPLACE "The other is in the file-copy error dialog of dom0, which shows a file name from the qube." WITH "The file-copy error dialog in dom0 does this with a file name from the qube."
- REPLACE "The container tests for `zenity` used a separate Fedora 41 image. Its definition isn't included." WITH "The `zenity` tests used a separate Fedora 41 container image whose definition isn't included."
- REPLACE "The test called `zenity` directly, without staging a failed copy to a qube that sends such a file name." WITH "The test called `zenity` directly without staging a failed copy to a qube sending such a file name."
- REPLACE "The restore lines in that log show no result: the script ended the restore tool (`rc=-15`) while it was still open at a dialog." WITH "The restore run was inconclusive: the script stopped the tool (`rc=-15`) with a dialog still open."

### Reader

1. The audit checks whether untrusted qubes can reach third-party code in dom0 that stopped receiving Fedora updates. It found a security issue in how Qubes Manager displays text and a separate Pango crash affecting two other tools.

2. On Qubes OS 4.3.2, a compromised UpdateVM or backup qube can make dom0 decode images embedded in text when users select a template or encounter an operation error. The Template Manager crashed on bare metal. A container with the same Qt builds showed writes to freed memory. Code execution wasn't tested. The Pango issue can crash the Qubes Devices widget or file-copy error dialog.

3. The change adds an advisory, audit notes and two proof pages, and links the new advisory from Advisory 36. It documents a proposed fix that displays qube-supplied text as plain text in seven places. The upstream PR was closed without merging, and no released package contains the fix.

4. Displaying the text literally prevents Qt from invoking image decoders on it. That addresses several known parser bugs at once without waiting for individual library updates. The existing markup fixes address the Pango crash separately.

5. I'd check three things before merging:
   - Does Advisory 36's existing “Fixed by HTML-escaping” wording refer to an unreleased patch? It reads as though users already have the fix.
   - Does the evidence justify calling the Pango crashes confirmed in both applications? The tests used a standalone label and a direct `zenity` invocation.
   - Is the command-line workaround verified for backup and restore as well as template operations? The advisory recommends all three but says the workaround wasn't tested separately.

6. I would have skipped these sentences on a first pass:
   - “Fonts in such a PDF go to FreeType.”
   - “Where the runs disagree, the independent second run takes precedence.”
   - “The first run swapped the upstream commits: 8aa2f8e9 fixes CVE-2026-147323, and 25f693e3 fixes CVE-2026-147322.”
   - “Nothing here measures time or memory, so KSM doesn't affect the results.”
   - “Another test had installed its own libvirt build on the first machine, and libvirt never sees qube data.”
   - “The bare-metal log also includes a shorter Template Manager run from that session.”
   - “Written with AI assistance.”

7. There's no collapsed “Testing and verification” section in the supplied text. I'd open one to check which results came from the submitted patch, which came from the earlier draft, and which came from isolated library tests. The visible tables already answer much of that.
