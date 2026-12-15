### Qubes OS release

Qubes OS 4.3.2 (`qubes-windows-tools-4.3.0-1.fc41`, `qubes-core-agent-windows` `02d51a15`, Windows 11 26H2 HVM qube)

### Brief summary

When copying a folder from a Windows qube to another qube (`Send To > Copy to other qube`, `file-sender.exe`), `ProcessDirectory()` treats directory symlinks and NTFS junctions inside that folder as regular directories and walks into them. A relative symlink to a sibling directory pulls unselected files into the copy as regular files, and a relative symlink to an ancestor directory (`..`) recurses until the path hits length limits so the transfer does not finish.

### Steps to reproduce

1. From a Linux qube, send a `qubes.Filecopy` stream to a Windows qube with QWT 4.3.0-1 installed containing:
   - `other/not-selected.txt`
   - `fwd/photo.txt`
   - a relative directory symlink `fwd/more -> ../other` (or `fwd/up -> ..`), which `file-receiver.exe` creates inside `Documents\QubesIncoming\<sender>`.
2. In the Windows qube, copy only `Documents\QubesIncoming\<sender>\fwd` to another qube (`qrexec-client-vm.exe <dest>|qubes.Filecopy|user|"C:\Program Files\Qubes Tools\qubes-rpc-services\file-sender.exe" %USERPROFILE%\Documents\QubesIncoming\<sender>\fwd`, the command run by the `Send To` shortcut).
3. Inspect `~/QubesIncoming/<windows-qube>/fwd` in the destination qube.

### Expected behavior

Copying `fwd` does not follow directory symlinks out of `fwd` or loop on links to parent directories. (On Linux, `qfile-agent` serializes symlinks as `S_IFLNK` entries rather than dereferencing them.)

### Actual behavior

With shipped `file-sender.exe` (`qubes-windows-tools-4.3.0-1.fc41`):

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

No security boundary was crossed in live testing: `file-receiver.exe` (`unpack.c:282, 367`) confines incoming symlink targets to `Documents\QubesIncoming\<sender>`, so an incoming archive cannot create a symlink pointing outside that sender's incoming folder.

`src/qubes-rpc-services/file-sender/file-sender.c` (`ProcessSingleFile`, lines 190 and 223-235) already has a `FIXME: symlink` comment and an `#if 0` `S_ISLNK` block from the Linux `qfile-agent` port. Simply skipping name-surrogate reparse points (`FILE_ATTRIBUTE_REPARSE_POINT` + `IsReparseTagNameSurrogate`) in `ProcessDirectory()` stops the ancestor loop and sibling traversal, but would silently omit user-created symlinks or junctions inside copied folders with no GUI warning. Filing this as an issue rather than opening a PR so the maintainer can choose whether `file-sender.exe` should serialize relative symlinks as `S_IFLNK` records, report an error on unsupported reparse points, or skip them.

<details><summary>Live Windows 11 test trace (shipped QWT 4.3.0-1 vs reference skip-reparse build)</summary>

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
2026-12-12 16:02:15.815 qrexec-client[1543933]: process_io.c:251:qrexec_process_io: vchan connection closed early (fds: 1 -1 -1, status: -1 -1)
--- scenario no-links-regression, sender build: installed
    linux-test first sent: d:fwd f:fwd/photo.txt:holiday d:fwd/sub f:fwd/sub/notes.txt:n d:fwd/sub/empty
    win-test then copies only 'fwd' to linux-test; linux-test received:
```

</details>

<details><summary>Live link-free folder regression trace</summary>

```
=== T5b (regression scenario, run separately: the first run of this scenario in T5 was interrupted by an early shutdown of the test qubes) 2026-12-12T16:12:11Z dom0 boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da qubes-windows-tools-4.3.0-1.fc41.noarch; KSM in dom0: 0
2e34769e1d9690a98e9f6b5ab206ef0147930b92259a8a480e6a9b7e766d44e5  C:\Users\Public\u11\file-sender-patched.exe
bfb8032e2f2bb05ae54bb7796994bb56a3925ace8e0793e059aa7391ff8aad7e  C:\Users\Public\u11\file-sender-stock.exe
1748c2681c5362515ed528df5883b505608db15853cdc36ba320abe8cd0d8a42  C:\Program Files\Qubes Tools\qubes-rpc-services\file-sender.exe
--- scenario no-links-regression, sender build: installed
    linux-test first sent: d:fwd f:fwd/photo.txt:holiday d:fwd/sub f:fwd/sub/notes.txt:n d:fwd/sub/empty
    win-test then copies only 'fwd' to linux-test; linux-test received:
      ./fwd
      ./fwd/photo.txt
      ./fwd/sub
      ./fwd/sub/empty
      ./fwd/sub/notes.txt
    sender has exited
--- scenario no-links-regression, sender build: stock
    linux-test first sent: d:fwd f:fwd/photo.txt:holiday d:fwd/sub f:fwd/sub/notes.txt:n d:fwd/sub/empty
    win-test then copies only 'fwd' to linux-test; linux-test received:
      ./fwd
      ./fwd/photo.txt
      ./fwd/sub
      ./fwd/sub/empty
      ./fwd/sub/notes.txt
    sender has exited
--- scenario no-links-regression, sender build: patched
    linux-test first sent: d:fwd f:fwd/photo.txt:holiday d:fwd/sub f:fwd/sub/notes.txt:n d:fwd/sub/empty
    win-test then copies only 'fwd' to linux-test; linux-test received:
      ./fwd
      ./fwd/photo.txt
      ./fwd/sub
      ./fwd/sub/empty
      ./fwd/sub/notes.txt
    sender has exited
=== end 2026-12-12T16:13:10Z
```

</details>

Full logs and reference diff: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b19c7e836d279f8e3d7272b512114522f549c206/proofs/QubesOS__qubes-core-agent-windows__file-sender-symlinks/README.md

Written with AI assistance.
