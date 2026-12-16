# qubes-issues#11405: the test packer for the steps

Issue: https://github.com/QubesOS/qubes-issues/issues/11405.

`pack.py` writes a `qubes.Filecopy` stream with the entries given on its command line, in that order. So a Linux qube can send a tree that `qvm-copy` refuses, for example a directory symlink that points outside the copied folder. It is the test packer of the run in the issue. Only its second line, a comment, differs from the copy in the tracker under `work/` (commit 28c8ea2c).

## Use

    qrexec-client-vm <windows-qube> qubes.Filecopy /usr/bin/python3 pack.py d:other f:other/not-selected.txt:x d:fwd f:fwd/photo.txt:holiday l:fwd/more:../other

Each argument is one entry:

- `d:NAME` for a folder
- `f:NAME:DATA` for a file
- `l:NAME:TARGET` for a symlink

The logs of the run are in the test record [proofs/QubesOS__qubes-core-agent-windows__file-sender-symlinks](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/b19c7e836d279f8e3d7272b512114522f549c206/proofs/QubesOS__qubes-core-agent-windows__file-sender-symlinks).

Models used: test packer by Claude Fable 5.2 (one comment line edited by Claude Opus 5.5), text by Claude Opus 5.5.

Written with AI assistance.
