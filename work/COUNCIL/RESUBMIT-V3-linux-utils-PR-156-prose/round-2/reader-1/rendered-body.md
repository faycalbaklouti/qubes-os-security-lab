During file copies, both qubes spend most of their CPU time computing the checksum, one table lookup per byte. Backup restore verification has the same cost.

Use zlib's crc32_z() and raise the copy size from 4 to 64 KiB. Identical checksums keep old and new versions compatible. gptfixer uses zlib for the same CRC-32. dom0 and the Fedora and Debian templates already have it. libqubes-rpc-filecopy now links zlib. 64 KiB is the maximum qrexec data payload since R4.1.

With an updated receiver, an official 4.3.19 sender uses 2.3 instead of 1.8 CPU seconds per 512 MiB. The copy finishes sooner and the receiver uses less CPU. The checksum commit alone causes the increase for unknown reasons. 

[collapsed: Testing and verification]

[collapsed: Before and after: 512 MiB copy, round 1 of 5 (logs/fedora-and-dom0.log)]

[collapsed: Official sender into each receiver, round 1 of 5 (logs/followup.log)]

Related to QubesOS/qubes-issues#5866

Written with AI assistance: users reported the slow checksum, and AI agents wrote the code and this text and ran every test on bare-metal Qubes OS, with nothing checked by hand.
