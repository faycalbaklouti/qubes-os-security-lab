# Round 1 (plan) responses - RESUBMIT-V3-linux-utils-PR-156

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (only critic). Branch tree before and after this round:
04cb1399946d716dd23bf2ffc74f741b4bc987a7 (no code change; commit messages and plan changed).
`git diff --shortstat origin/main`: 7 files changed, 41 insertions(+), 105 deletions(-), before and after.
PR head before this lane: 5 files, +531/-9 against its base caf6beb.

## BLOCKING

1. New runtime dependency on zlib (C3.2). Rejected as a blocker, with evidence; the dependency stays visible in the
   PR text so the maintainer decides. zlib is already a build dependency of this repository (`debian/control:11`
   `libz-dev`; `rpm_spec/qubes-kernel-vm-support.spec.in:41` `pkgconfig(zlib)`; `gptfixer/Makefile:4` `-lz`).
   zlib1g has `Priority: required` in Debian (apt-cache on the lane host), and Fedora's rpm and systemd pull
   zlib-ng-compat, so every template and dom0 already has it installed (the lab's dom0 had zlib-ng-compat 2.2.3, the
   Fedora 44 template 2.3.3, Debian 13 zlib 1.3.1: earlier proof logs). The solution #7546 asked for (opened by
   DemiMarie, then a maintainer) is "Use a faster checksum implementation. IIRC some implementations are hardware
   accelerated nowadays." A maintainer's agreement before posting can't be had except through the PR itself; the
   body names the dependency in its visible text. Package dependency checks: the earlier builds show rpm adding
   `libz.so.1` to qubes-utils-libs and Debian's shlibs adding `zlib1g (>= 1:1.2.11.dfsg)` to libqubes-rpc-filecopy2
   (proof build/builds.txt); the Arch container `make check` passed with zlib 1:1.4-1.
2. Proof applicability. Answered with evidence, no rerun: the libqubes-rpc-filecopy.so.2, crc32.o and copy-file.o
   built from this branch and from the earlier rework's tree 11e4dbf9 (the source of the packages installed in the
   lab run) have the same sha256 (0a5b79f0..., 3e35981b..., ada35b1c...; PR-156/unit/compare.log). The two trees
   differ only in one comment line in crc32.c (same line count, so the debug line table is the same) and one
   `zlib` line in the global depends of archlinux/PKGBUILD.in. The RPM spec and Debian files are byte-identical,
   so the RPM and Debian package metadata the lab installed is what this branch produces; the PKGBUILD line only
   adds a build-time entry for Arch, which was never installed in the lab (stated as untested scope). The proof
   records the zlib versions, packages, commands and hashes already.
3. Mixed-version cost and the buffer commit. Answered from existing interleaved bare-metal runs (KSM off, 5 rounds
   each, logs/followup.log): an official sender used 1.81 [1.70-2.00] s CPU to an official receiver, 2.31
   [2.27-2.53] s to a checksum-only receiver and 2.32 [2.27-2.42] s to a both-commits receiver. So the checksum
   commit causes the old-sender cost, not the buffer. The buffer's own effect, both ends, 5 rounds:
   sender 0.61 [0.57-0.63] -> 0.44 [0.41-0.50] s, receiver 0.71 [0.70-0.74] -> 0.60 [0.55-0.63] s; ranges do not
   overlap on the sender. Choice B (keep the buffer commit) stands.
4. Text: accepted. The visible text gets only "an older sender can use more CPU when it copies to an updated qube";
   the numbers go in the bold Testing and verification fold; the trace folds are one per run (before/after copies,
   old-sender rounds, unit tests), decisive lines only.
5. CI commands: accepted and done. per-commit-ci.log runs the guide's exact CI (`coverage run -m unittest discover
   -v imgconverter -p test.py`, `CFLAGS="--coverage -DCOVERAGE" LDFLAGS=--coverage make -C qrexec-lib check
   NO_REBUILD_TABLE=1`, `gptfixer/test.sh`) on main and on every commit: all exit 0. arms-and-sanitizers.log: the
   new test passes on main's code (commit 1), passes on the head, fails with the empty-buffer guard removed
   (Assertion `Crc32_ComputeBuf(check, NULL, 0) == check' failed); gcc ASan+UBSan passes. clang fails on `-pie`
   in a compile step on main too (pre-existing build-flag issue, not this change).

## NON-BLOCKING

- Keep `Crc32_ComputeBuf()`, `crc32_z()`, the guard, `-lz` on the file-copy library only: agreed, as done.
- Keep the small test; skip the chunk-count assertion: agreed. Checking bytes and progress across 64 KiB: rejected;
  copy_file() keeps its loop and only the array size changes, and the lab copies include files of 65,536 and
  65,537 bytes and 512 MiB copies compared by SHA-256.
- Add `filecopy-test` to `clean`: rejected. The clean rule leaves `validator-test` (and the .so symlink targets'
  test binaries) too; the binary is in .gitignore like validator-test. Adding one name copies a half-fix; fixing
  both is unrelated cleanup (C3.3).
- `64 * 1024` with a comment: rejected. The old `4096` had no comment, the commit message gives the reason
  (qrexec's largest data message), and the value compiles to the proven library. Stack: the five callers are
  single-threaded programs with the default 8 MiB stack and copy_file() does not recurse.
- Commit 2 wording: accepted ("The checksum stays the same, so old and new versions can exchange files.";
  speed stated separately).
- Priority: accepted. A maintainer labelled the PR "Low priority"; the gain is CPU time per copy, not a broken
  feature. Title tag `[perf:low]`. Title: `Faster file copy checksum and 64 KiB chunks [perf:low]` (subjects now
  use this directory's capitalized-sentence style without a prefix: Marek's "Force C17 standard in
  qrexec-lib/validator-test.c", Demi Marie's "Better error message for forbidden symbolic links").
- "Every file copy" and "35-50x": accepted; the text says "file copies between qubes" and keeps the checksum-alone
  numbers on the proof page, labelled as such.
- Related-issue line and disclosure: agreed (`Related to QubesOS/qubes-issues#5866`).

## Choice

B with T1: test commit, zlib commit, buffer commit; tree 04cb1399. Recorded in PLAN.md.
