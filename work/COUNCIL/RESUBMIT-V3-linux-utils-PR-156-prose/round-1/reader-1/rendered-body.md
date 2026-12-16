Both qubes spend most of their CPU time during a file copy computing the checksum, with one table lookup per byte.  Backup restore verification pays the same way.

Use zlib's crc32_z() for the checksum and copy 64 KiB at a time instead of 4 KiB. The checksum value stays the same, so old and new versions still exchange files.  gptfixer already uses zlib for the same CRC-32. Every template and dom0 ship zlib. Fedora ships zlib-ng, which uses CPU acceleration. libqubes-rpc-filecopy now links zlib. RPM and Arch add a build dependency. Debian already has it. 64 KiB is the maximum qrexec data payload since R4.1. The first commit's new checksum test also passes on main.

An official 4.3.19 sender uses 2.3 CPU seconds per 512 MiB instead of 1.8 when copying to an updated qube. The copy finishes sooner and the receiver uses less CPU. The checksum commit alone causes the increase. Why is unclear. Once both sides are updated the sender is at 0.44 s.

[collapsed: Testing and verification]

[collapsed: Before and after: 512 MiB copy, round 1 of 5 (logs/fedora-and-dom0.log)]

[collapsed: Official sender into each receiver, round 1 of 5 (logs/followup.log)]

Related to QubesOS/qubes-issues#5866

Written with AI assistance: users reported the slow checksum, and AI agents wrote the code and this text and ran every test on bare-metal Qubes OS, with nothing checked by hand.
