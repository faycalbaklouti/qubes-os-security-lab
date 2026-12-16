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
