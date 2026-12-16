1. This PR reduces the CPU cost of copying files between qubes. It switches the checksum calculation to zlib and increases the copy buffer from 4 KiB to 64 KiB while preserving compatibility with older versions.

2. Both qubes spend too much CPU time copying files. This affects anyone using `qvm-copy`, `qvm-move`, copies from dom0, or backup verification during restores from a qube.

3. It replaces the existing CRC-32 implementation with zlib's `crc32_z()`, increases the copy chunk size, and adds a checksum test. The file copy library gains a runtime dependency on zlib.

4. zlib is faster, already implements the same checksum for `gptfixer`, and is installed in the environments named. The larger buffer matches the maximum qrexec data message size since R4.1.

5. I'd want to know why an older sender uses more CPU with an updated receiver, how large that regression is, and whether total CPU time and elapsed time still improve. I'd also check compatibility in both directions and whether the package dependencies cover all supported environments.

6. I would have skimmed these sentences:
   - “The first commit adds a small checksum test.”
   - “It's installed in dom0 and the Fedora 44 and Debian 13 templates.”
   - “Written with AI assistance: users reported the slow checksum, and AI agents wrote the code and this text and ran the tests on bare-metal Qubes OS and on a build host, with nothing checked by hand.”

7. Yes. The performance improvement is the reason to merge, and the older-sender regression is the reason to look closely. I'd want the results across all five runs, including CPU time on each side and elapsed transfer time.
