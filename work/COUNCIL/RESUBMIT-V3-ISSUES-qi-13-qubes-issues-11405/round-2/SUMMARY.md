# Council RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11405, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 26 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 24 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11405/round-2/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The current main branch of qubes-core-agent-windows has the same code." WITH "qubes-core-agent-windows main has the same code."
- REPLACE "If the link points to a sibling folder, the copy includes files from outside the selected folder. If the link points to the parent folder (`..`), nothing arrives and the sender keeps running." WITH "A sibling link copies files from outside the selected folder. A parent link (`..`) leaves the sender running and delivers nothing."
- REPLACE "This affects a user who copies a folder that came from a Linux qube with a relative symlink in it." WITH "This affects users forwarding a folder containing a relative symlink from a Linux qube."
- REPLACE "I only tested links created that way. Links and junctions made in Windows go through the same code, but I didn't test them." WITH "I tested only these links. Windows-created links and junctions use the same code."
- REPLACE "I couldn't use `qvm-copy` because it refuses a link that points outside the copied folder." WITH "`qvm-copy` refuses links that point outside the copied folder."
- REPLACE "The copy finishes and holds only what is inside `fwd`." WITH "The copy finishes and contains only the contents of `fwd`."
- REPLACE "I think the cause is in `ProcessDirectory()` in file-sender.c." WITH "The likely cause is `ProcessDirectory()` in file-sender.c."
- REPLACE "I also tried a test build of file-sender.exe that skips symlinks and junctions in `ProcessDirectory()`." WITH "A test build of file-sender.exe skips symlinks and junctions in `ProcessDirectory()`."
- REPLACE "However, that build leaves links out of the copy without telling the user." WITH "It omits links without telling the user."
- REPLACE "The full logs and the test diff are on the [proof page]" WITH "See the full logs and test diff on the [proof page]"

### Reader

1. The Windows “Copy to other qube” command follows directory links when copying a folder. It can copy files the user didn't select or fail to finish when a link points back to a parent directory.

2. Users forwarding a folder received from a Linux qube can encounter either problem. In the reported test, the extra files came from the original sender's own incoming folder. The parent link left the sender running after 15 seconds without delivering anything.

3. A test build skips directory symlinks and junctions. It copies the remaining files without warning the user that it omitted the links.

4. Skipping links prevents the sender from traversing them. Why skip them rather than preserve them or refuse the copy is not stated. The issue explicitly asks maintainers to decide.

5. I'd ask whether silently omitting links is acceptable and whether Windows should match the Linux sender's behavior. I'd also check Windows-created symlinks and junctions, since the reported tests covered only links received from Linux.

6. I would have skimmed these sentences:
   - “It sends a `qubes.Filecopy` stream with the entries you give it.”
   - “The link case was never ported from the Linux sender, which left a "FIXME: symlink" comment and a disabled `S_ISLNK` block.”
   - “Written with AI assistance: AI models found this bug, ran the test on a Qubes OS 4.3.2 system with a Windows 11 qube and wrote this text, and nothing was checked by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive lines of the run: installed build and test build (patched)” to compare the received files and check how the test established that the sender was still running.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11405/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. Copying a folder from a Windows qube follows directory links within that folder. The issue concerns how the copy handles linked directories.

2. Users copying folders from Windows qubes may copy the contents of directories outside the selected folder. Whether that actually happens is not stated.

3. Not stated.

4. Not stated.

5. Which types of Windows directory links are affected? What should happen when the copy encounters one? Does the fix preserve ordinary folder copies?

6. None.

7. Yes. I'd want to see what arrives in the destination qube before and after the fix. No testing section is visible in the supplied text.
