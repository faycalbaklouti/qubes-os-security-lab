# Plan: QubesOS/qubes-linux-utils#156 (file copy checksum and buffer), revision

## Problem
File copies between qubes and from dom0 (`qvm-copy`, `qvm-move`, `qvm-copy-to-vm`) spend most of their CPU time in
`Crc32_ComputeBuf()`, a CRC-32 that looks up one table entry per byte (2.25 CPU s/GiB measured), and `copy_file()`
moves the data through a 4 KiB buffer, so each end makes one `read()` and one `write()` per 4 KiB. Users reported slow
copies in QubesOS/qubes-issues#5866.

## Current PR head (97b92690, 2 commits, `git diff --shortstat` against its base: 5 files, +531/-9)
Commit 1 replaces the byte loop with a hand-written slicing-by-4 CRC (crc32.c +142/-7) and adds a 382-line test program
`filecopy-test.c` with Makefile and .gitignore wiring. Commit 2 changes the buffer from 4 KiB to 64 KiB. Both commits
carry `Co-authored-by: sisyphus-dev-ai` and bodies of about 30 lines. No review yet; a maintainer labelled it "Low priority".

## Owner note (C1.2)
1. Owner: `Crc32_ComputeBuf()` (qrexec-lib/crc32.c, public API in libqubes-rpc-filecopy.h:100) computes the checksum;
   `copy_file()` (qrexec-lib/copy-file.c:14) owns the data buffer.
2. Existing helper: zlib `crc32()`/`crc32_z()` is the same CRC-32 (same polynomial, pre/post inversion, 0 start, chaining).
   This repository already links it in gptfixer (gptfixer/gpt.c:313, gptfixer/Makefile `LDLIBS += -lz`); debian/control
   already Build-Depends on `libz-dev`.
3. Siblings: pack.c `write_all_with_crc()`, unpack.c `read_all_with_crc()` and `copy_file()` all call `Crc32_ComputeBuf()`;
   there is no other CRC code in qrexec-lib.
4. Places this revision will change: qrexec-lib/crc32.c, qrexec-lib/Makefile (link zlib), rpm_spec/qubes-utils.spec.in
   (BuildRequires), archlinux/PKGBUILD.in (runtime depends of the package that ships the library), qrexec-lib/copy-file.c.

## Options
A. Keep the code; only rewrite the commit messages (drop the trailers, shorten the bodies).
   + No code change after posting. - Keeps a second hand-written CRC-32 beside the zlib one the repository already uses
   (C1.2 item 2, C3.7), 142 lines where one call does the job (C3.1), and a 382-line test program for it (C4.3). It is
   also slower: probe on this host, 1 GiB in 64 KiB pieces, CPU s/GiB: main 2.25, PR head 0.92, Ubuntu zlib 1.3 0.21,
   Fedora 44 zlib-ng 2.3.3 0.019 (all three agree on 320,114 inputs).
B. `Crc32_ComputeBuf()` stays as the public wrapper and returns `crc32_z()`; link libqubes-rpc-filecopy with zlib; keep the
   64 KiB commit; drop filecopy-test.c.
   + One CRC-32 implementation in the repository; about +10/-90 lines; fastest; uses zlib-ng's hardware-accelerated CRC on
   Fedora 40+ and dom0 (fc41 has zlib-ng-compat 2.2.3), which is what #7546 asked for. - New runtime library dependency of
   libqubes-rpc-filecopy (zlib is already on every dom0 and template: rpm, dpkg and pacman need it); one packaging line in
   the RPM spec and one in the PKGBUILD; output differs from the old code only for a previous value above 32 bits, which
   the function's documented contract excludes ("accumulated CRC-32 value, must be 0 on first call") and no caller passes.
C. Only the 64 KiB buffer; drop the checksum commit.
   + One line. - Leaves the larger CPU cost (the checksum was 2.25 of 2.79 CPU s/GiB on the sending side in the earlier
   proof) and the checksum request in #7546 open.

Tests for B: B1 no new unit test, relying on the end-to-end copies between old and new libraries in both directions (the
behaviour that matters is wire compatibility) and the package builds; B2 a known-answer check in a new small test program
(new test target and .gitignore entry for one library call). B1 preferred: `make check` covers only libqubes-pure today,
and C3.2/C4.3 warn against new test machinery for a call into an existing library.

## Maintainers' preference (evidence)
- marmarek on #5866 (2026-02-06): "For anybody wanting to work on this - the 4k buffer is hardcoded here" -> keep commit 2.
- DemiMarie, #7546 (closed as a duplicate of #5866, which ben-grande linked on 2026-01-21): "Use a faster checksum
  implementation. IIRC some implementations are hardware accelerated nowadays." -> an existing accelerated library.
- Guide section 7: "one way of doing a thing, not a third" (#150); "Use defined constants and existing helpers instead of
  copies" (#89, #98) -> reuse zlib, which gptfixer already uses. Guide section 4: a needed packaging or shlibs change is
  stated in the PR description (#75).

## Shape
Two commits, as now (two separate changes; guide section 5), `qrexec-lib:` subjects, 2-4 line bodies, a bare
`QubesOS/qubes-issues#5866` line (the PR speeds copies up; it is not shown to fix the issue), no Co-authored-by, author
faycalbaklouti noreply, rebased on main 3272160. No version or changelog edits.

## Must keep working (C1.5)
Copies between patched qubes and between patched and stock qubes in both directions (old and new library side by side
during updates); dom0 to qube copies with dom0's stock library; directory trees with symlinks; qvm-move; an interrupted
copy; a Debian qube (classic zlib) and Fedora qubes (zlib-ng); RPM, Debian and Arch package builds. tar2qfile (backup
restore) uses the same function and is not run end to end.

## Proof
Bare-metal Qubes OS 4.3.2, KSM off, Fedora 44 qubes: stock/stock, patched/patched, both mixed directions and a reverted
build (tree equal to the base), 512 MiB x 3 runs, whole-qube CPU; the regression list above; a Debian 13 qube with the
patched .deb copying to and from a patched Fedora qube.

## Choice
B with B2: Crc32_ComputeBuf() returns crc32_z() with a zero-length guard, libqubes-rpc-filecopy links zlib (RPM BuildRequires and PKGBUILD depends), a 22-line known-answer test in make check, and the 64 KiB buffer as a second commit. Decided in round-1-RESPONSES.md; the sentence above about output differing only above 32 bits was wrong for an empty call with a NULL buffer, which the guard now keeps as before.
