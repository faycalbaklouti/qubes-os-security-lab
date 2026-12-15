### Qubes OS release

Qubes OS 4.3.2, Qubes Windows Tools 4.3.0-1 (`qubes-windows-tools-4.3.0-1.fc41`, `qubes-core-agent-windows` at `02d51a15`), Windows 11 26H2 qube

### Brief summary

When you copy a folder from a Windows qube to another qube, `file-sender.exe` walks into directory symlinks and junctions inside that folder as if they were normal folders. A link to a sibling folder pulls files you didn't select into the copy. A link to a parent folder (`..`) makes the sender recurse without finishing.

### Steps to reproduce

1. From a Linux qube, copy a folder tree to the Windows qube that contains `other/not-selected.txt`, `fwd/photo.txt` and a relative directory symlink `fwd/more -> ../other` (or `fwd/up -> ..`). `file-receiver.exe` recreates the symlink under `Documents\QubesIncoming\<sender>`.
2. In the Windows qube, copy only the `fwd` folder to a Linux qube. The test ran the command that the "Send To" shortcut runs:
   `qrexec-client-vm.exe <dest>|qubes.Filecopy|user|"C:\Program Files\Qubes Tools\qubes-rpc-services\file-sender.exe" %USERPROFILE%\Documents\QubesIncoming\<sender>\fwd`
3. Look at `~/QubesIncoming/<windows-qube>/fwd` in the destination qube.

### Expected behavior

Copying `fwd` doesn't follow links out of `fwd` and doesn't loop on a link to a parent folder. On Linux, `qfile-agent` sends a symlink as a symlink entry instead of following it.

### Actual behavior

With the shipped `file-sender.exe`, the sibling link copies `other/not-selected.txt` as `fwd/more/not-selected.txt`, and the parent link never finishes:

```
--- scenario link-to-sibling, sender build: installed
      ./fwd
      ./fwd/more
      ./fwd/more/not-selected.txt
      ./fwd/photo.txt
--- scenario link-to-parent, sender build: installed
    sender still running after 15 s (pid 9112); stopped by the test
```

### Additional information

I don't see a security impact. `file-receiver.exe` already confines incoming symlink targets to `Documents\QubesIncoming\<sender>`, so in this test the extra files come from that sender's own incoming folder. The test only used links created by `file-receiver.exe`. User-created links and junctions in other folders go through the same `ProcessDirectory()` code but weren't tested.

`ProcessSingleFile()` in `src/qubes-rpc-services/file-sender/file-sender.c` has a `FIXME: symlink` comment (line 190) and an `#if 0` `S_ISLNK` block (lines 223-235) left over from the Linux `qfile-agent` port, so link handling looks like an open design question. One option is to skip name-surrogate reparse points (`FILE_ATTRIBUTE_REPARSE_POINT` with `IsReparseTagNameSurrogate()`) in `ProcessDirectory()`. A test build that did this fixed both cases above, but it silently leaves links out of the copy with no warning. Sending relative links as symlink entries, as on Linux, or reporting an error would avoid that. I'm filing this as an issue rather than a PR so you can pick the behavior.

<details><summary>Live Windows 11 trace: shipped file-sender.exe ("installed"), unmodified source built with mingw-w64 ("stock"), and the skip-reparse test build ("patched")</summary>

```
=== T5 2026-12-12T15:59:15Z dom0 boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da qubes-windows-tools-4.3.0-1.fc41.noarch; KSM in dom0: 0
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
```

</details>

Full logs, the link-free folder regression run and the test diff: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b19c7e836d279f8e3d7272b512114522f549c206/proofs/QubesOS__qubes-core-agent-windows__file-sender-symlinks/README.md

Written with AI assistance.
