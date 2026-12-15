# QubesOS/qubes-linux-utils#156: rewrite

Decision: rewrite. The PR head (97b92690, two commits, +531/-9) is not what I would write today. The revision is two
commits on main 3272160 (a02b4614, 8985917b), 7 files, +40/-105, tree 11e4dbf9786d0df158959d1c5356915f8e1f6e8d.

## Why not keep the head

- A second CRC-32 in the repository. Commit 1 of the head hand-writes slicing-by-4 tables (crc32.c +142/-7) while the
  repository already links zlib's `crc32()` for the same CRC-32 in gptfixer (gptfixer/gpt.c:313, gptfixer/Makefile
  `LDLIBS += -lz`) and debian/control already build-depends on `libz-dev`. C1.2 item 2 and C3.7: one place per idea;
  guide section 7: "Use defined constants and existing helpers instead of copies" (#89, #98), "one way of doing a thing,
  not a third" (#150).
- Size and tests. 142 lines where one library call does the job (C3.1), plus a 382-line test program with a bit-wise
  reference CRC, a random generator and a socket harness for it (C4.3: tests sized to the behaviour).
- Slower than the existing helper. Measured on the lab host, 1 GiB in 64 KiB pieces, CPU s/GiB: main's byte loop 2.25,
  the head's slicing-by-4 0.92, Ubuntu zlib 1.3 0.21, Fedora 44 zlib-ng-compat 2.3.3 0.019; all agree on 320,114 inputs
  (PR-156/probe-crc-*.txt). The issue that asked for a faster checksum (QubesOS/qubes-issues#7546, duplicate of #5866)
  said "IIRC some implementations are hardware accelerated nowadays".
- Commit metadata: both commits carry `Co-authored-by: sisyphus-dev-ai` (removed by the user's rule of 14 Dec) and bodies
  of about 30 lines with benchmark tables (the repository's median is 3 lines).

## The revision

1. "Compute the file copy checksum with zlib": `Crc32_ComputeBuf()` (the owner, public in libqubes-rpc-filecopy.h:100)
   keeps its signature and returns `crc32_z()`; for `bufLen == 0` it returns `inCrc32` as before, because zlib returns 0
   for a NULL buffer (found by the council, round 1). libqubes-rpc-filecopy links `-lz`; libqubes-pure does not.
   `BuildRequires: pkgconfig(zlib)` for the RPM, `zlib` in the PKGBUILD depends of qubes-vm-utils (the package that
   ships the library); Debian needs no edit (libz-dev is already a build dependency, shlibs adds zlib1g). A 22-line
   `filecopy-test.c` in `make check`: the check value in two pieces at every split point and the empty NULL call.
2. "Copy file data in 64 KiB chunks": the buffer of `copy_file()` from 4096 to 65536 bytes, the largest qrexec data
   message since R4.1 (qubes-core-qrexec `MAX_DATA_CHUNK_V3`). Kept as its own commit: separate change, separate effect
   in the lab (crc-only arm).

No version, changelog or shlibs edits. Both commits: author and committer faycalbaklouti noreply, unsigned, no trailer.

## Rules applied

C1.2 owner note (PLAN.md), C3.7 counts: CRC-32 implementations in the repository: 2 on base (crc32.c, zlib in gptfixer),
1 on the revision; on the old head 2. C3.8/CG4: council findings triaged in round-*-RESPONSES.md, shortstat before and
after. C6.4: the revision is smaller than the head. Tests: three arms recorded (passes with main's old crc32.c, passes
with the revision, fails with the guard removed). Shape round last, on tree 11e4dbf9.

## Who wrote what

Plan, code, commit messages, this file: Claude Opus 5.5 (lane RESUBMIT-CODE-linux-utils-w2, 15 Dec; Fable 5.2 was not
available at lane start, writer gate in family.note). The old head (97b92690) was written by other lanes on 8-9 Dec; none
of its lines are kept except the one-line buffer change, which the revision makes again in the same way.
