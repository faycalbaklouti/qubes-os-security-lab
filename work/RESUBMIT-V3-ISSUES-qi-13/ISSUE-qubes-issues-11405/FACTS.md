# Facts: QubesOS/qubes-issues#11405 (our own open issue, rewritten in place; kind bug, priority low, Minor bug template)

Title (new, symptom without component prefix, tag kept): Copying a folder from a Windows qube follows directory links inside it [bug:low]
Release line: R4.3, Qubes Windows Tools 4.3.0-1, Windows 11 qube. Current upstream main of qubes-core-agent-windows (02d51a15) has the same code.
What the user sees (opening, no binary name): "Copy to other qube" in a Windows qube sends files from outside the selected folder when that folder contains a directory link to a sibling folder. With a link to a parent folder (`..`), nothing arrives and the sender keeps running (observed: still running 15 s later, when the test stopped it).
Who hits it and when: a Windows qube user who copies a folder that contains a directory link, for example a folder that came from a Linux qube with a relative symlink in it (`file-receiver.exe` recreates such links under Documents\QubesIncoming\<sender>). Only links created that way were tested; links and junctions made by Windows users go through the same code but weren't tested.
Steps (as run on 12 Dec 2026; LINUX = a Fedora qube, WIN = the Windows qube):
1. In LINUX, save the test packer pack.py from https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a53c43d65313d505cc1c97a3417cfbe3b8acf4ec/proofs/QubesOS__qubes-issues__11405/pack.py . It sends a qubes.Filecopy stream with the entries given; qvm-copy can't be used because it refuses a link that points outside the copied folder.
2. In LINUX: qrexec-client-vm WIN qubes.Filecopy /usr/bin/python3 pack.py d:other f:other/not-selected.txt:x d:fwd f:fwd/photo.txt:holiday l:fwd/more:../other
   (WIN now has Documents\QubesIncoming\LINUX\other\not-selected.txt, Documents\QubesIncoming\LINUX\fwd\photo.txt and the link fwd\more -> ..\other)
3. In WIN, copy only the fwd folder to LINUX with "Copy to other qube" (Send To menu). The test ran the command that shortcut runs, in WIN: "C:\Program Files\Qubes Tools\bin\qrexec-client-vm.exe" LINUX|qubes.Filecopy|user|"C:\Program Files\Qubes Tools\qubes-rpc-services\file-sender.exe" %USERPROFILE%\Documents\QubesIncoming\LINUX\fwd
4. In LINUX: find ~/QubesIncoming/WIN | sort
5. For the parent link: delete both incoming folders, repeat step 2 with: d:fwd f:fwd/photo.txt:holiday l:fwd/up:.. , then step 3.
Shortcut source (what "Copy to other qube" runs: qrexec-client-vm.exe @default|qubes.Filecopy|%USERNAME%|...\file-sender.exe): https://github.com/QubesOS/qubes-installer-qubes-os-windows-tools/blob/c9bf9eedc71a5b6b1524cc634cd6a18df9958d16/vs2022/installer/CoreComponents.wxs#L249-L253
Expected (observable only, no design rule): the copy finishes and holds only what is inside fwd.
Actual (observed with the shipped file-sender.exe, decisive lines): sibling link: LINUX received ./fwd, ./fwd/more, ./fwd/more/not-selected.txt, ./fwd/photo.txt; ./fwd/more/not-selected.txt is the file from outside fwd. Parent link: nothing arrived, and the sender was still running 15 s later, when the test stopped it (log: "sender still running after 15 s (pid 9112); stopped by the test").
Comparison for Additional information only (not the expected behaviour; the Windows policy is the maintainer's choice): the Linux sender qfile-agent sends a symlink as a symlink entry instead of following it: https://github.com/QubesOS/qubes-linux-utils/blob/a760ba7cd959279a9644a47e62c958d10375d600/qrexec-lib/pack.c#L188-L199
Cause pointer: ProcessDirectory() recurses into every directory entry, links included; the link case was never ported (a "FIXME: symlink" comment and a disabled S_ISLNK block left from the Linux port): https://github.com/QubesOS/qubes-core-agent-windows/blob/02d51a15f681ffc9207e2c02d823126c672c105d/src/qubes-rpc-services/file-sender/file-sender.c#L223-L235 and the recursion at https://github.com/QubesOS/qubes-core-agent-windows/blob/02d51a15f681ffc9207e2c02d823126c672c105d/src/qubes-rpc-services/file-sender/file-sender.c#L308-L321
Tested alternative (same run; describe by its observed results, never as "the fix"): with a test build of file-sender.exe that skips name-surrogate reparse points (symlinks and junctions) in ProcessDirectory(), only ./fwd and ./fwd/photo.txt arrived in both cases, and a link-free nested folder still copied in full. That build leaves links out of the copy without telling the user.
Question for the maintainer (the reason this is an issue and no PR), asked as a question: Should the Windows sender skip directory links, send them as links, or refuse the copy?
Why it isn't a security issue (one sentence at most): file-receiver.exe already keeps incoming link targets inside the sender's own incoming folder, so in this test the extra files came from that same folder.
Workaround: none tested.
Affected releases: R4.3 with Qubes Windows Tools 4.3.0-1; same code on main.
Fix: no PR; the issue asks which behaviour to implement.
Proof page (full logs of the installed, stock and test builds, the link-free regression run, and the test diff): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b19c7e836d279f8e3d7272b512114522f549c206/proofs/QubesOS__qubes-core-agent-windows__file-sender-symlinks/README.md
Fold (one, decisive lines only): installed build and test build, both scenarios, from t5-filesender-before-after.log.
Kind: bug (no security claim). No security-grounds paragraph.
Do not write: hashes, boot ID, KSM state, the stock build's separate rows, lab qube names (use LINUX/WIN roles), "I'm filing this as an issue rather than a PR".
Disclosure facts: AI models found the bug, ran the test on a Qubes OS 4.3.2 system with a Windows 11 qube and wrote the text; nothing was checked by hand.
