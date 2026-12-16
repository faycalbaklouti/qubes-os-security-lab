# Council RESUBMIT-V3-freedomofpress-securedrop-workstation-PR-2071-body, round 1 (prose, freedomofpress/securedrop-workstation), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 40 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 25 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 25 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-freedomofpress-securedrop-workstation-PR-2071-body/round-1/cut-body.md` (14 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "`securedrop-submission-key export --target usb` says" WITH "The command says"
- DELETE ", so users with such a label can't export the public key to USB"
- REPLACE "The prefix check ran on the `shlex.quote()` output, and quoting a path with a space adds a leading quote." WITH "The leading quote that `shlex.quote()` adds to paths with spaces broke the prefix check."
- DELETE "Also, "
- REPLACE "The `/media/` or `/run/media/` prefix check now runs on the unquoted path. The shell commands still get the quoted path." WITH "The script now checks for `/media/` or `/run/media/` before quoting the path for shell commands."
- REPLACE "As deeplow suggested in review, the path from vault's folder dialog is now also decoded as strict ASCII, and anything outside printable ASCII is refused." WITH "As deeplow suggested, the script now decodes the path from vault's folder dialog as strict ASCII and rejects control characters."
- REPLACE "Before this, decoding ignored errors, so a folder named `CLÉ` became `CL`." WITH "Ignoring decoding errors turned `CLÉ` into `CL`."
- REPLACE "The key then went to a folder in vault that isn't on the drive, and the export still reported success." WITH "The export reported success but wrote the key to a folder in vault off the drive."
- DELETE "One limitation: "
- REPLACE "The tests are in a second commit because they fail without the fix." WITH "The tests follow the fix because they fail without it."
- REPLACE "a folder whose path has a non-ASCII character" WITH "a folder with a non-ASCII path"
- REPLACE "The drives were loop images mounted in vault, not USB drives from sys-usb, and I didn't test export to sd-admin." WITH "I used loop images mounted in vault instead of USB drives from sys-usb. I didn't test export to sd-admin."
- REPLACE "`make lint` and `make test-local` pass on each of the two commits." WITH "`make lint` and `make test-local` pass on both commits."
- REPLACE "the documentation should say that the whole selected folder path must be printable ASCII" WITH "document that the whole selected folder path must be printable ASCII"

### Reader

1. This fixes public key exports to USB drives with spaces in their labels. It also prevents the script from silently changing the destination path and corrects a misleading unmount error.

2. Users exporting a public key to a drive labeled `USB DISK` get told the folder isn't on a USB drive. With a label like `CLÉ`, the script can report success while leaving the key in vault instead of on the drive. Successful unmounts also look like failures, and control characters in folder names reach the dom0 terminal.

3. The script checks the mount path before shell quoting, rejects paths containing anything outside printable ASCII, and reports successful unmounts correctly.

4. Shell quoting adds a leading quote that defeats the prefix check. Ignoring decoding errors can silently change the destination, and rejecting control characters keeps them out of the terminal. The text doesn't explain why valid non-ASCII paths can't be supported.

5. I'd ask whether restricting the entire path to printable ASCII is necessary and whether the documentation will be updated before merging. I'd also check that the key lands on the actual USB drive, rejected paths leave no file behind, and a genuine unmount failure still produces an error.

6. I would have skimmed or skipped:
   - “The tests follow the fix because they fail without it.”
   - “Written with AI assistance: AI agents found the bug, wrote the patch around deeplow's suggested checks, the tests and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a Fedora 41 container, with nothing checked by hand.”

7. Yes. Both test plan boxes are unchecked, but the disclosure says the tests ran. I'd open it to see which scenarios were actually exercised on Qubes and how the destination of the exported key was verified.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-freedomofpress-securedrop-workstation-PR-2071-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This fixes a problem exporting the submission key to a USB drive. The problem occurs when the USB path contains spaces.

2. Users exporting the submission key to a USB path containing spaces can't complete the export. The exact failure is not stated.

3. It allows USB paths containing spaces during submission key export. The implementation is not stated.

4. Not stated.

5. I'd check that the export writes the correct key to the intended drive when the mount path contains spaces, and that exports to ordinary paths still work.

6. None. Only the title was visible.

7. Yes. I'd want to see a successful export to a USB path containing spaces. No "Testing and verification" section was visible.
