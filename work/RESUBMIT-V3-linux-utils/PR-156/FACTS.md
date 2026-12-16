# FACTS: QubesOS/qubes-linux-utils#156

Title: `Faster file copy checksum and 64 KiB chunks [perf:low]`
Kind: perf, priority low (a maintainer labelled the PR "Low priority"; CPU time per copy, nothing breaks).

## Symptom (visible text: no measurements; they go in the Testing fold)
Both qubes of a file copy compute the file copy checksum one table lookup per byte, over all copied data, and the
copy loop moves data 4 KiB at a time. The proof page does not measure what share of the copy's CPU time the checksum
takes, so don't say "most"; say what the change saves (Testing fold).

## Who and when
Everyone who copies or moves files between qubes (qvm-copy, qvm-move, copies from dom0) or verifies a backup restored
from a qube (it streams through the same unpacker). Both sides pay it, for every byte copied.

## Cause
The checksum function looks up one table entry per byte, and both ends of a copy run it over all the data. The copy
loop also moves data 4 KiB at a time.

## The change (three commits)
1. Add a small test of the checksum: the standard CRC-32 check value with the data split at every point, and an
   empty buffer keeps the previous value. It passes on main's code.
2. Compute the checksum with zlib's crc32_z(). The checksum stays the same, so old and new versions can exchange
   files. The library now links zlib (RPM BuildRequires, Arch PKGBUILD; Debian already build-depends on libz-dev and
   gets zlib1g through shlibs). The hand-written 256-entry table and byte loop are removed.
3. Copy file data in 64 KiB chunks instead of 4 KiB; 64 KiB is the largest data message of the qrexec protocol
   since R4.1.

## Why this design
- zlib is already used in this repository for the same CRC-32 (gptfixer) and is already installed in dom0 and in the
  Fedora 44 and Debian 13 templates. Visible text may say exactly that and nothing about other templates (Arch and Whonix
  were not checked). The versions go in the Testing fold: dom0 zlib-ng-compat 2.2.3, fedora-44-xfce zlib-ng-compat
  2.3.3, Debian 13 zlib 1.3.1. zlib-ng, which Fedora ships, uses CPU acceleration.
- The issue that asked for this (QubesOS/qubes-issues#7546, closed as a duplicate of #5866) suggested "some
  implementations are hardware accelerated nowadays".
- An earlier version of this PR added a hand-written slicing-by-4 table (+142 lines); zlib replaces the table
  instead and is faster: checksum alone in a Fedora 44 qube 0.018-0.019 CPU s/GiB with zlib-ng against 1.87-1.90 for
  main's byte loop; Debian 13 zlib 1.3.1: 0.197-0.207 against 1.92-1.96.

## Trade-off a maintainer needs (visible)
- New runtime dependency of libqubes-rpc-filecopy on zlib.
- An older sender can use more CPU when it copies to an updated qube. Visible text states only this. The Testing fold
  may add that in these runs the median copy still finished sooner and the receiver used less, with: official sender into an
  updated receiver used 2.32 [2.27-2.42] s of sender-qube CPU per 512 MiB, against 1.81 [1.70-2.00] s into an
  official receiver; wall 1.76 vs 1.90 s; receiver 1.50 vs 1.87 s. The checksum commit alone causes it (2.31
  [2.27-2.53] s with only that commit). Why was not measured. Once both sides are updated the sender uses 0.44 s.

## Verification (Testing fold, 3-5 sentences)
- Where: bare-metal Qubes OS 4.3.2 (Xen 4.19.6), KSM off; test packages built from the repository's RPM spec and
  Debian files on top of v4.3.19 (the installed version), installed in template clones; the test qubes are app qubes
  with 2 vCPUs. Package builds and the Arch check ran in containers, the CI commands on a Linux build host.
- Before/after, 512 MiB copy between two Fedora 44 qubes, 5 interleaved runs, median [range], qube CPU seconds:
  official 1.64 [1.53-1.72] sender / 1.71 [1.66-1.78] receiver; both commits 0.44 [0.41-0.50] / 0.60 [0.55-0.63];
  both commits reverted 1.66 [1.55-1.93] / 1.75 [1.69-1.93]. Every copy arrived with a matching SHA-256.
- Regression checks: copies between updated and official qubes in both directions, Debian 13 <-> Fedora 44, from
  dom0, directory trees with symlinks, qvm-move, and backup restore verification all worked.
- Interrupted copy (do not say it "worked"): killing the sender 0.5 s into a 2 GiB copy left nothing in the receiver's
  incoming folder, with an updated pair and an official pair, but the log doesn't show how much data had gone through.
  In a 512 MiB run the updated receiver kept a file, probably a copy that had finished before the kill; its size was
  not recorded.
- Unit: the repository's CI commands (`.gitlab-ci.yml` checks:tests) pass on main and on each of the three commits; the new test passes on main's checksum and fails
  without the empty-buffer guard.
- Same library: the packages were built from an earlier version of these code commits; built from both trees, the
  file copy library is byte for byte the same (proof page).
- Untested: an Arch Linux template (only the library build and make check, in an Arch container); a real
  qubes-dom0-update run.
- Where the tests ran: the copy runs on bare-metal Qubes OS; the package builds, the Arch check and the CI commands
  in containers and on a build host outside Qubes OS.
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7493ef3f4dee0ac6e666f96201d047be5ef2911d/proofs/QubesOS__qubes-linux-utils__156/README.md

## Decisive verbatim lines (trace folds; one fold per run)
Each line is one `qvm-copy-to-vm <receiver> big.bin` of a 512 MiB file from the sender, run by the harness on the
proof page (scripts/), with the qube CPU read from /proc/stat before and after. The CI result is a sentence in the
Testing fold, not a trace fold: its log names the commits before their subjects were shortened (same trees as the
branch commits, as the proof page says), and quoting those hashes in the PR would confuse a reviewer.
Before/after (logs/fedora-and-dom0.log, round 1 of 5):
```
stock round 1 s1->s2: exit=0 wall=1.82 s sender_cpu=1.60 s receiver_cpu=1.70 s sha256=match
both round 1 b1->b2: exit=0 wall=0.97 s sender_cpu=0.48 s receiver_cpu=0.60 s sha256=match
reverted round 1 r1->r2: exit=0 wall=2.11 s sender_cpu=1.93 s receiver_cpu=1.93 s sha256=match
```
CI commands on the last commit (unit-branch/per-commit-ci.log; the same lines for main and each commit), run as
`python3 -m coverage run -m unittest discover -v imgconverter -p test.py`, then with
`CFLAGS="--coverage -DCOVERAGE" LDFLAGS=--coverage` `make -C qrexec-lib check NO_REBUILD_TABLE=1`, then
`gptfixer/test.sh`:
```
Ran 14 tests in 0.017s

OK
LD_LIBRARY_PATH=. ./validator-test
LD_LIBRARY_PATH=. ./filecopy-test
make-check-exit=0
gptfixer-test-exit=0
```
Official sender into each receiver (logs/followup.log, round 1 of 5):
```
stock round 1 s1->s2: exit=0 wall=1.90 s sender_cpu=1.75 s receiver_cpu=1.76 s sha256=match
stock->crc-only round 1 s1->c2: exit=0 wall=1.87 s sender_cpu=2.27 s receiver_cpu=1.32 s sha256=match
stock->both round 1 s1->b2: exit=0 wall=1.76 s sender_cpu=2.36 s receiver_cpu=1.52 s sha256=match
```
(s = official packages, c = checksum commit only, b = both commits, r = both reverted; qube CPU = whole-qube busy time
over the copy.)

## References
Related to QubesOS/qubes-issues#5866

## Disclosure (added by the lane, not the writer)
Written with AI assistance: users reported the slow checksum, and AI agents wrote the code and this text and ran the
tests on bare-metal Qubes OS and on a build host, with nothing checked by hand.
(The lane brief requires the disclosure to say who found the bug, who wrote the patch and the text, and who ran the
tests and where; the pre-judge allowed naming both places.)
