### Qubes OS release

R4.3.2, Qubes Windows Tools 4.3.0-1, Windows 11 26H2 qube

### Brief summary

The Windows file sender follows directory symlinks when it copies a folder to another qube, so the copy can include files from outside that folder. In my test with a link to the parent folder, nothing had arrived after 15 seconds, and the sender was still running.

### Steps to reproduce

Replace `<linux-qube>` and `<windows-qube>` with the names of the two qubes. Start with empty incoming folders for this pair: `~/QubesIncoming/<windows-qube>` in the Linux qube and `Documents\QubesIncoming\<linux-qube>` in the Windows qube. Allow each copy when dom0 asks.

1. In the Linux qube, save [the test packer](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a53c43d65313d505cc1c97a3417cfbe3b8acf4ec/proofs/QubesOS__qubes-issues__11405/pack.py) as `pack.py` and send this tree to the Windows qube with it. The packer writes a `qubes.Filecopy` stream with the entries in the order given, so `other` arrives before the link to it. `qvm-copy` refuses the two links of this test, because they point outside the top-level folder that holds them.
   ```
   qrexec-client-vm <windows-qube> qubes.Filecopy /usr/bin/python3 pack.py d:other f:other/not-selected.txt:x d:fwd f:fwd/photo.txt:holiday l:fwd/more:../other
   ```
   Check that the receiver created `fwd/more` as a directory symlink under `Documents\QubesIncoming\<linux-qube>`. The receiver sets the directory flag on a link only if its target is already a directory ([unpack.c](https://github.com/QubesOS/qubes-core-agent-windows/blob/f79d290ae62ab9ed0f361680331cf805cc611752/src/qubes-rpc-services/file-receiver/unpack.c#L372-L377)).
2. In the Windows qube, run this command in `cmd.exe` as the account `user`. It copies only `fwd` from that folder back to the Linux qube, and it assumes a profile path without spaces:
   ```
   "C:\Program Files\Qubes Tools\bin\qrexec-client-vm.exe" <linux-qube>^|qubes.Filecopy^|user^|"C:\Program Files\Qubes Tools\qubes-rpc-services\file-sender.exe" %USERPROFILE%\Documents\QubesIncoming\<linux-qube>\fwd
   ```
   The client returns without waiting for the copy to finish. Once dom0 allows the copy, `file-sender.exe` runs in the background. The "Send to" menu runs the same command from its "Copy to other qube" entry (on Windows 11 under "Show more options"), with `@default` and the current user name. I didn't test that entry.
3. Wait 15 seconds. In the Linux qube, list what arrived with `(cd ~/QubesIncoming/<windows-qube> && find . -mindepth 1 | sort)`. In PowerShell in the Windows qube, run `$p = Get-Process file-sender* -ErrorAction SilentlyContinue`. If `$p` holds a process, the sender still runs. Stop it with `$p | Stop-Process -Force`.
4. Empty the two incoming folders again. Then, in the folder with `pack.py`, repeat steps 1 to 3 with a link to the parent folder. Check for `fwd/up` instead of `fwd/more`, and send this tree in step 1:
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

I didn't demonstrate a security impact: the Linux qube that received `not-selected.txt` had supplied both that file and the link. With the default destination, the receiver creates a link only if the canonical path of its target starts with the incoming folder of the sending qube ([unpack.c](https://github.com/QubesOS/qubes-core-agent-windows/blob/f79d290ae62ab9ed0f361680331cf805cc611752/src/qubes-rpc-services/file-receiver/unpack.c#L272-L286)). I tested only links that the receiver created.

In R4.3.0 of qubes-core-agent-windows, [`ProcessDirectory()`](https://github.com/QubesOS/qubes-core-agent-windows/blob/f79d290ae62ab9ed0f361680331cf805cc611752/src/qubes-rpc-services/file-sender/file-sender.c#L271-L326) descends into every directory of the selected folder without checking whether it is a reparse point, so it follows directory symlinks. `main` has the same code. Link handling looks unfinished: the file has a `FIXME: symlink` comment and a disabled symlink branch ([lines 189 to 235](https://github.com/QubesOS/qubes-core-agent-windows/blob/f79d290ae62ab9ed0f361680331cf805cc611752/src/qubes-rpc-services/file-sender/file-sender.c#L189-L235)). The Linux sender sends a link as a link and doesn't follow it ([pack.c](https://github.com/QubesOS/qubes-linux-utils/blob/252cbdb3450b91e5ca24ea51db193a0de5bb1332/qrexec-lib/pack.c#L188-L218) in qubes-linux-utils v4.3.20).

Should the Windows sender skip directory links, send links that pass a check like the one in `qvm-copy` as links, or stop with an error? I tested a build that skips them, `patched` in the log. It delivered only `photo.txt` in both cases. The log has no process status for the run of that build with the parent link, so I don't know whether the sender exited in that run. The test change logs a warning and shows no dialog when it skips a link.

The [logs and the test diff](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/b19c7e836d279f8e3d7272b512114522f549c206/proofs/QubesOS__qubes-core-agent-windows__file-sender-symlinks) are in the test record.

<details><summary>The whole test log: both links with the installed sender and the stock and patched test builds</summary>

The stock and patched builds are mingw-w64 builds of `main` (02d51a1) without and with the test change. Compared with the published log, a test folder is renamed, a test label is removed, and a note on a kernel memory setting is cut from the first line. I shut the Linux test qube down too early, while the test script was still running. The process check after each run sends its script to the Windows qube from the Linux qube. So I think the shutdown caused the `vchan connection closed early` line after the patched run with the parent link. The shutdown also cut off the last case, a folder without links. That case [ran again separately](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b19c7e836d279f8e3d7272b512114522f549c206/proofs/QubesOS__qubes-core-agent-windows__file-sender-symlinks/t5b-filesender-regression.log), and all three builds delivered every expected path and exited.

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
