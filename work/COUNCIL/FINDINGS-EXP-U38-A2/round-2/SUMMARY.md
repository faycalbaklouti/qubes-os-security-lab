# Council FINDINGS-EXP-U38-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 37 cuts applied, 0 not found | - | - | 59 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U38-A2/round-2/cut-docs-prose.patch` (37 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "which was closed without being merged, so no release has it." WITH "which closed unmerged, so no release has it."
- REPLACE "The fix shows the text from other qubes as plain text ([Fix state](#fix-state))." WITH "The [fix](#fix-state) displays qube text literally."
- REPLACE "A crash was shown and code execution wasn't, which keeps it below the QSB bar of this tracker." WITH "Only a crash was shown in dom0, so it falls below this tracker's QSB bar."
- REPLACE "The patch that was sent: live in a virtual machine, with the official package, the patched build and the official package again. A draft of the same fix: the same three runs on bare metal." WITH "The submitted patch ran live in a virtual machine: official package, patched build, official package again. A draft underwent the same tests on bare metal."
- REPLACE "One commit in `qubes-manager` that shows text from other qubes as plain text in all seven places." WITH "One `qubes-manager` commit displays qube text literally in all seven places."
- REPLACE "The [end-to-end test][fix] counted magenta pixels on the screen after a stand-in qube put a test image in the text of each place:" WITH "The [end-to-end test][fix] counted magenta pixels after a stand-in qube embedded a test image in each place:"
- REPLACE "Whether one of these bugs allows more than a crash in dom0 wasn't tested." WITH "Effects beyond a crash in dom0 weren't tested."
- REPLACE "With the patch from the pull request installed, the Template Manager shows an `<img>` tag in a description as text instead of drawing the image." WITH "With the patch, the Template Manager displays an `<img>` tag in a description literally instead of drawing the image."
- REPLACE "It was opened on 15 December 2026 and closed the same day without being merged, with a request for a much shorter description." WITH "It opened on 15 December 2026 and closed unmerged that day with a request for a much shorter description."
- REPLACE "The restore tool shows the error of reading the backup in the" WITH "The restore tool shows backup read errors in the"
- REPLACE "It joins the errors of the restore with `<br />` and shows them in the" WITH "It joins restore errors with `<br />` and shows them in the"
- REPLACE "It ran only in CI, because its package needs Qubes OS 4.4 packages." WITH "It ran only in CI because it requires Qubes OS 4.4 packages."
- REPLACE "That is the one security issue, and it has an [advisory][adv]." WITH "This is the audit's [only security issue][adv]."
- REPLACE "The other exception makes no security claim: dom0's Pango 1.56.3 turns two known markup bugs into crashes, and fixes for both bugs are already open." WITH "The other exception is a denial of service: dom0's Pango 1.56.3 turns two known markup bugs into crashes. Both fixes are open."
- REPLACE "These pages use the results of the independent second run where the two runs disagree." WITH "Where the runs disagree, the independent second run takes precedence."
- REPLACE "The first run had the two upstream commits the wrong way round:" WITH "The first run swapped the upstream commits:"
- REPLACE "Beyond the template description, the verification found the output of failed template operations and the backup and restore tools affected." WITH "Verification also found affected text in failed template operations and the backup and restore tools."
- REPLACE "The first run tested the installed `Template` class with a label, in a virtual machine." WITH "The first run tested the installed `Template` class with a label in a virtual machine."
- REPLACE "The security issue went to the project as [QubesOS/qubes-manager#488][pr488] on 15 December 2026." WITH "The security issue was reported as [QubesOS/qubes-manager#488][pr488] on 15 December 2026."
- REPLACE "The other path is the known markup bug of the Qubes Devices widget and of the file-copy error dialog. Through it, a qube can crash them with a bug in Pango 1.56.3, a denial of service that [its own folder][pango] describes." WITH "Known markup bugs let a qube crash the Qubes Devices widget or the file-copy error dialog through Pango 1.56.3. See the [denial-of-service proof][pango]."
- REPLACE "The bare-metal test used a draft of the fix written during verification. The patch that was sent upstream had its own live test in a virtual machine, with the official, patched and official packages ([proof][fix])." WITH "Bare-metal tests used a draft written during verification. The submitted patch ran live in a virtual machine with the official, patched and official packages ([proof][fix])."
- REPLACE "The bare-metal log leaves out the lines of a restore test in the same session, which showed no result and listed other test qubes." WITH "The bare-metal log omits a restore test from the same session that showed no result and listed other test qubes."
- REPLACE "All three dom0s used the builds below. The container matched their Qt and PyQt6 builds." WITH "All three dom0s used these builds. The container matched Qt and PyQt6."
- REPLACE "The [CVE table](cve/cve-table.tsv) has 1799 rows, each with its evidence, and [`cve-table.md`](cve/cve-table.md) sums them up." WITH "The [CVE table](cve/cve-table.tsv) gives evidence for all 1799 rows. See the [summary](cve/cve-table.md)."
- REPLACE "The first run had the two Pango 1.58.3 commits the wrong way round." WITH "The first run swapped the two Pango 1.58.3 commits."
- REPLACE "The tables now have them the right way round." WITH "The tables now reflect this correction."
- REPLACE "The PDFium bugs have no public test inputs. Their rows rest on a comparison of the source and on a harmless PDF, which PDFium rendered in the virtual machine and in the container." WITH "The PDFium bugs have no public test inputs. Their rows rely on source comparison and a harmless PDF rendered by PDFium in both the virtual machine and the container."
- REPLACE "The audit didn't establish whether Python 3.13.9 fixes the 75 CPython rows. None of them involves code that handles qube data." WITH "Whether Python 3.13.9 fixes the 75 CPython rows is unknown. None involves code that handles qube data."
- REPLACE "reads the package inventory of a dom0 and changes nothing." WITH "reads dom0's package inventory without changing it."
- REPLACE "downloads the repository metadata that the inventory is compared against." WITH "downloads repository metadata for comparison with the inventory."
- REPLACE "The two scripts for dom0 leave the system's UpdateVM setting alone." WITH "Neither dom0 script changes the system's UpdateVM."
- REPLACE "Only the test labels changed for publication in the two stand-in services in `evidence/live/`." WITH "Only test labels changed for publication in the two `evidence/live/` stand-in services."
- REPLACE "Pango 1.56.3 in dom0 aborts the program that uses it when it lays out a markup span with about 30 font features and letter spacing (CVE-2026-147323)." WITH "Pango 1.56.3 in dom0 aborts its caller when laying out a markup span with about 30 font features and letter spacing (CVE-2026-147323)."
- REPLACE "The overflow writes fixed values, and the stack protector stops the process, so the effect shown is a crash." WITH "The overflow writes fixed values. The stack protector stops the process, so only a crash was shown."
- REPLACE "The log cuts the error output after its first lines, which are dconf warnings about its directory for root." WITH "The log cuts off after the initial dconf warnings about its directory for root."
- REPLACE "The `zenity` tests in a container used a separate Fedora 41 image, whose definition isn't included." WITH "The container tests for `zenity` used a separate Fedora 41 image. Its definition isn't included."
- REPLACE "The bare-metal log also holds a shorter Template Manager run of that session, whose full run is in the [audit folder][audit]." WITH "The bare-metal log also includes a shorter Template Manager run from that session. See the [full run][audit]."

### Reader

1. The audit checked whether qubes can reach third-party code in Fedora 41-based dom0 that lacks security fixes. It found a Qt image-decoding issue in the template and backup tools, and a separate Pango crash affecting two desktop components.

2. On Qubes OS 4.3.2, a compromised UpdateVM or backup qube can make dom0 decode images when a user selects a template or encounters an operation error. The Template Manager crashed on bare metal. A separate container test showed writes into freed memory. Code execution wasn't tested. The Pango issue can crash the Devices widget or file-copy error dialog.

3. This documentation change adds an advisory, audit notes and two proof pages. It links the earlier advisory to the new finding and describes a proposed fix that displays qube-supplied text literally in seven places. The upstream PR closed unmerged, so users still need the workaround.

4. Displaying qube-supplied text literally prevents Qt from treating it as instructions to decode images. That addresses the shared cause across the affected tools without relying on individual decoder fixes.

5. I'd check three points before merging:
   - Advisory 36 says the rich-text problem was fixed, but Advisory 83 says no release contains the fix. Which fixes are actually available to users?
   - The audit says only two paths reach unfixed code, but 16 CVE rows remain unresolved. Does the conclusion cover only confirmed paths?
   - The Pango findings table says the issue was confirmed live. The proof describes a direct `zenity` invocation and a container label test. I'd distinguish those results from reproducing either complete user workflow.

6. I would have skimmed these sentences:

   > Where the runs disagree, the independent second run takes precedence.

   > Nothing here measures time or memory, so KSM doesn't affect the results.

   > Nothing in this audit measures time or memory, so KSM doesn't affect the results.

   > The tables now reflect this correction.

   > Written with AI assistance.

   I'd also have skimmed the four model attribution sentences:

   > Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Gemini 4 Carbon, patch by Claude Fable 5.2, review of the patch by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Opus 5.5.

   > Models used: finding (inventory, classification, CVE table, first tests) by Claude Opus 5.5, with Gemini 4 Neon in some turns of a first attempt, verification by Gemini 4 Neon and Gemini 4 Carbon, patch by Claude Fable 5.2, text by Claude Opus 5.5.

   > Models used: finding (inventory, classification, CVE table, tests in the virtual machine and the container) by Claude Opus 5.5, with Gemini 4 Neon in some turns of a first attempt, verification and the bare-metal tests by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

   > Models used: finding and the container tests by Claude Opus 5.5, verification with the bare-metal and zenity tests by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

7. There is no collapsed “Testing and verification” section in the supplied text. I'd open the linked fix proof to check which results apply to the submitted patch, since the bare-metal run used a draft.
