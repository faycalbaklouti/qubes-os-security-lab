# qfile-unpacker: mount/unmount race skips the QSB-014 bind mount on Qubes 4.4

On Qubes OS 4.4, two concurrent qfile-unpacker transfers can race, and an external rename then moves a subdirectory out of QubesIncoming/untrusted. With the bind mount active, the same rename fails with `EXDEV` (errno 18), the QSB-014 protection. `release4.3` is unaffected.

`qubes-rpc/qfile-unpacker.c:229-243` changes into the incoming directory, opens the directory path and its parent, and only then takes the exclusive `flock`. In the race, Transfer A bind-mounts and detaches with `umount2(..., MNT_DETACH)` between Transfer B's chdir and its mount check. Transfer B's parent descriptor stays on the detached bind mount (mnt_id mismatch). Then `is_mounted()` returns a false positive, the bind mount is skipped, and Transfer B later fails on exit at `umount2` with EINVAL.

## Result

The trace ran the unmodified main binary in a private Linux mount namespace on Ubuntu kernel 6.8.0-155-generic with gcc 13.3.0. `repro-trace.log` records the tested binary at commit `8966e19c77194cad518b24052cd387cb145b0086`. The recorded `qfile-unpacker.c` sha256 is `775dc944df9bca5ce33f0dafecba31824a01acf8e6a3f2860b8925a541e1fee7`. Commit `240165e72f322d314334a14808dc796bcca4f5c7` introduced the `flock` logic on main. It also introduced the `is_mounted` check. Current main HEAD is `b7b82087aaf33042bae818978a7606c12079c11d`.

| Run | External rename of `QubesIncoming/untrusted/subdir` | `umount2` result | Exit |
|---|---|---|---|
| Transfer A, `MS_BIND` active (control) | `rc=-1 errno=18` (Invalid cross-device link) | `rc=0` | 0 |
| Transfer B, A detaches during the race | `rc=0 errno=0` (moved out of chroot) | `rc=-1 errno=22` (Invalid argument) | 1 |

After the run, the fake home directory contained the moved subdirectory and `QubesIncoming`. The untrusted folder still held the two test files and `subdir_A`.

This was not tested in a live Qubes 4.4 qube, where `qubes.Filecopy` runs `qfile-unpacker` in the receiving qube. The reproduction runs the compiled `qfile-unpacker` binary in a private mount namespace. This folder holds a pre-fix reproduction only. No patched build was run.

## Files

`repro-trace.log` is the complete run output. `gen_stream.c` generates a filecopy stream with a test file. `race_sync_exdev.c` is the LD_PRELOAD helper that coordinates the two transfers. Its `chroot()` hook runs the external rename check just before `real_chroot(".")`, to see whether the EXDEV bind-mount barrier is active.

Written with AI assistance: this proof README was written by Claude Sonnet 5.6 from the recorded reproduction output and reviewed by `ai-gateway/gemini/gemini-4-neon`.
