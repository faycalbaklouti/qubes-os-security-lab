BLOCKING: none

NON-BLOCKING:
- Smallest change | Replace the bytewise CRC with `crc32_z()` and increase the existing copy buffer. Both changes address the reported CPU cost. The recorded 512 MiB runs show that the larger buffer alone reduced median sender CPU time from 0.61 to 0.44 seconds and receiver CPU time from 0.71 to 0.60 seconds after the CRC change.
- State ownership | `qrexec-lib/pack.c:14` and `unpack.c:93` own their respective running checksums. `crc32.c:5-11` remains the sole checksum implementation. `copy-file.c:14,19-23,30` owns the buffer size and updates the caller's checksum. No duplicate computation, filtering or scheduling was added.
- Existing helpers and fixtures | Searched for `Crc32_ComputeBuf`, `crc32`, `crc32_z`, `65536`, payload constants and checksum test vectors. `gptfixer/gpt.c:313-314` already uses zlib but has no reusable incremental checksum helper. `ioall.c:52` already handles partial writes. `validator-test.c:10-12` supplies the assertion convention, but its target links only the validation library. No existing CRC fixture or shared 64 KiB constant was found.
- Deletions and tests | Keep both assertions in `qrexec-lib/filecopy-test.c:17-20`. The split vector checks incremental compatibility. The NULL case checks preservation of a nonzero checksum, and the recorded run fails at line 20 when the guard is removed. Neither test merely exercises a guard.
- Effects beyond the checksum | `qrexec-lib/copy-file.c:14,33-34` increases stack use by 60 KiB and permits less frequent progress callbacks. The library gains a zlib dependency. The recorded mixed-version runs show higher CPU use by an old sender talking to an updated receiver, also with the checksum change alone. No public signature, wire format, comparison operator or existing test changed.

CHOICE: n/a

VERDICT: ship
