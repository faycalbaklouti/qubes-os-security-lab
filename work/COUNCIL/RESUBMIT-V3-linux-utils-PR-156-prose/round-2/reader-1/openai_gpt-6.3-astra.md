1. File copies between qubes spend most of their CPU time computing CRC-32 checksums. This change uses zlib and larger copy buffers to speed up transfers, though an older sender uses more CPU when copying to an updated receiver.

2. Users copying files between qubes or verifying backup restores pay a high CPU cost for computing checksums. Both ends of a file copy incur that cost.

3. It replaces the byte-at-a-time checksum implementation with zlib's `crc32_z()`, links `libqubes-rpc-filecopy` against zlib, and increases the copy buffer from 4 to 64 KiB.

4. zlib produces compatible checksums, is already available in dom0 and the Fedora and Debian templates, and is already used by `gptfixer`. The larger buffer matches qrexec's maximum data payload.

5. I'd check whether the increase in CPU time on the older sender is consistent across all five runs, how much total CPU time and elapsed time improve, and whether the reverse version pairing was tested. I'd also check that backup restore verification benefits and that the package dependencies cover every supported installation.

6. I would have skimmed these sentences:
   - “gptfixer uses zlib for the same CRC-32.”
   - “dom0 and the Fedora and Debian templates already have it.”
   - “Written with AI assistance: users reported the slow checksum, and AI agents wrote the code and this text and ran every test on bare-metal Qubes OS, with nothing checked by hand.”

7. Yes. The older sender's CPU increase is quantified, but the receiver's savings and the reduction in elapsed time aren't. I'd open the section to see whether the gains justify that regression.
