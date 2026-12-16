# Council FINDINGS-EXP-U58, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 24 cuts applied, 0 not found | - | - | 57 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U58/round-2/cut-docs-prose.patch` (24 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The audit tested SecureDrop Workstation on Qubes OS 4.3 with hostile server data, submissions and emulated USB drives." WITH "Tests ran on Qubes OS 4.3 with hostile server data, submissions and emulated USB drives."
- REPLACE "The audit also repeated checks of an earlier audit, among them a USB device with storage and keyboard functions that is attached whole to `sd-devices`." WITH "The audit repeated earlier checks, including the attachment of a whole USB storage and keyboard device to `sd-devices`."
- REPLACE "A second review read the code and the logs of the live run and ran three small checks. These pages follow it where the two disagree." WITH "A second review checked the code and live logs and ran three small tests. Its corrections follow."
- REPLACE "The second review's notes count 16 other calls that returned 0. The log has 19 calls that policy didn't refuse: 12 returned 0, 6 returned 1 and one returned 127." WITH "The second review counted 16 calls returning 0. Of the 19 calls policy allowed, 12 returned 0, 6 returned 1 and one returned 127."
- REPLACE "The final policy check. Its log has only the final hashes, so these pages compared them with the versions log: all eight match." WITH "The final policy log lists only the final hashes. All eight match the versions log."
- REPLACE "These non-security findings are published here only and were not sent to the SecureDrop project." WITH "These non-security findings stayed in this tracker."
- REPLACE "With the label `USB at .`, the export went into the home folder of the qube `sd-devices`." WITH "With `USB at .`, the export went into the home folder of `sd-devices`."
- REPLACE "After the three `USB at .` runs, the only export folder on the drive image was `sd-export-20261215-060920`, the one of the run with the test change (export log, line 310)." WITH "Only the test change left an export folder on the drive image: `sd-export-20261215-060920` (export log, line 310)."
- DELETE "The change was for testing only."
- REPLACE "The expected SHA-256 of the exported file is in the export log, line 15." WITH "Export log line 15 gives the expected SHA-256."
- REPLACE "The SecureDrop Inbox code from its main branch ran against a stand-in Journalist API serving hostile and malformed data." WITH "Inbox code from `main` ran against a stand-in Journalist API serving hostile and malformed data."
- REPLACE "This page names them by their last three characters. In the result lines of the log, status 3 means complete and status 7 means failed." WITH "Items below use the last three characters of each ID. Log status 3 means complete and 7 means failed."
- REPLACE "Item `204` is a message and item `205` a file. Both are output of `gpg --store`, which wraps data without encrypting it." WITH "The message `204` and file `205` came from `gpg --store`, which wraps data without encrypting it."
- REPLACE "The gzip header reader reads only the first 1024 bytes" WITH "The gzip header reader stops at 1024 bytes"
- REPLACE "Line 621 of the sync log holds the U+202E character itself, so GitHub shows a warning about bidirectional Unicode text on that file." WITH "GitHub warns about bidirectional Unicode text because sync log line 621 contains U+202E."
- DELETE "Two checks of an earlier audit were repeated."
- REPLACE "The [audit notes][notes] list the findings of this audit." WITH "See the [audit notes][notes] for findings."
- REPLACE "Whether dom0 had the newest packages from the `security-testing` repository was not checked." WITH "The run didn't check whether dom0 had the latest `security-testing` packages."
- REPLACE "From root in each one, the script made 37 calls, 111 in all" WITH "The script made 37 calls as root per qube, 111 in all"
- DELETE "This check repeats one of an earlier audit."
- REPLACE "The marker that the disposable should have sent to `sd-log` was found in no run (lines 9, 24 and 65)." WITH "No run found the expected marker in `sd-log` (lines 9, 24 and 65)."
- REPLACE "In the disposables where SecureDrop Workstation shows submissions, files of the export type open with the export tool by default. The file type is `application/x-sd-export`. Two `sd-viewer` disposables reported `send-to-usb.desktop` as its default handler." WITH "Two `sd-viewer` disposables used to display submissions reported `send-to-usb.desktop` as the default handler for `application/x-sd-export`."
- REPLACE "The answer was `NO_LEAK_OF_B` in both (lines 10, 11, 29 and 30)." WITH "Both returned `NO_LEAK_OF_B` (lines 10, 11, 29 and 30)."
- REPLACE "The log doesn't show where the opened file itself was placed, because the script looked for it under a path that didn't exist (lines 8 and 9)." WITH "The log doesn't show where the opened file landed. The script searched a nonexistent path (lines 8 and 9)."

### Reader

1. This documents a SecureDrop Workstation audit on Qubes OS 4.3, covering exports, hostile server responses, submission handling and isolation between qubes. The main new finding is that an export can appear successful even though the drive is empty. The audit found no new security issue.

2. Journalists exporting to an encrypted drive whose label contains ` at ` followed by an existing folder name can lose their exported copy when `sd-devices` shuts down. If they've already deleted the submission, they may have no copy left. Other findings include failed downloads, acceptance of unencrypted submissions and an unintended default file handler in `sd-viewer`.

3. It adds an audit report and four proof pages documenting the findings, their causes, supporting evidence and test limitations. It demonstrates a temporary change to the export parser that corrects the destination, but doesn't ship a fix.

4. The export parser mistakes part of the drive label for the mount point because its first match is greedy. Requiring an absolute mount path after the device name avoids that ambiguity. The findings stay in the tracker because the audit found no new security impact and several problems were already known.

5. I'd check three things before merging:
   - Does the disk evidence independently establish where each export landed? The installed and reverted runs cite the same disk-check lines.
   - Does the viewer's file search support the claim that other submissions were absent, given that the script searched a nonexistent path? The results table also says `submission.sd-export` was opened, while the limitations say opening it wasn't covered.
   - Does the evidence support saying a qube outside SecureDrop reached a new disposable? The policy allowed the call, but the client timed out and the expected marker never arrived.

6. I would have skimmed these sentences, particularly where the proof pages repeat them:

   > A second review checked the code and live logs and ran three small tests.

   > Its corrections follow.

   > The live run found no duplicates.

   > The second review counted 16 calls returning 0.

   > The final policy log lists only the final hashes.

   > All eight match the versions log.

   > Both were the heads of `main` on 15 December 2026.

   > KSM was on at the KVM host and off in dom0.

   > No result here depends on timing or memory.

   > Names with `u58` or `U58` come from the internal name of the audit and stay as they were.

   > They include the test markers, the user ID of the test key and the names of the test USB device.

   > Models used: finding and live run by Gemini 4 Neon, second review by Claude Opus 5.5, text by Claude Opus 5.5, text review by GPT 6.3 Astra.

   > Written with AI assistance.

7. Yes, if there were a “Testing and verification” section. I don't see one in the supplied text. I'd open the export proof first to check the false success against the drive contents, then the viewer and disposable logs to resolve the discrepancies above.
