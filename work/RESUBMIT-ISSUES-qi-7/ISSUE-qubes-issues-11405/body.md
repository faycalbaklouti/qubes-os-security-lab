### Qubes OS release

R4.3.2, Qubes Windows Tools 4.3.0-1, Windows 11 26H2 qube

### Brief summary

Copying a folder from a Windows qube also copies files from outside the folder when the folder contains a directory symlink. With a link to the parent folder, the copy doesn't finish.

### Steps to reproduce

1. In a Linux qube, make this tree and copy both folders to the Windows qube with `qvm-copy`. The entry `fwd/more` is a relative directory symlink, made with `ln -s ../other fwd/more`:
   ```
   other/not-selected.txt
   fwd/photo.txt
   fwd/more -> ../other
   ```
   The Windows tools recreate the symlink under `Documents\QubesIncoming\<linux-qube>`.
2. In the Windows qube, right-click `fwd` in that folder, choose "Send to" and then "Copy to other qube", and pick a Linux qube.
3. Look at `~/QubesIncoming/<windows-qube>/fwd` in the destination qube.
4. Repeat with a link to the parent folder, `fwd/up -> ..`, in place of `fwd/more`. The folder `other` isn't needed for this one.

My test sent the tree from a script and ran the installed `file-sender.exe` from a script instead of the menu. The test used the Linux qube that sent the tree as the destination.

### Expected behavior

The copy finishes and has no files from outside `fwd`.

### Actual behavior

In my run the sibling link brought `other/not-selected.txt` into the copy, and with the parent link the sender was still running after 15 seconds. These are the two runs with the installed sender, from the log of the test script, which prints what the Linux qube sent and then what it received:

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

I didn't demonstrate a security impact. The extra file came from the same Linux qube that supplied the link, because the receiver keeps the targets of received links inside the incoming folder of the qube that sent them ([unpack.c](https://github.com/QubesOS/qubes-core-agent-windows/blob/f79d290ae62ab9ed0f361680331cf805cc611752/src/qubes-rpc-services/file-receiver/unpack.c#L281-L286)). I tested only links that the receiver created, not junctions or links that a user makes outside `QubesIncoming`, although the source treats them the same way.

The Windows sender walks the selected folder and descends into every directory it finds, links included: [the loop in `ProcessDirectory()`](https://github.com/QubesOS/qubes-core-agent-windows/blob/f79d290ae62ab9ed0f361680331cf805cc611752/src/qubes-rpc-services/file-sender/file-sender.c#L296-L326) never checks for a reparse point. Link handling looks unfinished: the file has a `FIXME: symlink` comment and a disabled symlink branch ported from the Linux sender ([lines 189 to 235](https://github.com/QubesOS/qubes-core-agent-windows/blob/f79d290ae62ab9ed0f361680331cf805cc611752/src/qubes-rpc-services/file-sender/file-sender.c#L189-L235)). The Linux sender sends a symlink as a symlink instead of following it ([pack.c](https://github.com/QubesOS/qubes-linux-utils/blob/252cbdb3450b91e5ca24ea51db193a0de5bb1332/qrexec-lib/pack.c#L188-L191)). The links point to the tag R4.3.0, and `main` has the same code.

Should the Windows sender skip these links, send them as links like the Linux sender, or stop with an error? A test build that skips them delivered only `photo.txt` in both cases. It only logs a warning about each skipped link.

The [logs and the test diff](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/b19c7e836d279f8e3d7272b512114522f549c206/proofs/QubesOS__qubes-core-agent-windows__file-sender-symlinks) are in the test record.

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Carbon, review by Claude Opus 5.5 and Gemini 4 Neon, text by Claude Fable 5.2 and Claude Opus 5.5, title first written by Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
