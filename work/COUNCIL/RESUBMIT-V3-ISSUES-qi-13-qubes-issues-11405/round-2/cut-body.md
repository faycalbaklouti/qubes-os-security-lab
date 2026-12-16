### Qubes OS release

R4.3, Qubes Windows Tools 4.3.0-1, Windows 11 qube. qubes-core-agent-windows main has the same code.

### Brief summary

"Copy to other qube" in a Windows qube follows directory links inside the selected folder. A sibling link copies files from outside the selected folder. A parent link (`..`) leaves the sender running and delivers nothing.

This affects users forwarding a folder containing a relative symlink from a Linux qube. file-receiver.exe recreates such links under `Documents\QubesIncoming\<sender>`. I tested only these links. Windows-created links and junctions use the same code.

### Steps to reproduce

`linux-test` is a Fedora qube and `win-test` is the Windows qube.

1. In linux-test, save the test packer [pack.py](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a53c43d65313d505cc1c97a3417cfbe3b8acf4ec/proofs/QubesOS__qubes-issues__11405/pack.py). It sends a `qubes.Filecopy` stream with the entries you give it. `qvm-copy` refuses links that point outside the copied folder.
2. In linux-test:
   ```
   qrexec-client-vm win-test qubes.Filecopy /usr/bin/python3 pack.py d:other f:other/not-selected.txt:x d:fwd f:fwd/photo.txt:holiday l:fwd/more:../other
   ```
   win-test now has both folders and the link `fwd\more -> ..\other` in its incoming folder for linux-test.
3. In win-test, use "Copy to other qube" in the Send To menu to copy only the `fwd` folder to linux-test. I ran the command that [the shortcut](https://github.com/QubesOS/qubes-installer-qubes-os-windows-tools/blob/c9bf9eedc71a5b6b1524cc634cd6a18df9958d16/vs2022/installer/CoreComponents.wxs#L249-L253) runs:
   ```
   "C:\Program Files\Qubes Tools\bin\qrexec-client-vm.exe" linux-test|qubes.Filecopy|user|"C:\Program Files\Qubes Tools\qubes-rpc-services\file-sender.exe" %USERPROFILE%\Documents\QubesIncoming\linux-test\fwd
   ```
4. In linux-test:
   ```
   find ~/QubesIncoming/win-test | sort
   ```
5. To test the parent link, delete `~/QubesIncoming/win-test` in linux-test and `Documents\QubesIncoming\linux-test` in win-test. Then run this command in linux-test, and step 3 again:
   ```
   qrexec-client-vm win-test qubes.Filecopy /usr/bin/python3 pack.py d:fwd f:fwd/photo.txt:holiday l:fwd/up:..
   ```

### Expected behavior

The copy finishes and contains only the contents of `fwd`.

### Actual behavior

With the sibling link, linux-test receives `fwd/more/not-selected.txt` from outside `fwd`. The parent link delivers nothing, and the sender is still running 15 s later.

### Additional information

The likely cause is `ProcessDirectory()` in file-sender.c. It [recurses into every directory entry](https://github.com/QubesOS/qubes-core-agent-windows/blob/02d51a15f681ffc9207e2c02d823126c672c105d/src/qubes-rpc-services/file-sender/file-sender.c#L308-L321), links included. The link case was never ported from the Linux sender, which left [a "FIXME: symlink" comment and a disabled `S_ISLNK` block](https://github.com/QubesOS/qubes-core-agent-windows/blob/02d51a15f681ffc9207e2c02d823126c672c105d/src/qubes-rpc-services/file-sender/file-sender.c#L223-L235). The Linux sender [sends a symlink as a symlink entry](https://github.com/QubesOS/qubes-linux-utils/blob/a760ba7cd959279a9644a47e62c958d10375d600/qrexec-lib/pack.c#L188-L199) instead of following it.

A test build of file-sender.exe skips symlinks and junctions in `ProcessDirectory()`. With it, only `fwd` and `fwd/photo.txt` arrived for both links, and a folder without links still copied in full. It omits links without telling the user.

Should the Windows sender skip directory links, send them as links, or refuse the copy?

I don't think this is a security issue. file-receiver.exe already keeps incoming link targets inside the sender's own incoming folder, so in this test the extra files came from that same folder.

See the full logs and test diff on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b19c7e836d279f8e3d7272b512114522f549c206/proofs/QubesOS__qubes-core-agent-windows__file-sender-symlinks/README.md).

<details><summary>Decisive lines of the run: installed build and test build (<code>patched</code>)</summary>

```
--- scenario link-to-sibling, sender build: installed
    win-test then copies only 'fwd' to linux-test; linux-test received:
      ./fwd
      ./fwd/more
      ./fwd/more/not-selected.txt
      ./fwd/photo.txt
--- scenario link-to-sibling, sender build: patched
    win-test then copies only 'fwd' to linux-test; linux-test received:
      ./fwd
      ./fwd/photo.txt
--- scenario link-to-parent, sender build: installed
    win-test then copies only 'fwd' to linux-test; linux-test received:
    sender still running after 15 s (pid 9112); stopped by the test
--- scenario link-to-parent, sender build: patched
    win-test then copies only 'fwd' to linux-test; linux-test received:
      ./fwd
      ./fwd/photo.txt
```

</details>

Written with AI assistance: AI models found this bug, ran the test on a Qubes OS 4.3.2 system with a Windows 11 qube and wrote this text, and nothing was checked by hand.
