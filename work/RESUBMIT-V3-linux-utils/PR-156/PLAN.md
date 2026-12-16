# PLAN: QubesOS/qubes-linux-utils#156 (rewrite: code and text)

Author: Claude Opus 5.5 (lane RESUBMIT-V3-linux-utils, 16 Dec 2026). Open PR, no reviews; maintainer label "Low priority".

## Problem
Every file copy between qubes (qvm-copy, qvm-move, dom0 updates, backup restore through tar2qfile) checksums all data
with `Crc32_ComputeBuf()`, a one-table-lookup-per-byte loop, and moves it through a 4 KiB buffer in `copy_file()`;
users asked for a faster checksum in QubesOS/qubes-issues#5866 (and #7546, closed as its duplicate, where a maintainer
noted that some implementations are hardware accelerated). The PR head fixes this with a hand-written slicing-by-4
table (+142 lines) and a 382-line test, has tests inside the fix commits and carries Co-authored-by trailers.

## Code options
A. Keep the head, only split tests out of the fix commits and drop the trailers. Smallest work, but keeps a second
   hand-written CRC-32 (the repository already links zlib in gptfixer), 142 lines of tables a maintainer would carry,
   and is 35-50x slower than zlib-ng on Fedora (probe on the lab: 0.69 vs 0.018 CPU s/GiB in a qube).
B. Replace the body of `Crc32_ComputeBuf()` with zlib `crc32_z()` (the owner keeps its exported signature; all three
   callers unchanged), link `-lz` into libqubes-rpc-filecopy only, add `pkgconfig(zlib)` to the RPM BuildRequires and
   `zlib` to the Arch PKGBUILD (global list for build(), package list for runtime, as `icu` is), keep the 64 KiB buffer
   as its own commit. Debian already build-depends on libz-dev; shlibs adds zlib1g. One small test.
C. B without the buffer commit. Simpler PR, but the earlier lab run shows the buffer gives a further drop
   (sender qube CPU 0.61 -> 0.44 s per 512 MiB), and it is one line.

Maintainer preference, evidence: guide section 7 "Use defined constants and existing helpers instead of copies"
(#89, #98), "one way of doing a thing, not a third" (#150); #7546 pointed at accelerated implementations; the guide
asks for tests for changed behaviour (#87) without duplicating existing ones (#113).
Choice: B.

## Commits (tests first, 15 Dec rule; each builds and passes `make check` alone)
1. `qrexec-lib: add a test for the file copy checksum` - filecopy-test.c (22 lines: the CRC-32 check value with the
   data split at every point; an empty NULL buffer keeps the previous value), Makefile rule and `check`, .gitignore.
   Passes on main's byte loop (pins compatibility); fails on the zlib code without the empty-buffer guard.
2. `qrexec-lib: compute the file copy checksum with zlib` - crc32.c, Makefile `-lz`, RPM spec, PKGBUILD.
3. `qrexec-lib: copy file data in 64 KiB chunks` - one line; 64 KiB is qrexec's largest data message since R4.1
   (qubes-core-qrexec MAX_DATA_CHUNK_V3).
Left out: `make clean` of the test binary (validator-test isn't cleaned either; not this PR), a chunk-count test
(the buffer size has no user-visible behaviour), version/changelog/shlibs edits.

## Proof
Reuse the bare-metal run of the earlier rework (same design, 15 Dec, KSM off, official / checksum-only / both /
reverted arms, mixed old-new peers, Debian, dom0, backup restore) only if the built library is identical: compare
libqubes-rpc-filecopy.so.2 built from its tree and from this branch. If it differs, re-run on a lab.

## Text options
T1. Commit-message style body (repo median 21-26 words, #141, #138): what breaks, the change, why zlib; then the bold
    Testing and verification fold (3-5 sentences, one decisive before/after table of CPU seconds), one plain trace fold
    with the decisive lines, `Related to QubesOS/qubes-issues#5866`, the AI sentence.
T2. Long body with per-commit sections and benchmark tables (old head style). Rejected: maintainers' PRs here have no
    headings or tables in visible text; the old body was ~500 words.
Choice: T1. Visible text names the new runtime dependency on zlib for the library (a packaging fact a maintainer
needs) and the one trade-off seen in the lab: an old sender to a new receiver used about 0.5 s more sender CPU per
512 MiB. Title unchanged: `qrexec-lib: faster file copy checksum and 64 KiB chunks [perf:mid]`.

## Decision after round 1
B with T1 (test commit, zlib commit, buffer commit; tree 04cb1399946d716dd23bf2ffc74f741b4bc987a7). Subjects in the
directory's capitalized-sentence style without a prefix; title `Faster file copy checksum and 64 KiB chunks
[perf:low]` (maintainer label "Low priority"). Answers to every point: council round-1/RESPONSES.md.
