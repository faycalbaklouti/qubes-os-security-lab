### Qubes OS release

R4.3.2, Qubes Windows Tools 4.3.0-1, Windows 11 26H2 qube

### Brief summary

Copying a folder from a Windows qube also copies files from outside it if the folder contains a directory symlink. The sender follows the link as if it were a normal folder. With a link to the parent folder, the sender was still running after 15 seconds and nothing had arrived.

### Steps to reproduce

1. In a Linux qube, make this tree, where `fwd/more` is a relative directory symlink, and copy it to the Windows qube:

```
other/not-selected.txt
fwd/photo.txt
fwd/more -> ../other
```

   The Windows tools recreate the symlink under `Documents\QubesIncoming\<sender>`.
2. In the Windows qube, copy only the `fwd` folder to a Linux qube. I ran the command behind the "Send To" entry, not the menu:

```
qrexec-client-vm.exe <dest>|qubes.Filecopy|user|"C:\Program Files\Qubes Tools\qubes-rpc-services\file-sender.exe" %USERPROFILE%\Documents\QubesIncoming\<sender>\fwd
```

3. Look at `~/QubesIncoming/<windows-qube>/fwd` in the destination qube.
4. Repeat with a link to the parent folder, `fwd/up -> ..`, in place of `fwd/more`.

### Expected behavior

The copy finishes and has no files from outside `fwd`.

### Actual behavior

The sibling link brings `other/not-selected.txt` into the copy. With the parent link the sender is still running after 15 seconds:

```
--- scenario link-to-sibling, sender build: installed
    linux-test first sent: d:other f:other/not-selected.txt:x d:fwd f:fwd/photo.txt:holiday l:fwd/more:../other
    win-test then copies only 'fwd' to linux-test; linux-test received:
      ./fwd
      ./fwd/more
      ./fwd/more/not-selected.txt
      ./fwd/photo.txt
    sender has exited
--- scenario link-to-parent, sender build: installed
    linux-test first sent: d:fwd f:fwd/photo.txt:holiday l:fwd/up:..
    win-test then copies only 'fwd' to linux-test; linux-test received:
    sender still running after 15 s (pid 9112); stopped by the test
```

### Additional information

I didn't demonstrate a security impact. The extra file came from the same Linux qube that supplied the link: the Windows tools keep the targets of received links inside the incoming folder of their sender. I tested only symlinks that the Windows tools created. Junctions and links that a user creates elsewhere go through the same code, but I didn't test them.

The sender descends into directory symlinks when it walks the selected folder: [`ProcessDirectory()`](https://github.com/QubesOS/qubes-core-agent-windows/blob/02d51a15f681ffc9207e2c02d823126c672c105d/src/qubes-rpc-services/file-sender/file-sender.c#L259). A `FIXME: symlink` comment in the same file suggests that link handling is unfinished. The Linux sender doesn't follow a symlink. It sends it as a symlink.

Should the Windows sender skip these links, send relative symlinks as Linux does, or stop with an error? I tried the first one. A test build that skips links copied only `photo.txt` in both cases, but it doesn't tell the user that a link was left out.

I tested on bare metal. [Logs and the test diff](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/b19c7e836d279f8e3d7272b512114522f549c206/proofs/QubesOS__qubes-core-agent-windows__file-sender-symlinks)

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Carbon, review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon, text by Claude Fable 5.2.

Written with AI assistance.
