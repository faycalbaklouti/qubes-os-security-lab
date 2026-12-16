Title: Copying a folder from a Windows qube follows directory links inside it [bug:low]

### Qubes OS release

R4.3, Qubes Windows Tools 4.3.0-1, Windows 11 qube. The current main branch of qubes-core-agent-windows has the same code.

### Brief summary

"Copy to other qube" in a Windows qube follows directory links inside the selected folder. If the link points to a sibling folder, the copy includes files from outside the selected folder. If the link points to the parent folder (`..`), nothing arrives and the sender keeps running.

This affects a user who copies a folder that came from a Linux qube with a relative symlink in it. file-receiver.exe recreates such links under `Documents\QubesIncoming\<sender>`. I only tested links created that way. Links and junctions made in Windows go through the same code, but I didn't test them.

### Steps to reproduce

LINUX is a Fedora qube and WIN is the Windows qube.

1. In LINUX, save the test packer [pack.py](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a53c43d65313d505cc1c97a3417cfbe3b8acf4ec/proofs/QubesOS__qubes-issues__11405/pack.py). It sends a `qubes.Filecopy` stream with the entries you give it. I couldn't use `qvm-copy` because it refuses a link that points outside the copied folder.
2. In LINUX:
   ```
   qrexec-client-vm WIN qubes.Filecopy /usr/bin/python3 pack.py d:other f:other/not-selected.txt:x d:fwd f:fwd/photo.txt:holiday l:fwd/more:../other
   ```
   WIN now has `other\not-selected.txt`, `fwd\photo.txt` and the link `fwd\more -> ..\other` under `Documents\QubesIncoming\LINUX`.
3. In WIN, use "Copy to other qube" in the Send To menu to copy only the `fwd` folder to LINUX. I ran the command that [the shortcut](https://github.com/QubesOS/qubes-installer-qubes-os-windows-tools/blob/c9bf9eedc71a5b6b1524cc634cd6a18df9958d16/vs2022/installer/CoreComponents.wxs#L249-L253) runs:
   ```
   "C:\Program Files\Qubes Tools\bin\qrexec-client-vm.exe" LINUX|qubes.Filecopy|user|"C:\Program Files\Qubes Tools\qubes-rpc-services\file-sender.exe" %USERPROFILE%\Documents\QubesIncoming\LINUX\fwd
   ```
4. In LINUX:
   ```
   find ~/QubesIncoming/WIN | sort
   ```
5. To test the parent link, delete `~/QubesIncoming/WIN` in LINUX and `Documents\QubesIncoming\LINUX` in WIN. Then run step 3 again after this command in LINUX:
   ```
   qrexec-client-vm WIN qubes.Filecopy /usr/bin/python3 pack.py d:fwd f:fwd/photo.txt:holiday l:fwd/up:..
   ```

### Expected behavior

The copy finishes and holds only what is inside `fwd`.

### Actual behavior

The sibling link makes LINUX receive `fwd/more/not-selected.txt` from outside `fwd`. The parent link delivers nothing, and the sender is still running 15 s later.

### Additional information

I think the cause is in `ProcessDirectory()` in file-sender.c. It [recurses into every directory entry](https://github.com/QubesOS/qubes-core-agent-windows/blob/02d51a15f681ffc9207e2c02d823126c672c105d/src/qubes-rpc-services/file-sender/file-sender.c#L308-L321), links included. The link case was never ported from the Linux sender, which left [a "FIXME: symlink" comment and a disabled `S_ISLNK` block](https://github.com/QubesOS/qubes-core-agent-windows/blob/02d51a15f681ffc9207e2c02d823126c672c105d/src/qubes-rpc-services/file-sender/file-sender.c#L223-L235). The Linux sender [sends a symlink as a symlink entry](https://github.com/QubesOS/qubes-linux-utils/blob/a760ba7cd959279a9644a47e62c958d10375d600/qrexec-lib/pack.c#L188-L199) instead of following it.

I also tried a test build of file-sender.exe that skips symlinks and junctions in `ProcessDirectory()`. With it, only `fwd` and `fwd/photo.txt` arrived for both links, and a folder without links still copied in full. However, that build leaves links out of the copy without telling the user.

Should the Windows sender skip directory links, send them as links, or refuse the copy?

I don't think this is a security issue. file-receiver.exe already keeps incoming link targets inside the sender's own incoming folder, so in this test the extra files came from that same folder.

The full logs and the test diff are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b19c7e836d279f8e3d7272b512114522f549c206/proofs/QubesOS__qubes-core-agent-windows__file-sender-symlinks/README.md).

<details><summary>Installed build and test build (<code>patched</code>), both links</summary>

```
--- scenario link-to-sibling, sender build: installed
    WIN then copies only 'fwd' to LINUX; LINUX received:
      ./fwd
      ./fwd/more
      ./fwd/more/not-selected.txt
      ./fwd/photo.txt
--- scenario link-to-sibling, sender build: patched
    WIN then copies only 'fwd' to LINUX; LINUX received:
      ./fwd
      ./fwd/photo.txt
--- scenario link-to-parent, sender build: installed
    WIN then copies only 'fwd' to LINUX; LINUX received:
    sender still running after 15 s (pid 9112); stopped by the test
--- scenario link-to-parent, sender build: patched
    WIN then copies only 'fwd' to LINUX; LINUX received:
      ./fwd
      ./fwd/photo.txt
```

</details>

AI models found this bug, ran the test on a Qubes OS 4.3.2 system with a Windows 11 qube, and wrote this text; nothing was checked by hand.
