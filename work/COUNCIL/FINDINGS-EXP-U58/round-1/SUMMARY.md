# Council FINDINGS-EXP-U58, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 39 cuts applied, 0 not found | - | - | 81 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U58/round-1/cut-docs-prose.patch` (39 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This audit ran SecureDrop Workstation on Qubes OS 4.3 and fed it hostile server data, hostile submissions and emulated USB drives." WITH "The audit tested SecureDrop Workstation on Qubes OS 4.3 with hostile server data, submissions and emulated USB drives."
- REPLACE "The other findings are minor, and four parts of one of them were already known. Three of those are in this tracker, and upstream knows the fourth." WITH "The other findings are minor. Of four known gaps in server response handling, three are in this tracker and one is known upstream."
- REPLACE "The audit also repeated checks of an earlier audit, among them a USB device with storage and keyboard functions that is attached whole to `sd-devices`. That finding belongs to the earlier audit, and this page lists only what the repeat showed." WITH "The repeats below cover earlier findings, including a USB device with storage and keyboard functions attached whole to `sd-devices`."
- REPLACE "No finding has an advisory page, because none is a security issue." WITH "None of the new findings has an advisory page."
- REPLACE "The audit had two parts: a live run on a test system, and a second review that read the code and the logs of the run and ran three small checks. These pages follow the second review where the two disagree." WITH "A second review checked the code and live logs and ran three additional checks. Its conclusions take precedence where the two disagree."
- REPLACE "The sync findings ran at a lower test level than the live run said. The qubes, the qrexec calls, the `sd-proxy` program and split GPG were real. The client code ran in a test driver built with Bun, not in the shipped Electron app." WITH "The sync tests used real qubes, qrexec calls, `sd-proxy` and split GPG, but ran the client code in a Bun-built driver rather than the shipped Electron app."
- REPLACE "The 1 ms timeout was arithmetic in the live run. The second review showed the timer on Node 18.19.1 and Bun 1.4.4." WITH "The live run calculated the 1 ms timeout. The second review confirmed it on Node 18.19.1 and Bun 1.4.4."
- REPLACE "The final policy check. The live run's notes say that the policy hashes matched the first ones, but its final log has only the final hashes. These pages compared them with the hashes in the versions log, and all eight match." WITH "The final log contains only the final policy hashes. Comparing them with the versions log confirmed the reported match for all eight files."
- REPLACE "Nothing from this audit was sent to the SecureDrop project. None of the findings is a security issue, so they are published here only." WITH "These non-security findings were published only here and not sent to SecureDrop."
- REPLACE "A test change of the parsing pattern sent the export to the drive, and undoing it brought the wrong place back." WITH "Changing the pattern sent the export to the drive. Reverting it restored the bug."
- REPLACE "It hits a journalist whose drive label ends with" WITH "It affects journalists whose drive labels end with"
- REPLACE "The tool reports success, but the drive is empty, and the copy in `sd-devices` is gone when that disposable shuts down." WITH "The copy in `sd-devices` disappears when the disposable shuts down."
- REPLACE "That is the working folder of the tool, the home folder `/home/user`." WITH "The tool runs in `/home/user`."
- REPLACE "The disk check read the drive image in dom0 after the three runs with `USB at .`. It lists only the export folder of the run with the test change." WITH "After the three `USB at .` runs, the disk image in dom0 contained only the export folder from the test change."
- REPLACE "The change was a test aid and is not a patch to send." WITH "The change was for testing only."
- REPLACE "The second review fed the same lines of `udisksctl` output to pexpect, with the patterns read from the code on `main`." WITH "The second review tested the same `udisksctl` output with pexpect and the patterns from `main`."
- DELETE "The audit had two parts: a live run on this system, and a second review that read the code and the logs of the run and ran three small checks."
- REPLACE "The client code of the SecureDrop Inbox, from its main branch, was run against a stand-in Journalist API that sent hostile and malformed data." WITH "The SecureDrop Inbox code from `main` ran against a stand-in Journalist API serving hostile and malformed data."
- REPLACE "It accepted a message and a file that were never encrypted, and a download whose size was negative failed." WITH "It accepted an unencrypted message and file. A negative size caused a download to fail."
- REPLACE "The client checks the error output of GnuPG only when there is some" WITH "The client checks GnuPG's error output only when nonempty"
- REPLACE "What a fix has to do: accept only sizes that are whole numbers of zero or more, and clamp the computed timeout." WITH "A fix must accept only non-negative integer sizes and clamp the computed timeout."
- REPLACE "The gzip header reader reads only bytes 0 to 1023" WITH "The gzip reader checks only the first 1024 bytes"
- REPLACE "What a fix has to do: reject `\p{Cf}` along with `\p{Cc}` in file names, and read the gzip header up to the end of the file name instead of a fixed 1024 bytes." WITH "A fix must reject both `\p{Cf}` and `\p{Cc}` in file names and read the gzip header through the end of the name."
- DELETE "This check repeats one of an earlier audit."
- REPLACE "A reply sent after that could be decrypted with the new key and not with the old one" WITH "Only the new key could decrypt the next reply"
- REPLACE "The three admin qubes ran the grsec kernel with AppArmor, and they refused every call to the journalist qubes, the USB qube and the other disposables that was tried." WITH "All three admin qubes ran grsec with AppArmor and refused every tested call to the journalist qubes, the USB qube and the other disposables."
- DELETE "Two checks of an earlier audit were repeated."
- DELETE "The two links in the table point at the commits that were built."
- REPLACE "The script turned preloading on with the dom0 feature `preload-dispvm-max` set to 1. Then it opened three submissions from `sd-app` in turn." WITH "The script set `preload-dispvm-max` to 1 in dom0 and opened three submissions from `sd-app` in turn."
- DELETE "The screenshot shows the whole dom0 screen with the updater's preflight window."
- REPLACE "A test qube outside SecureDrop, `non-sd-qube`, called `@dispvm`, which asks dom0 for any disposable." WITH "The test qube `non-sd-qube` called `@dispvm`."
- REPLACE "This check repeats one of an earlier audit, on the shipped grsec kernel. The device was a Linux USB gadget in `sys-usb` with a storage function and a keyboard function." WITH "The repeat used the shipped grsec kernel and a Linux USB gadget in `sys-usb` with storage and keyboard functions."
- DELETE "This page records only what the repeat showed."
- REPLACE "The file names keep the numbers of the run. In them, `finding-01` and `finding-04` are the earlier audit's findings 1 and 4, not findings of this audit." WITH "The log names `finding-01` and `finding-04` refer to findings 1 and 4 of the earlier audit."
- DELETE "In the disposables where SecureDrop Workstation shows submissions, files of the export type open with the export tool by default."
- REPLACE "The file type is `application/x-sd-export`, and the default handler is `send-to-usb.desktop`. The run showed this default in two `sd-viewer` disposables, but it didn't show the export tool starting." WITH "Two `sd-viewer` disposables reported the same default handler for export files: `send-to-usb.desktop`. The run didn't show the tool starting."
- REPLACE "The file type list of `sd-viewer`, [`mimeapps.list.sd-viewer`][mime], has 37 lines and no entry for that type. So the default of the template applies." WITH "The 37-line [`mimeapps.list.sd-viewer`][mime] omits that type, so the template default applies."
- DELETE "So it shows only that the other file's content was absent."
- DELETE "The versions tested give `send-to-usb.desktop`."

### Reader

1. This documents a SecureDrop Workstation audit on Qubes OS 4.3. The main finding is that an export can report success without writing anything to the encrypted drive. The audit also records several minor client bugs and repeats earlier checks, without demonstrating a new security issue.

2. Journalists can lose an exported submission if their drive label contains ` at ` followed by the name of an existing directory in `sd-devices`. The export lands in that disposable instead of on the drive and disappears when the disposable shuts down. A journalist who trusts the success message may already have deleted the original submission.

3. The change adds an audit report and four proof pages covering exports, Inbox sync, live workstation checks and the viewer's default file handler. It documents a successful experimental change to the export parser but ships no fix.

4. The existing parser takes everything after the last ` at ` as the mount point. Matching the device name and requiring an absolute path preserves the full mount point even when the label contains that separator. The before, after and reversal runs support that explanation.

5. I'd check three things before merging:
   - Does the disk log distinguish all three export runs and confirm that only the experimental change put the file on the drive?
   - Why does the audit summary say all remaining admin calls are services every qube may call when the detailed account establishes that for six services but leaves `qubes.ClipboardPaste` with exit code 127?
   - Why does the summary say an outside qube got a disposable when the detailed proof establishes only a policy decision and a client timeout? I'd also check that the conclusion about security impact applies to the new findings only.

6. I would have skimmed these sentences, including their repeated occurrences:

   > The other findings are minor.

   > None of the new findings has an advisory page.

   > A second review checked the code and live logs and ran three additional checks.

   > Its conclusions take precedence where the two disagree.

   > These corrections come from the raw logs.

   > The live run's reports cite older line numbers.

   > These pages use the lines at `72630be6`.

   > The audit had two parts: a live run on this system, and a second review that read the code and the logs of the run and ran three small checks.

   > KSM was on at the KVM host and off in dom0.

   > No result here depends on timing or memory.

   > Models used: finding and live run by Gemini 4 Neon, second review by Claude Opus 5.5, text by Claude Opus 5.5, text review by GPT 6.3 Astra.

   > Written with AI assistance.

7. There is no collapsed “Testing and verification” section in the supplied text. I would open the export proof first because the distinction between a successful return code and a file actually present on the drive is the central claim.
