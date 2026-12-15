### Qubes OS release

R4.3.2, Qubes Windows Tools 4.3.0-1, Windows 11 26H2 qube

### Brief summary

When a folder in a Windows qube contains a directory symlink, copying that folder to another qube also copies the files that the link points to, outside the folder. With a link to the parent folder, the sender was still running after 15 seconds in my test, and nothing had arrived.

### Steps to reproduce

1. In a Linux qube, send this tree to the Windows qube with [the test packer](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/QubesOS__qubes-issues__11405/pack.py), which writes a `qubes.Filecopy` stream with the entries in the order given. `qvm-copy` refuses this link, because it points outside the copied folder `fwd`.
   ```
   qrexec-client-vm <windows-qube> qubes.Filecopy /usr/bin/python3 pack.py d:other f:other/not-selected.txt:x d:fwd f:fwd/photo.txt:holiday l:fwd/more:../other
   ```
   The Windows tools create `fwd/more` as a directory symlink under `Documents\QubesIncoming\<linux-qube>`.
2. In the Windows qube, copy only `fwd` from that folder back to the Linux qube, with "Send to" and then "Copy to other qube". My test ran the command that this entry starts, with the Linux qube instead of `@default`, in `cmd.exe`:
   ```
   "C:\Program Files\Qubes Tools\bin\qrexec-client-vm.exe" <linux-qube>^|qubes.Filecopy^|user^|"C:\Program Files\Qubes Tools\qubes-rpc-services\file-sender.exe" %USERPROFILE%\Documents\QubesIncoming\<linux-qube>\fwd
   ```
3. In the Linux qube, list `~/QubesIncoming/<windows-qube>`.
4. Delete both incoming folders, then repeat with a link to the parent folder: `d:fwd f:fwd/photo.txt:holiday l:fwd/up:..`

### Expected behavior

The sender copies nothing from outside `fwd`, and the copy finishes.

### Actual behavior

The sibling link brought `other/not-selected.txt` into the copy. With the parent link the sender was still running after 15 seconds, and nothing had arrived. The test log shows both runs with the installed sender:

```
--- scenario link-to-sibling, sender build: installed
    linux-test first sent: d:other f:other/not-selected.txt:x d:fwd f:fwd/photo.txt:holiday l:fwd/more:../other
    win-test then copies only 'fwd' to linux-test; linux-test received:
      ./fwd
      ./fwd/more
      ./fwd/more/not-selected.txt
      ./fwd/photo.txt
    sender has exited
```

```
--- scenario link-to-parent, sender build: installed
    linux-test first sent: d:fwd f:fwd/photo.txt:holiday l:fwd/up:..
    win-test then copies only 'fwd' to linux-test; linux-test received:
    sender still running after 15 s (pid 9112); stopped by the test
```

### Additional information

I didn't demonstrate a security impact: the Linux qube that received `not-selected.txt` had supplied both that file and the link. The receiver creates a link only if its canonical target starts with the incoming folder of the sending qube ([unpack.c](https://github.com/QubesOS/qubes-core-agent-windows/blob/f79d290ae62ab9ed0f361680331cf805cc611752/src/qubes-rpc-services/file-receiver/unpack.c#L270-L286)). I tested only links that the receiver created.

The Windows sender walks the selected folder and descends into every directory it finds, links included: [the loop in `ProcessDirectory()`](https://github.com/QubesOS/qubes-core-agent-windows/blob/f79d290ae62ab9ed0f361680331cf805cc611752/src/qubes-rpc-services/file-sender/file-sender.c#L296-L326) never checks for a reparse point. Link handling looks unfinished: the file has a `FIXME: symlink` comment and a disabled symlink branch ported from the Linux sender ([lines 189 to 235](https://github.com/QubesOS/qubes-core-agent-windows/blob/f79d290ae62ab9ed0f361680331cf805cc611752/src/qubes-rpc-services/file-sender/file-sender.c#L189-L235)). The Linux sender sends a symlink as a symlink and doesn't descend into it ([pack.c](https://github.com/QubesOS/qubes-linux-utils/blob/252cbdb3450b91e5ca24ea51db193a0de5bb1332/qrexec-lib/pack.c#L188-L218) in qubes-linux-utils v4.3.20). The Windows permalinks point to the tag R4.3.0 of qubes-core-agent-windows, and `main` has the same code.

Should the Windows sender skip these links, send them as links like the Linux sender, or stop with an error? A test build that skips them delivered only `photo.txt` in both cases, and the run with the parent link ended with a `vchan connection closed early` message instead of a clean exit. That build writes a warning to the log of Qubes Windows Tools and shows nothing to the user.

I ran the steps from a script and didn't test the menu entry. The [logs and the test diff](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/b19c7e836d279f8e3d7272b512114522f549c206/proofs/QubesOS__qubes-core-agent-windows__file-sender-symlinks) are in the test record.

<details><summary>The whole test log: both links with the installed sender, an unmodified build and the test build (qubes renamed in the log; a note on a kernel memory setting of the test machine cut from its first line)</summary>

```
=== T5 2026-12-12T15:59:15Z dom0 boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da qubes-windows-tools-4.3.0-1.fc41.noarch
2e34769e1d9690a98e9f6b5ab206ef0147930b92259a8a480e6a9b7e766d44e5  x/file-sender-patched.exe
bfb8032e2f2bb05ae54bb7796994bb56a3925ace8e0793e059aa7391ff8aad7e  x/file-sender-stock.exe
2e34769e1d9690a98e9f6b5ab206ef0147930b92259a8a480e6a9b7e766d44e5  C:\Users\Public\u11\file-sender-patched.exe
bfb8032e2f2bb05ae54bb7796994bb56a3925ace8e0793e059aa7391ff8aad7e  C:\Users\Public\u11\file-sender-stock.exe
1748c2681c5362515ed528df5883b505608db15853cdc36ba320abe8cd0d8a42  C:\Program Files\Qubes Tools\qubes-rpc-services\file-sender.exe
--- scenario link-to-sibling, sender build: installed
    linux-test first sent: d:other f:other/not-selected.txt:x d:fwd f:fwd/photo.txt:holiday l:fwd/more:../other
    win-test then copies only 'fwd' to linux-test; linux-test received:
      ./fwd
      ./fwd/more
      ./fwd/more/not-selected.txt
      ./fwd/photo.txt
    sender has exited
--- scenario link-to-sibling, sender build: stock
    linux-test first sent: d:other f:other/not-selected.txt:x d:fwd f:fwd/photo.txt:holiday l:fwd/more:../other
    win-test then copies only 'fwd' to linux-test; linux-test received:
      ./fwd
      ./fwd/more
      ./fwd/more/not-selected.txt
      ./fwd/photo.txt
    sender has exited
--- scenario link-to-sibling, sender build: patched
    linux-test first sent: d:other f:other/not-selected.txt:x d:fwd f:fwd/photo.txt:holiday l:fwd/more:../other
    win-test then copies only 'fwd' to linux-test; linux-test received:
      ./fwd
      ./fwd/photo.txt
    sender has exited
--- scenario link-to-parent, sender build: installed
    linux-test first sent: d:fwd f:fwd/photo.txt:holiday l:fwd/up:..
    win-test then copies only 'fwd' to linux-test; linux-test received:
    sender still running after 15 s (pid 9112); stopped by the test
--- scenario link-to-parent, sender build: stock
    linux-test first sent: d:fwd f:fwd/photo.txt:holiday l:fwd/up:..
    win-test then copies only 'fwd' to linux-test; linux-test received:
    sender still running after 15 s (pid 7204); stopped by the test
--- scenario link-to-parent, sender build: patched
    linux-test first sent: d:fwd f:fwd/photo.txt:holiday l:fwd/up:..
    win-test then copies only 'fwd' to linux-test; linux-test received:
      ./fwd
      ./fwd/photo.txt
2026-12-12 16:02:15.815 qrexec-client[1543933]: process_io.c:251:qrexec_process_io: vchan connection closed early (fds: 1 -1 -1, status: -1 -1)
--- scenario no-links-regression, sender build: installed
    linux-test first sent: d:fwd f:fwd/photo.txt:holiday d:fwd/sub f:fwd/sub/notes.txt:n d:fwd/sub/empty
    win-test then copies only 'fwd' to linux-test; linux-test received:
```

</details>

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Carbon, review by Claude Opus 5.5, Gemini 4 Neon and GPT 6.3 Astra, text by Claude Fable 5.2 and Claude Opus 5.5, title first written by Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
