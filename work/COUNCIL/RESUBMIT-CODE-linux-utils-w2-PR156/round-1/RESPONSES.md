# Round 1 (plan) responses, RESUBMIT-CODE-linux-utils-w2-PR156

Result of the round: incomplete. Only openai/gpt-6.3-astra answered (858 s); ai-gateway/gemini/gemini-4-neon and
ai-gateway/gemini/gemini-4-carbon both timed out at 900 s with an empty answer. Those two reviews count as not done (P6).
The same two Gemini routes timed out in most council rounds of other lanes during the same hour (RCBAW2-83,
RESUBMIT-CODE-video-companion-w2-48, FINDINGS-EXP-U34 round 3, RESUBMIT-CODE-core-admin-client-546,
RESUBMIT-CODE-manager-484 and others under /srv/lanes/council), so later rounds are run again until a second family answers.

`git diff --shortstat` against the base: before 5 files, +531/-9 (97b92690 on caf6beb); after the revision written from
this round, 7 files, +40/-105 (8985917b on main 3272160). The diff shrank.

## BLOCKING (gpt-6.3-astra)

1. `crc32_z()` changes the result for an empty call with a NULL buffer. Accepted, fixed in the owner. zlib returns 0 when
   `buf` is NULL; the old loop returned `inCrc32` for any empty call. `Crc32_ComputeBuf()` now returns `inCrc32` when
   `bufLen == 0` before calling `crc32_z()` (qrexec-lib/crc32.c, one branch with a one-line comment saying why). The PLAN
   sentence "output differs only for a previous value above 32 bits" was wrong for this case and is corrected in PLAN.md.
2. B1 removes the check that would catch this. Accepted: B2, shrunk. New `qrexec-lib/filecopy-test.c`, 22 lines, run by
   `make check` next to validator-test: the CRC-32 check value of "123456789" computed in two pieces at every split point
   (covers chaining and the non-NULL empty case at both ends) and `Crc32_ComputeBuf(check, NULL, 0) == check`. No
   reference implementation, random data or socket harness. Three arms recorded: the test passes with main's old
   crc32.c, passes with the revision, and fails with the guard removed
   (`filecopy-test.c:20: main: Assertion 'Crc32_ComputeBuf(check, NULL, 0) == check' failed`).
3. The timing plan can't separate what each commit buys. Accepted. The lab builds three packages from v4.3.19 (the
   installed version): the checksum commit alone, both commits, and both commits reverted (tree equal to v4.3.19); the
   official package is the fourth arm. Copies are interleaved between arms on bare metal with KSM off, and both elapsed
   time and whole-qube CPU per end are reported with their ranges. The probe of each CRC implementation in a qube is added.
4. The plan left out a caller (tar2qfile, backup restore) and the dom0 side. Accepted. Added to the proof: a restore from
   a backup kept in a qube (`qvm-backup-restore --verify-only`, which streams it through tar2qfile in the qube into
   qfile-dom0-unpacker in dom0), with a stock and a patched qube; and `qvm-copy-to-vm` from dom0 with dom0's library
   replaced by the patched fc41 build for those commands only (`LD_LIBRARY_PATH`, the installed package untouched, the
   loader's resolution shown with `ldd`). If a run can't be done, the claim is narrowed and the reason written in FACTS.md.

## NON-BLOCKING

- Keep the checksum in `Crc32_ComputeBuf()` and the buffer in `copy_file()`, reuse zlib: accepted, that is the revision.
- Runtime dependency: accepted. `-lz` is linked only into libqubes-rpc-filecopy, after its objects; libqubes-pure stays
  without it (`readelf -d` shows `libz.so.1` in the first only). The proof shows `rpm -qR` of the built
  qubes-utils-libs, the `Depends:` of the built libqubes-rpc-filecopy2 .deb, and the PKGBUILD depends line. No version,
  changelog or shlibs edits. The PR text will state the new library dependency (guide section 4, #75).
- 64 KiB needs a reason: accepted. The commit body gives it: 64 KiB is the largest data message of the qrexec protocol
  since R4.1 (`MAX_DATA_CHUNK_V3`, qubes-core-qrexec libqrexec/qrexec.h). Stack use: none of the callers (qfile-agent,
  qfile-unpacker, tar2qfile, vm-file-editor, qfile-dom0-agent, qfile-dom0-unpacker) start threads or change the stack
  limit (grep for pthread_create and setrlimit in qubes-core-agent-linux and qubes-core-admin-linux finds none).
- Distribution matrix and CI commands on base and head: accepted (Fedora and Debian qubes, mixed directions, trees with
  symlinks, qvm-move, interrupted copy; `make -C qrexec-lib check NO_REBUILD_TABLE=1` with CI's coverage flags, the
  imgconverter tests, gcc ASan/UBSan and clang -Werror all pass on the head).
- Two independently buildable commits, tests and packaging in the first: accepted; commit 1 alone builds and passes
  `make check`. Subjects: this directory's history uses capitalized sentences without a prefix (Marek's 30783de and
  973fe96, Demi Marie's commits), so both subjects follow that form; style-check reports no warning on either message.
- Prose remarks on the plan (W1, W4, W8, T7): accepted for the facts list; the plan is internal. "zlib is on every dom0
  and template" is replaced by what the tested systems show; "hardware-accelerated" is claimed only with the measured
  in-qube numbers; the implementations compared are named (main's crc32.c, the PR head's slicing-by-4, Ubuntu zlib 1.3,
  Fedora 44 zlib-ng-compat 2.3.3).
- The quoted maintainer comments don't select 64 KiB or zlib: agreed; FACTS.md presents both as conclusions from the
  measurements, with the two issue links.

## Choice

B with B2 (small known-answer test) and the zero-length guard, two commits, as above.
