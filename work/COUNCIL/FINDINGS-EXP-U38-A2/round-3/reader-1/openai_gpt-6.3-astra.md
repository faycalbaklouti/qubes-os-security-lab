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
