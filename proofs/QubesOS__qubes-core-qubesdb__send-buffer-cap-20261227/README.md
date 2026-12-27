# qubesdb-daemon: cap the send buffer at 64 MiB

Issue: https://github.com/QubesOS/qubes-issues/issues/11488
PR: https://github.com/QubesOS/qubes-core-qubesdb/pull/90

Commit 1 (fix) is `e39f1f0812c8ffae6e8de7c706de6f2a83f55c81`, tree `435967637850c20595afcb61a1c96b79ade7dcaf`. Commit 2 (tests) is `cc97760b8311435864471181a69eb13ac50efb14`, tree `c120a249fb7727bcf701df8c15a2466e50410e33`. The base is `main` `f018c1646439f1c1ae9a655798e87d6211ca864f`.

Proof folder: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/main/proofs/QubesOS__qubes-core-qubesdb__send-buffer-cap-20261227

A qube that stops reading its vchan ring can make dom0's `qubesdb-daemon` queue replies without limit. It sends small remove requests for nonexistent paths, which store no database entries. In base `daemon/buffer.c`, `buffer_append()` adds the new size, data offset and data count in 32-bit signed arithmetic. Near `INT_MAX` the sum wraps negative, the grow check passes, and the final `memcpy()` writes past the heap buffer.

The fix caps a buffer at `BUFFER_SIZE_MAX` (64 MiB) and checks the state and sizes with `size_t` arithmetic. It compacts a drained prefix in place, clamps growth to the cap, and returns 0 on refusal so the daemon drops the client or discards the stalled response. Replicated writes and removes flag the vchan for reconnect. The main loop owns the reconnect on Linux and on Windows. This matches the simple buffer limit suggested by @marmarek on QubesOS/qubes-core-qubesdb#80.

## The overflow on base buffer.c

The 32-bit signed overflow was reproduced on upstream `daemon/buffer.c` (`f018c1646439`) built with AddressSanitizer. A minimal C driver sets up a buffer with size 2147483640, data offset 0 and data count 2147483600, then appends 72 bytes through `buffer_append()`. That fast-forwarded state leaves 40 bytes in the buffer before a 72-byte append, hitting the same signed wraparound condition the flood reaches. The run gives:

```text
==893979==ERROR: AddressSanitizer: heap-buffer-overflow on address 0x709ea47ff7f8
WRITE of size 72 at 0x709ea47ff7f8 thread T0
    #0 memcpy
    #2 buffer_append .../qubes-core-qubesdb/daemon/buffer.c:78
0x709ea47ff7f8 is located 0 bytes after 2147483640-byte region
```

The simulation starts from `buffer_create()` with a buffer size of 8192 and queues only 72-byte remove replies for `/nonexistent`. It also drains 1 byte once after the first reply, which shifts the data count off a multiple of 72 so the 8 KiB growth lands exactly on `INT_MAX`. After 29,826,162 requests, the buffer size is 2147483647, the data offset is 0, the data count is 2147483591 and the new size is 72. The sum wraps to `-2147483633`, and the copy writes past the buffer.

Reaching this over vchan takes about 4 GiB of peak anonymous memory in dom0 and hours of single-core CPU, because the base code grows the buffer in 8 KiB steps. On smaller hosts, dom0 runs out of memory from the same flood well before the wraparound.

## What was verified

| Check | Result |
|---|---|
| `tests/test_buffer` on base `buffer.c` (gcc, ASan and UBSan) | `signed integer overflow: 72 + 2147483600 cannot be represented in type 'int'` at `buffer.c:63`, then `AddressSanitizer: unknown-crash` `WRITE of size 72` at `buffer.c:78` |
| `tests/test_buffer` on the fixed tree (gcc and clang, ASan and UBSan) | `all buffer tests passed` on both, `MAX_RSS_KB=369084` (gcc) and `367180` (clang) |
| `gcov` coverage (`daemon/buffer.c` and `daemon/db-cmds.c` unchanged since the Round 3 run) | `buffer.c` 89.33% of lines and 100% of 44 branches, growth, cap clamp and compaction hit, only the `malloc` out-of-memory lines unhit. `db-cmds.c` hits the `NULL, 0` flush, cap failure, normal buffering and replicated-write failure paths |
| libFuzzer `-runs=200` on the fixed tree | `Done 200 runs in 0 second(s)` |
| MinGW `x86_64-w64-mingw32-gcc -Wall -Werror` and `make OS=Windows_NT` against Qubes Windows Tools headers | exit 0 on base, Commit 1 and HEAD |
| Fedora 41 `BACKEND_VMM=xen` build | links `libvchan-xen.so.1` from Qubes OS 4.3.2 |
| 12-case harness over the real Linux `mainloop()` reconnect paths (ASan and UBSan) | all 12 pass |

```text
$ make -C tests clean all && /usr/bin/time -f 'MAX_RSS_KB=%M ELAPSED=%e' ./tests/test_buffer
../daemon/buffer.c:63:31: runtime error: signed integer overflow: 72 + 2147483600 cannot be represented in type 'int'
=================================================================
==1521683==ERROR: AddressSanitizer: unknown-crash on address 0x00007fffffd0 at pc 0x76df5e2fb303 bp 0x7ffec88a4ad0 sp 0x7ffec88a4278
WRITE of size 72 at 0x00007fffffd0 thread T0
    #0 0x76df5e2fb302 in memcpy ../../../../src/libsanitizer/sanitizer_common/sanitizer_common_interceptors_memintrinsics.inc:115
    #1 0x5ad6fc23b5a4 in buffer_append ../daemon/buffer.c:78
    #2 0x5ad6fc247737 in test_append_rejects_wraparound [...]/tests/test_buffer.c:78
    #3 0x5ad6fc24a908 in main [...]/tests/test_buffer.c:242
    #4 0x76df5d62a1c9  (/lib/x86_64-linux-gnu/libc.so.6+0x2a1c9) (BuildId: f4b9688e06e5cbd9a4d6ce8cb3c53d639fc8db42)
    #5 0x76df5d62a28a in __libc_start_main (/lib/x86_64-linux-gnu/libc.so.6+0x2a28a) (BuildId: f4b9688e06e5cbd9a4d6ce8cb3c53d639fc8db42)
    #6 0x5ad6fc23a744 in _start ([...]/tests/test_buffer+0x16744) (BuildId: b5d06239c7959bc71c538cd18cd134166504c2db)

Address 0x00007fffffd0 is located in the low shadow area.
SUMMARY: AddressSanitizer: unknown-crash ../../../../src/libsanitizer/sanitizer_common/sanitizer_common_interceptors_memintrinsics.inc:115 in memcpy
==1521683==ABORTING
Command exited with non-zero status 1
MAX_RSS_KB=15612 ELAPSED=0.03
```

```text
$ make -C tests clean all && /usr/bin/time -f 'MAX_RSS_KB=%M ELAPSED=%e' ./tests/test_buffer
buffer: refusing to grow past 67108864 bytes
buffer: invalid append size or state
buffer: invalid append size or state
buffer: refusing to grow past 67108864 bytes
buffer: refusing to grow past 67108864 bytes
buffer: refusing to grow past 67108864 bytes
buffer: refusing to grow past 67108864 bytes
buffer: refusing to grow past 67108864 bytes
buffer: refusing to grow past 67108864 bytes
vchan write failed, reconnecting
buffer: refusing to grow past 67108864 bytes
vchan write failed, reconnecting
buffer: refusing to grow past 67108864 bytes
vchan write failed, reconnecting
MAX_RSS_KB=369084 ELAPSED=0.48
all buffer tests passed
```

```text
$ make -C tests clean all CC=clang && /usr/bin/time -f 'MAX_RSS_KB=%M ELAPSED=%e' ./tests/test_buffer
buffer: refusing to grow past 67108864 bytes
buffer: invalid append size or state
buffer: invalid append size or state
buffer: refusing to grow past 67108864 bytes
buffer: refusing to grow past 67108864 bytes
buffer: refusing to grow past 67108864 bytes
buffer: refusing to grow past 67108864 bytes
buffer: refusing to grow past 67108864 bytes
buffer: refusing to grow past 67108864 bytes
vchan write failed, reconnecting
buffer: refusing to grow past 67108864 bytes
vchan write failed, reconnecting
buffer: refusing to grow past 67108864 bytes
vchan write failed, reconnecting
MAX_RSS_KB=367180 ELAPSED=0.47
all buffer tests passed
```

```text
$ ./fuzz/db-daemon_fuzzer -runs=200 fuzz/seed-corpus
Done 200 runs in 0 second(s)
```

```text
$ # In each of the three checkouts (base, Commit 1, HEAD), run:
$ cd daemon && CFLAGS=-Wno-unused-variable make OS=Windows_NT CC=x86_64-w64-mingw32-gcc QUBES_INCLUDES=[...] QUBES_LIBS=/nonexistent SYSTEMD=0 BACKEND_VMM=xen buffer.o db-cmds.o db-core.o db-daemon.o && echo "make-exit=$?" && ls *.o
-- base f018c16
x86_64-w64-mingw32-gcc -Wno-unused-variable -I../include -I. -g -Wall -Werror -pie -I[...] -DUNICODE -D_UNICODE -DBACKEND_VMM_xen   -c -o buffer.o buffer.c
x86_64-w64-mingw32-gcc -Wno-unused-variable -I../include -I. -g -Wall -Werror -pie -I[...] -DUNICODE -D_UNICODE -DBACKEND_VMM_xen   -c -o db-cmds.o db-cmds.c
x86_64-w64-mingw32-gcc -Wno-unused-variable -I../include -I. -g -Wall -Werror -pie -I[...] -DUNICODE -D_UNICODE -DBACKEND_VMM_xen   -c -o db-core.o db-core.c
x86_64-w64-mingw32-gcc -Wno-unused-variable -I../include -I. -g -Wall -Werror -pie -I[...] -DUNICODE -D_UNICODE -DBACKEND_VMM_xen   -c -o db-daemon.o db-daemon.c
make-exit=0
buffer.o
db-cmds.o
db-core.o
db-daemon.o
-- commit1 e39f1f0
x86_64-w64-mingw32-gcc -Wno-unused-variable -I../include -I. -g -Wall -Werror -pie -I[...] -DUNICODE -D_UNICODE -DBACKEND_VMM_xen   -c -o buffer.o buffer.c
x86_64-w64-mingw32-gcc -Wno-unused-variable -I../include -I. -g -Wall -Werror -pie -I[...] -DUNICODE -D_UNICODE -DBACKEND_VMM_xen   -c -o db-cmds.o db-cmds.c
x86_64-w64-mingw32-gcc -Wno-unused-variable -I../include -I. -g -Wall -Werror -pie -I[...] -DUNICODE -D_UNICODE -DBACKEND_VMM_xen   -c -o db-core.o db-core.c
x86_64-w64-mingw32-gcc -Wno-unused-variable -I../include -I. -g -Wall -Werror -pie -I[...] -DUNICODE -D_UNICODE -DBACKEND_VMM_xen   -c -o db-daemon.o db-daemon.c
make-exit=0
buffer.o
db-cmds.o
db-core.o
db-daemon.o
-- HEAD cc97760
x86_64-w64-mingw32-gcc -Wno-unused-variable -I../include -I. -g -Wall -Werror -pie -I[...] -DUNICODE -D_UNICODE -DBACKEND_VMM_xen   -c -o buffer.o buffer.c
x86_64-w64-mingw32-gcc -Wno-unused-variable -I../include -I. -g -Wall -Werror -pie -I[...] -DUNICODE -D_UNICODE -DBACKEND_VMM_xen   -c -o db-cmds.o db-cmds.c
x86_64-w64-mingw32-gcc -Wno-unused-variable -I../include -I. -g -Wall -Werror -pie -I[...] -DUNICODE -D_UNICODE -DBACKEND_VMM_xen   -c -o db-core.o db-core.c
x86_64-w64-mingw32-gcc -Wno-unused-variable -I../include -I. -g -Wall -Werror -pie -I[...] -DUNICODE -D_UNICODE -DBACKEND_VMM_xen   -c -o db-daemon.o db-daemon.c
make-exit=0
buffer.o
db-cmds.o
db-core.o
db-daemon.o
```

```text
$ readelf -d qubesdb-daemon | grep NEEDED
 0x0000000000000001 (NEEDED)             Shared library: [libvchan-xen.so.1]
 0x0000000000000001 (NEEDED)             Shared library: [libc.so.6]
```

## Not tested

- A live dom0 to guest vchan pair on Qubes OS 4.3.2. The bounded flood against a running `qubesdb-daemon` and the reconnect over Xen were prepared but did not finish, so the PR stays a draft until that run is complete.
- Windows runtime behavior. The `_WIN32` code was only cross-compiled.
- The pre-existing quadratic growth below the cap. The fix leaves the 8 KiB step in place and only clamps growth at 64 MiB.

## Environment

Linux x86_64, gcc 13.3.0, clang 18.1.3, `x86_64-w64-mingw32-gcc` 13-win32. The Linux builds used a local libvchan stub because system libvchan was not installed. The Fedora 41 build linked the Qubes OS 4.3.2 `libvchan-xen.so.1`. The MinGW build used Qubes Windows Tools headers from `qubes-windows-utils` at `4bc6bebc827e`. Its libvchan header came from `qubes-core-vchan-xen`. Runs of 27 Dec 2026.

## Files

<details><summary>Files in this folder</summary>

| File | What it is |
|---|---|
| `0001-daemon-cap-the-send-buffer-at-64-MiB.patch` | Commit 1: the fix, `daemon/` only |
| `0002-daemon-test-the-send-buffer-limit.patch` | Commit 2: the standalone test, `tests/` only |
| `f41-build.log` | the Fedora 41 `NEEDED` entries showing `libvchan-xen.so.1` |
| `review-r4-gemini-neon.md` | the independent cross-family review of the final tree |

</details>

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery and triage | Gemini 4 Carbon and Gemini 4 Neon |
| Fix and test code (rounds 1 to 4) | Claude Sonnet 5.6 and Claude Sonnet 5.5 |
| Independent code reviews (rounds 1 to 4) | Gemini 4 Neon |
| Issue, PR and proof prose | Claude Sonnet 5.6 |
| Prose review | Gemini 4 Neon |

</details>

Written with AI assistance: Claude Sonnet 5.6 wrote this page, Claude Sonnet 5.6 and Claude Sonnet 5.5 wrote the code and tests, Gemini 4 Neon reviewed the code and prose, with no hand check.
