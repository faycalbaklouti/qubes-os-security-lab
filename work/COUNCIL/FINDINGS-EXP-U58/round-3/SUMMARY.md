# Council FINDINGS-EXP-U58, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 39 cuts applied, 0 not found | - | - | 57 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 58 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U58/round-3/cut-docs-prose.patch` (39 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The audit tested SecureDrop Workstation on Qubes OS 4.3 with hostile server data, submissions and emulated USB drives." WITH "The audit ran on Qubes OS 4.3 with emulated USB drives."
- REPLACE "None of its own findings is a security issue. The main one is a reliability bug in the export tool." WITH "None of the new findings is a security issue. The main bug affects export reliability."
- REPLACE "The other findings are minor, and four gaps in the handling of server responses were already known: three in this tracker and one upstream." WITH "The other findings are minor. Four gaps in handling server responses were known: three here and one upstream."
- REPLACE "The audit also repeated checks of an earlier audit, among them a USB device with storage and keyboard functions that is attached whole to `sd-devices`. Those findings and their security assessment belong to the earlier audit." WITH "The repeated checks, including the whole USB device attachment to `sd-devices`, retain the earlier audit's security assessment."
- REPLACE "A second review read the code and the logs of the live run and ran three small checks. These pages follow it where the two disagree." WITH "A second review checked the code and live logs and ran three small checks."
- REPLACE "The live run found no duplicates. Three parts of the finding about server responses are in [advisory 55][a55], row 6, and its patch, and upstream accepted the fourth as a trade-off in [#3734][3734]." WITH "The live run missed four duplicates: three in [advisory 55][a55], row 6, and its patch, and one trade-off upstream accepted in [#3734][3734]."
- REPLACE "The live run calculated the 1 ms timeout. The second review confirmed it on Node 18.19.1 and Bun 1.4.4." WITH "The second review confirmed the live run's calculated 1 ms timeout on Node 18.19.1 and Bun 1.4.4."
- REPLACE "The admin qubes. Of the 111 calls, 92 were refused. The second review counted 16 calls returning 0. Of the 19 calls that policy allowed, 12 returned 0, 6 returned 1 and one returned 127." WITH "The admin qubes. Policy refused 92 of 111 calls. Of the 19 allowed, 12 returned 0 rather than the reported 16, 6 returned 1 and one returned 127."
- REPLACE "The viewer check. The log doesn't show where the opened file landed in the disposable. It shows only that the content of a file in another submission folder was absent." WITH "The viewer log shows that another submission's file content was absent, but not where the opened file landed."
- REPLACE "With the label `Work at Home`, the export failed with an error." WITH "With `Work at Home`, the export failed."
- REPLACE "This is a reliability bug without a security impact, as the [audit notes][notes] explain." WITH "This affects reliability, not security ([audit notes][notes])."
- REPLACE "All four runs used an encrypted LUKS2 drive with ext4." WITH "All four runs used LUKS2 with ext4."
- REPLACE "A second review tested the same `udisksctl` output with pexpect and the patterns from `main`. It got the full path for the label `SDEXPORT`, and only the text after " at " for three labels that contain it ([parse check][parse], lines 2 to 5)." WITH "With the same `udisksctl` output and patterns from `main`, pexpect returned the full path for `SDEXPORT` but only the suffix after " at " for three other labels ([parse check][parse], lines 2 to 5)."
- REPLACE "Without a SecureDrop Workstation, run the parse check on a checkout of `securedrop-client`, with pexpect installed:" WITH "Without SecureDrop Workstation, run this in a `securedrop-client` checkout with pexpect installed:"
- REPLACE "An export started from the window of the SecureDrop Inbox." WITH "An export started from the SecureDrop Inbox window."
- REPLACE "every export of the run, with the export tool's log for each" WITH "the export tool's log for every export"
- REPLACE "The SecureDrop Inbox code from its main branch ran against a stand-in Journalist API serving hostile and malformed data." WITH "Inbox code from `main` ran against a stand-in Journalist API serving hostile and malformed data."
- REPLACE "The path checks, the handling of malformed encrypted data and the 5 MB request limit of `sd-proxy` held." WITH "Path checks, malformed encrypted data handling and `sd-proxy`'s 5 MB request limit held."
- REPLACE "The message `204` and the file `205` were made with the store command of GnuPG, which wraps data without encrypting it." WITH "GnuPG's `--store` wrapped message `204` and file `205` without encrypting them."
- REPLACE "The client checks the error output of GnuPG only when it isn't empty" WITH "The client checks GnuPG's error output only when nonempty"
- REPLACE "It prints neither `DECRYPTION_KEY` nor `DECRYPTION_OKAY` as a status line" WITH "It emits neither `DECRYPTION_KEY` nor `DECRYPTION_OKAY`"
- REPLACE "The result becomes the `timeout` option of the download process" WITH "The result sets the download process's `timeout`"
- REPLACE "Item `107` has the file name `report\u202efdp.txt`. The escape stands for a right-to-left override, U+202E. The file was stored (sync log, line 621)." WITH "Item `107` was stored as `report\u202efdp.txt`, with the right-to-left override U+202E (sync log, line 621)."
- REPLACE "The stand-in server deleted source S1 and added it back with a new key." WITH "The stand-in server deleted S1 and restored it with a new key."
- REPLACE "the whole run: the scenarios of the stand-in server, the client's output, and one result line per item" WITH "all server scenarios, client output and one result line per item"
- REPLACE "Two checks of an earlier audit were repeated." WITH "Two checks repeated an earlier audit."
- REPLACE "The updater's preflight window opened on the dom0 screen. It aborted when the network check returned bytes that aren't UTF-8." WITH "The updater's preflight window opened in dom0 and aborted on non-UTF-8 network check output."
- REPLACE "The versions are in [00-versions.log][versions], lines 3 to 19 and 91 to 322, and the limits in [lab-tweaks.log][tweaks]." WITH "Versions: [00-versions.log][versions], lines 3 to 19 and 91 to 322. Limits: [lab-tweaks.log][tweaks]."
- REPLACE "At the end of the first inspection, it planted marker files in the first disposable. In the later two, it searched the temporary folders and the home folder for the content of the other submissions and for the markers." WITH "After inspecting the first disposable, it planted markers there and searched the other two's temporary and home folders for those markers and other submissions' content."
- REPLACE "The script lines behind the replaced parts are 121 to 149 and 178 of [u58_updater_gui.py][guiscript]." WITH "The script replaces those parts in [u58_updater_gui.py][guiscript], lines 121 to 149 and 178."
- REPLACE "On this system the default disposable template of dom0 was `sd-viewer`" WITH "Dom0's default disposable template was `sd-viewer`"
- REPLACE "The log has no `qubes.OpenInVM` call without the change, so it can't tell whether the change caused that refusal." WITH "Without a baseline `qubes.OpenInVM` call, the log can't establish what caused that refusal."
- REPLACE "So this repeat shows the policy decisions, not what such a disposable can do." WITH "Only the policy decisions were confirmed."
- REPLACE "A login on tty1 and root access weren't tried, and the device wasn't real hardware." WITH "Neither tty1 login nor root access was tested. The device was emulated."
- DELETE "In the disposables where SecureDrop Workstation shows submissions, files of the export type open with the export tool by default."
- REPLACE "The file type is `application/x-sd-export`. Two `sd-viewer` disposables reported `send-to-usb.desktop` as its default handler." WITH "Two `sd-viewer` disposables reported `send-to-usb.desktop` as the default for `application/x-sd-export`."
- REPLACE "The script also searched the temporary and home folders of each disposable for the content of `secret_b.txt`, a file in another submission folder." WITH "The script searched each disposable's temporary and home folders for the contents of another submission's `secret_b.txt`."
- REPLACE "Replace `<DISPOSABLE>` with its name, such as `disp1290`." WITH "Replace `<DISPOSABLE>` with the disposable's name."
- REPLACE "What opening an `.sd-export` file in `sd-viewer` leads to. The run sent one there, but its log shows neither the file in the disposable nor the export tool starting." WITH "What happened after sending an `.sd-export` file to `sd-viewer`. The log shows neither the file there nor the tool starting."

### Reader

1. This documents a SecureDrop Workstation audit on Qubes OS 4.3. The main finding is that an export can report success without writing anything to the USB drive. The audit also covers malformed server responses, file handling and isolation between qubes, with no new security issue identified.

2. A journalist using an encrypted drive labelled `USB at .` can receive a success message even though the files were copied into the temporary `sd-devices` qube. Those files disappear when the qube shuts down, so a journalist who has already deleted the original submission could lose it. Other labels containing ` at ` can cause an explicit export failure. The Inbox also accepts some unencrypted content and mishandles certain file sizes, names and gzip headers supplied by a hostile server.

3. The change adds audit notes and four proof pages documenting the findings, test results, limitations and possible fixes. It records a successful experimental change to the export parser and the return of the bug after reverting that change. It does not change SecureDrop itself.

4. The existing parser takes everything after the last ` at ` in the mount command's output, even when that text is part of the drive label. Matching the device first and requiring an absolute mount path preserves the full label. The audit treats this as a reliability bug because the misplaced files stay in a disposable qube that already handles them during normal exports.

5. Before merging, I would check:
   - Does the disk image log distinguish the missing export from each affected run from the successful export left by the test change? The statement that the drive stayed empty needs that qualification.
   - Does the standalone parser check work from the stated checkout? The command appears to assume a directory containing both the proof scripts and the `securedrop-client` checkout.
   - Does the claim that an honest server never produces the problematic gzip headers hold for all supported server versions?
   - Can the earlier audit's security assessment be linked directly from the USB and disposable repeats? Those are the two results I most wanted to compare with the original findings.

6. I would have skimmed or skipped these sentences, counting repeated sentences once:

   - “The other findings are minor.”
   - “A second review checked the code and live logs and ran three small checks.”
   - “The export bug is `bug:low`, not `bug:mid`.”
   - “The live run missed four duplicates: three in [advisory 55][a55], row 6, and its patch, and one trade-off upstream accepted in [#3734][3734].”
   - “Both were the heads of `main` on 15 December 2026.”
   - “No result depends on timing or memory.”
   - “KSM was on at the KVM host and off in dom0.”
   - “No result here depends on timing or memory.”
   - “The scripts are kept as they ran on a throwaway test system.”
   - “The script is kept as it ran on a throwaway test system.”
   - “Names with `u58` or `U58`, such as the disk images, the mount folder in dom0, the test passphrases and the device serial, come from the internal name of the audit and stay as they were.”
   - “Names with `u58` or `U58`, such as the test markers, the test home folder and the token of the stand-in server, come from the internal name of the audit and stay as they were.”
   - “Names with `u58` or `U58` come from the internal name of the audit and stay as they were.”
   - “They include the test markers, the user ID of the test key and the names of the test USB device.”
   - “Names with `u58` or `U58`, such as the test folder and the file contents, come from the internal name of the audit and stay as they were.”
   - “Models used: finding and live run by Gemini 4 Neon, second review by Claude Opus 5.5, text by Claude Opus 5.5, text review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no collapsed “Testing and verification” section in the supplied text. I would open one for the export finding because the success message alone cannot establish where the files went. The before, after and reverted runs, together with the independent disk contents and hashes, are the evidence I would want to see.
