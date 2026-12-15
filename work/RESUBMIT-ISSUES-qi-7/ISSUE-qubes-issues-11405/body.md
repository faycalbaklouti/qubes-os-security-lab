### Qubes OS release

R4.3.2, Qubes Windows Tools 4.3.0-1, Windows 11 26H2 qube

### Brief summary

When you copy a folder from a Windows qube, the sender follows directory symlinks in the folder, so it can copy files from outside the folder. With a link to the parent folder, the copy stalled and nothing arrived.

### Steps to reproduce

Replace `<linux-qube>` and `<windows-qube>` with the names of the two qubes. In each qube, the incoming folder for files from the other qube must be empty at the start.

1. In the Linux qube, save [the test packer](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/QubesOS__qubes-issues__11405/pack.py) as `pack.py` and send this tree to the Windows qube with it. The packer writes a `qubes.Filecopy` stream with the entries in the order given, so `other` arrives before the link to it. `qvm-copy` refuses the two links of this test, because they point outside the top-level folder that holds them.
   ```
   qrexec-client-vm <windows-qube> qubes.Filecopy /usr/bin/python3 pack.py d:other f:other/not-selected.txt:x d:fwd f:fwd/photo.txt:holiday l:fwd/more:../other
   ```
   Check that the receiver created `fwd/more` as a directory symlink under `Documents\QubesIncoming\<linux-qube>`. It does that only if the target is already a directory ([unpack.c](https://github.com/QubesOS/qubes-core-agent-windows/blob/f79d290ae62ab9ed0f361680331cf805cc611752/src/qubes-rpc-services/file-receiver/unpack.c#L372-L374)).
2. In the Windows qube, copy only `fwd` from that folder back to the Linux qube, with "Send to" and then "Copy to other qube" (on Windows 11 under "Show more options"). I didn't test that menu entry. My test ran this command in `cmd.exe` as the Windows account `user`, whose profile path has no spaces. The entry passes `@default` and the current user name in place of the Linux qube and `user`:
   ```
   "C:\Program Files\Qubes Tools\bin\qrexec-client-vm.exe" <linux-qube>^|qubes.Filecopy^|user^|"C:\Program Files\Qubes Tools\qubes-rpc-services\file-sender.exe" %USERPROFILE%\Documents\QubesIncoming\<linux-qube>\fwd
   ```
   The command returns at once, and `file-sender.exe` runs on in the background. If dom0 asks whether to allow the copy, allow it.
3. Wait 15 seconds. In the Linux qube, list what arrived with `cd ~/QubesIncoming/<windows-qube> && find . -mindepth 1 | sort`. In PowerShell in the Windows qube, check whether the sender still runs with `Get-Process file-sender*`, and stop it with `Get-Process file-sender* | Stop-Process -Force` if it does.
4. Remove the folders that steps 1 and 2 created in the two incoming folders. Then repeat steps 1 to 3 with a link to the parent folder, sending this tree in step 1:
   ```
   qrexec-client-vm <windows-qube> qubes.Filecopy /usr/bin/python3 pack.py d:fwd f:fwd/photo.txt:holiday l:fwd/up:..
   ```

### Expected behavior

The sender copies nothing from outside `fwd`, and the copy finishes.

### Actual behavior

The sibling link brought `other/not-selected.txt` into the copy. With the parent link the sender was still running after 15 seconds, and nothing had arrived. I didn't check whether it was waiting on an error dialog. The test log shows both runs with the installed sender:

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

I didn't demonstrate a security impact: the Linux qube that received `not-selected.txt` had supplied both that file and the link. With the default destination, the receiver creates a link only if its canonical target is inside the incoming folder of the sending qube ([unpack.c](https://github.com/QubesOS/qubes-core-agent-windows/blob/f79d290ae62ab9ed0f361680331cf805cc611752/src/qubes-rpc-services/file-receiver/unpack.c#L272-L286)). I tested only links that the receiver created.

In R4.3.0 of qubes-core-agent-windows, [`ProcessDirectory()`](https://github.com/QubesOS/qubes-core-agent-windows/blob/f79d290ae62ab9ed0f361680331cf805cc611752/src/qubes-rpc-services/file-sender/file-sender.c#L271-L326) descends into every directory of the selected folder without checking whether it is a reparse point, so it follows directory symlinks. `main` has the same code. Link handling looks unfinished: the file has a `FIXME: symlink` comment and a disabled symlink branch ([lines 189 to 235](https://github.com/QubesOS/qubes-core-agent-windows/blob/f79d290ae62ab9ed0f361680331cf805cc611752/src/qubes-rpc-services/file-sender/file-sender.c#L189-L235)). The Linux sender sends a link that passes its checks as a link and doesn't follow it ([pack.c](https://github.com/QubesOS/qubes-linux-utils/blob/252cbdb3450b91e5ca24ea51db193a0de5bb1332/qrexec-lib/pack.c#L188-L218) in qubes-linux-utils v4.3.20).

Should the Windows sender skip these links, send them as links like the Linux sender, or stop with an error? A test build that skips them delivered only `photo.txt` in both cases. An early shutdown of the test qubes interrupted the process check of its run with the parent link, so the log doesn't show whether that sender exited. The build writes a warning to the Qubes Windows Tools log and doesn't tell the user that it skipped a link.

The [logs and the test diff](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/b19c7e836d279f8e3d7272b512114522f549c206/proofs/QubesOS__qubes-core-agent-windows__file-sender-symlinks) are in the test record.

<details><summary>The whole test log: both links with the installed sender, an unmodified build and the test build</summary>

The two builds are mingw-w64 builds of `main` (02d51a1) without and with the test change. In the log the qubes and a test folder are renamed, a test label is removed, and a note on a kernel memory setting is cut from the first line. The test qubes shut down early, during the process check of the test build's run with the parent link, and the `vchan connection closed early` line comes from that check. So the last case, a folder without links, got no further. It [ran again separately](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b19c7e836d279f8e3d7272b512114522f549c206/proofs/QubesOS__qubes-core-agent-windows__file-sender-symlinks/t5b-filesender-regression.log), and all three builds copied that folder in full.

```
=== 2026-12-12T15:59:15Z dom0 boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da qubes-windows-tools-4.3.0-1.fc41.noarch
2e34769e1d9690a98e9f6b5ab206ef0147930b92259a8a480e6a9b7e766d44e5  x/file-sender-patched.exe
bfb8032e2f2bb05ae54bb7796994bb56a3925ace8e0793e059aa7391ff8aad7e  x/file-sender-stock.exe
2e34769e1d9690a98e9f6b5ab206ef0147930b92259a8a480e6a9b7e766d44e5  C:\Users\Public\test\file-sender-patched.exe
bfb8032e2f2bb05ae54bb7796994bb56a3925ace8e0793e059aa7391ff8aad7e  C:\Users\Public\test\file-sender-stock.exe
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

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Carbon, review by Claude Opus 5.5, Gemini 4 Neon, GPT 6.3 Astra and Gemini 4 Carbon, text by Claude Fable 5.2 and Claude Opus 5.5, title first written by Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
