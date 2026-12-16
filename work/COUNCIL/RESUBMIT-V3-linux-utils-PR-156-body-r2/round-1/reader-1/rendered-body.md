File copies use too much CPU in both qubes. Each side computes the checksum with one table lookup per byte. The copy loop moves 4 KiB at a time. This affects every qvm-copy and qvm-move, copies from dom0 and verification of backups restored from a qube.

Use zlib's crc32_z() for the checksum and copy files in 64 KiB chunks, the largest qrexec data message since R4.1. The checksum stays the same, so old and new versions can exchange files. The first commit adds a small checksum test.

zlib is faster than the hand-written slicing-by-4 table it replaces. gptfixer already uses zlib for the same CRC-32. It's installed in dom0 and the Fedora 44 and Debian 13 templates. Linking zlib adds a runtime dependency to the file copy library.

An older sender uses more CPU when copying to an updated qube.

[collapsed: Testing and verification]

[collapsed: Before and after, round 1 of 5 (512 MiB, Fedora 44 to Fedora 44)]

[collapsed: Official sender into each receiver, round 1 of 5]

[collapsed: CI commands on the last commit (the same result on main and each commit)]

Related to QubesOS/qubes-issues#5866

Written with AI assistance: users reported the slow checksum, and AI agents wrote the code and this text and ran the tests on bare-metal Qubes OS and on a build host, with nothing checked by hand.
