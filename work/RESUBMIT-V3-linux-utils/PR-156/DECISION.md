# QubesOS/qubes-linux-utils#156: rewrite (zlib checksum), written again in this lane

Lane RESUBMIT-V3-linux-utils, 16 Dec 2026, Claude Opus 5.5 (PI_MODEL=claude-opus-5-5; Fable 5.2 access constrained,
writer gate order Fable 5.1 -> Opus 5.5; this lane was started on Opus 5.5).

PR head read: 97b92690cc274a8cd0407161711f7d854a051045 (2 commits on caf6beb, 5 files, +531/-9). No reviews, no
maintainer comments (only the Codecov bot); label "Low priority" set by a maintainer. Open, mergeable.

## Decision: rewrite

The head is not what I would write today:

- Two CRC-32 implementations. Commit 1 hand-writes slicing-by-4 tables (crc32.c +142/-7) while the repository already
  uses zlib's `crc32()` for the same CRC-32 in gptfixer (`gptfixer/Makefile:4` `LDLIBS += -lz`, `gptfixer/gpt.c:313`)
  and `debian/control:11` already build-depends on `libz-dev`. Guide section 7: "Use defined constants and existing
  helpers instead of copies" (#89, #98), "one way of doing a thing, not a third" (#150); code skill C1.2, C3.7.
- Size: a 142-line table and loop where one library call does the job, plus a 382-line test program with its own
  bit-wise CRC, random generator and socket harness (C3.1, C4.3).
- Slower than the library: on the bare-metal lab (earlier rework's probe, 1 GiB in 64 KiB pieces, CPU s/GiB in a qube)
  main 1.87-1.96, this head 0.69-0.73, zlib 0.018-0.019 (Fedora 44 zlib-ng) and 0.197-0.207 (Debian 13 zlib 1.3.1).
- Tests are in the fix commits, and both commits carry a `Co-authored-by: sisyphus-dev-ai` trailer (user rules of
  14 and 15 Dec).

## Owner

- `Crc32_ComputeBuf()` (qrexec-lib/crc32.c, public in libqubes-rpc-filecopy.h:100) owns the checksum; all three callers
  (pack.c:37, unpack.c:98, copy-file.c:30) go through it, so it keeps its signature and calls `crc32_z()`.
- `copy_file()` (qrexec-lib/copy-file.c) owns the copy buffer; only its size changes.
- Existing helper reused: zlib, already a build dependency (Debian) and already linked by gptfixer.
- Places changed: crc32.c (the function), Makefile (link `-lz` into libqubes-rpc-filecopy only, test rule),
  copy-file.c (buffer), packaging build dependency (RPM `pkgconfig(zlib)`, Arch `zlib` beside `icu` in both lists).
- Duplication count, CRC-32 implementations in the repository: 2 on base (crc32.c table, zlib in gptfixer), 2 on the
  old head, 1 on this branch.

## Reuse of the earlier rework

The earlier rework RESUBMIT-CODE-linux-utils-w2 (15 Dec, Claude Opus 5.5 by its notes) chose the same design and ran
a bare-metal proof (lab dir RESUBMIT-CODE-linux-utils-w2/proof-for-publish/QubesOS__qubes-linux-utils__156-rev-zlib).
Its transcript is not on aws2 (no /srv/lanes/RESUBMIT-CODE-linux-utils-w2, no session dir), so its code counts as
unverified. I wrote every line of this branch again in this session, keeping its behaviour, and accepted or rejected
the open points of its council (round 2) in my own plan. The proof runs are reused only where the built library is the
same: I check that by building libqubes-rpc-filecopy from its tree and from mine and comparing the files (see FACTS.md).

## Commit layout (15 Dec rule: tests in their own commit)

1. `qrexec-lib: add a test for the file copy checksum` - test only; passes on main's byte loop.
2. `qrexec-lib: compute the file copy checksum with zlib` - the fix, packaging build dependency.
3. `qrexec-lib: copy file data in 64 KiB chunks` - one line, separate effect.

No test needs the fix: the checksum test pins compatibility (same CRC, empty buffer keeps the value), and the buffer
size has no user-visible behaviour to test. Title unchanged (`qrexec-lib: faster file copy checksum and 64 KiB chunks
[perf:mid]`); it still describes the branch. Kind `perf:mid` kept as the orchestrator listed it.
