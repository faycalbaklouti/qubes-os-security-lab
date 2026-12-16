# Council FINDINGS-EXP-U38-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 39 cuts applied, 2 not found | - | - | 57 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U38-A2/round-1/cut-docs-prose.patch` (39 cuts applied, 2 not found in the text).

### Cuts

- REPLACE "The same text can also carry images, which dom0 then decodes with Qt SVG and Qt PDF." WITH "dom0 also decodes images in that text with Qt SVG and Qt PDF."
- REPLACE "The proof folders of the [audit][audit] and of the [fix][fix] have the runs and logs, and the [audit notes][notes] tell how the finding came up." WITH "See the [audit logs][audit], [fix and test logs][fix] and [audit notes][notes]."
- REPLACE "The Template Manager shows a template as rich text: labels in bold that dom0 writes, then the description from the UpdateVM. When the user selects the template, Qt lays out that text." WITH "When the user selects a template, Qt lays out dom0's bold labels and the UpdateVM's description as rich text."
- REPLACE "Six more places show text from a qube the same way. The end-to-end test of the fix put a magenta test image in the text of a stand-in qube for each place, and counted its pixels on the screen ([proof][fix]):" WITH "The [end-to-end test][fix] counted magenta pixels on screen after a stand-in qube supplied a test image in each of seven places:"
- REPLACE "Eight more rows on this path are in the [list of reachable and unfixed CVEs][reach] of the audit, none of them tested." WITH "The audit lists [eight more untested CVEs on this path][reach]."
- DELETE "The crash shows that the qube's image reaches the decoder."
- REPLACE "The SVG and PDF decoders are the plugins `libqsvg.so` and `libqpdf.so` of Qt." WITH "Qt decodes SVG with `libqsvg.so` and PDF with `libqpdf.so`."
- REPLACE "Use the command-line tools in a dom0 terminal instead of the Template Manager and the backup and restore tools. For templates use `qvm-template`. For backups use `qvm-backup` and `qvm-backup-restore`." WITH "In a dom0 terminal, use `qvm-template` for templates and `qvm-backup` and `qvm-backup-restore` for backups and restores."
- DELETE "No `qubes-manager` release has the fix yet."
- REPLACE "On a test system, the scripts in the [proof folder of the fix][fix] install stand-in services with a harmless test image in the UpdateVM and in a backup qube. They then compare the screen with both packages." WITH "On a test system, the [scripts][fix] install stand-in services with a harmless image in the UpdateVM and a backup qube, then compare the screen with both packages."
- REPLACE "The patch for `main` and its backport to 4.3.25-1 are in the [proof folder of the fix][fix]. So are the CI runs and the live test with the official package, the patched one and the official one again." WITH "The [proof folder][fix] contains the `main` patch, its 4.3.25-1 backport, CI runs and the live test with the official, patched and official packages in that order."
- REPLACE "The earlier advisory [36][a36] covers the same places as a formatting and link spoofing issue." WITH "[Advisory 36][a36] covers formatting and link spoofing in the same places."
- REPLACE "The backup tool puts the error of the backup in a message box" WITH "The backup tool shows errors in a message box"
- REPLACE "The restore log appends each record of the restore as rich text" WITH "The restore log appends each record as rich text"
- REPLACE "The package of the fix for `main` on a live system, because it needs Qubes OS 4.4 packages. Its code ran in the CI jobs only." WITH "The `main` fix ran only in CI because it needs Qubes OS 4.4 packages."
- REPLACE "This audit checked that statement, package by package, against the third-party code in dom0 that handles data from qubes." WITH "The audit checked each third-party package in dom0 that handles qube data against that claim."
- DELETE "That is the one security issue."
- REPLACE "The verification refuted one claim of the first run, about OpenSSL on the firmware update path." WITH "Verification refuted the initial OpenSSL finding on the firmware update path."
- REPLACE "An independent second run verified the first. Where the runs disagree, these pages follow the second run." WITH "These pages use the independent second run's results where the two runs disagree."
- REPLACE "Scope. The first run found the template description. The second also found the output of failed template operations and the backup and restore tools. The fix covers seven places." WITH "Scope. Beyond template descriptions, verification found failed template operations and the backup and restore tools affected. The fix covers seven places."
- REPLACE "Pango, live. The first run showed the crash only in a container. The second showed it on bare metal with `zenity`, as the file-copy error dialog calls it." WITH "Pango, live. Verification reproduced the container crash on bare metal with `zenity` as the file-copy error dialog calls it."
- REPLACE "The tables in the [audit's proof folder][audit] carry the corrected text." WITH "See the [corrected audit tables][audit]."
- REPLACE "The [paths that carry qube data into dom0][paths] and the [CVE table][cvetsv] give the basis of each result." WITH "Sources: [qube data paths into dom0][paths] and [CVE table][cvetsv]."
- REPLACE "The Pango crash adds nothing that the open items don't fix." WITH "The open fixes also prevent the Pango crash."
- DELETE "This folder is the record of an audit of the third-party packages in dom0 that handle data from qubes, and of the published fixes that they lack."
- REPLACE "The [advisory][adv] describes the issue for users. The [proof folder of the fix][fix] has the patch and its end-to-end test." WITH "See the [user advisory][adv] and the [patch and end-to-end test][fix]."
- REPLACE "The [audit notes][notes] list the exceptions and what was checked and found clean." WITH "The [audit notes][notes] list exceptions and checks that passed."
- REPLACE "The draft fix on bare metal was written during the verification. It isn't the patch that was sent upstream, which the [proof folder of the fix][fix] tests with three arms of its own." WITH "The bare-metal test used a draft written during verification. The [upstream patch][fix] had a separate three-arm test."
- REPLACE "All three dom0s had the same builds of the packages that matter here. The container had the same Qt and PyQt6 builds." WITH "All three dom0s used the builds below. The container matched their Qt and PyQt6 builds."
- REPLACE "Each of the 893 source packages got a class by what it does with qube data ([`classification/`](classification)). The paths that carry qube data into dom0, with their triggers, are in [`paths.md`](classification/paths.md)." WITH "The audit [classified 893 source packages](classification) by how they handle qube data. [`paths.md`](classification/paths.md) lists the paths into dom0 and their triggers."
- REPLACE "A second, independent run verified the first one and corrected two statements. The tables in this folder carry the corrected text." WITH "The tables include two corrections from an independent second run."
- REPLACE "For the 75 CPython rows, whether Python 3.13.9 has the fix was not determined. None of them is in code that handles qube data." WITH "The audit didn't establish whether Python 3.13.9 fixes the 75 CPython entries. None involves code that handles qube data."
- REPLACE "The two stand-in services in `evidence/live/` differ from the copies that ran, whose hashes the logs record, only in the test labels, which were changed for publication." WITH "Only the test labels changed for publication in the two `evidence/live/` services. The logs record the hashes of the originals."
- REPLACE "The text layout library in dom0 aborts the program that uses it when it lays out a span of markup with about 30 font features and letter spacing. The library is Pango 1.56.3, and the bug is CVE-2026-147323." WITH "In dom0, Pango 1.56.3 aborts the calling program when it lays out a markup span with about 30 font features and letter spacing (CVE-2026-147323)."
- REPLACE "The fixes that escape the markup close this crash too, so nothing new was sent upstream." WITH "The existing markup fixes prevent this crash, so no new report went upstream."
- REPLACE "The Pango and label tests in [`container/`](container) ran in the container that the [Containerfile of the audit][containerfile] builds, with its [`run_tests.sh`][runtests]." WITH "The [Pango and label tests](container) used the audit's [Containerfile][containerfile] and [`run_tests.sh`][runtests]."
- REPLACE "The `zenity` runs in a container used the verification's own Fedora 41 image, whose definition isn't in this folder." WITH "The `zenity` container tests used a separate Fedora 41 image whose definition isn't included."
- REPLACE "The file-copy dialog ran as a direct `zenity` call. A failed copy to a qube that sends such a file name was not set up." WITH "The test called `zenity` directly without staging a failed copy to a qube that sends such a file name."
- REPLACE "The bare-metal log also holds a first, shorter Template Manager run of that session, and the [audit's folder][audit] has the complete run." WITH "The bare-metal log includes a shorter Template Manager run from that session. The [audit folder][audit] has the full run."

### Reader

1. The audit checks whether qubes can reach third-party code in dom0 that no longer receives Fedora security fixes. It found that the Template Manager and backup tools decode images supplied by other qubes, and that two existing markup bugs can trigger crashes in Pango.

2. On Qubes OS 4.3.2, a compromised UpdateVM or backup qube can make dom0 process images with vulnerable Qt decoders when a user selects a template or encounters an operation error. The Template Manager crashed on bare metal. Code execution wasn't demonstrated. The separate Pango finding concerns crashes in the Devices widget and file-copy error dialog.

3. The change adds an advisory, audit notes and two proof pages, and links the new advisory from Advisory 36. It documents a proposed fix that treats qube-supplied text as plain text in seven places. The upstream PR was closed without merging.

4. Treating the input as plain text removes the reason to invoke image decoders in the first place. It covers several known decoder bugs at once without relying on Fedora to update the affected libraries.

5. Before merging, I'd ask:

   - Why does the audit proof say only one path reaches unfixed code when the audit notes identify two?
   - Does Advisory 36's existing “Fixed” wording imply that users already have protection against the image-decoding issue?
   - Which results establish that the submitted backport prevents the crash, as distinct from the draft that underwent the bare-metal crash test?
   - Does the `sec:mid` classification rest on the demonstrated exposure of vulnerable decoders, or on an effect beyond denial of service? The distinction matters given the Pango classification.
   - Can the command-line workaround be tested before recommending it to users?

6. I skimmed or would have skipped these sentences because they repeat information already given or describe the audit process rather than the result:

   > Qt decodes SVG with `libqsvg.so` and PDF with `libqpdf.so`.

   > These pages use the independent second run's results where the two runs disagree.

   > The first run swapped the two upstream commits.

   > The fix covers seven places.

   > See the [corrected audit tables][audit].

   > Nothing here measures time or memory, so KSM doesn't affect the results.

   > Nothing in this audit measures time or memory, so KSM doesn't affect the results.

   > The tables include two corrections from an independent second run.

   > The bare-metal log includes a shorter Template Manager run from that session.

   > The [audit folder][audit] has the full run.

7. Yes. I'd want to distinguish the crash test on the draft from the tests on the submitted fix, and see which results came from actual applications rather than individual widgets. There is no collapsed “Testing and verification” section in the supplied text; the evidence is already visible across the proof pages.
