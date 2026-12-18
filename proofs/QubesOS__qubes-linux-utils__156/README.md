# qubes-linux-utils#156: file copy checksum with zlib, 64 KiB chunks

This page holds the test results for the revised
[QubesOS/qubes-linux-utils#156](https://github.com/QubesOS/qubes-linux-utils/pull/156). With both code commits in two
Fedora 44 qubes, a 512 MiB copy cost the sending qube 0.44 CPU seconds and the receiving qube 0.60. The official
packages cost 1.64 and 1.71, and a build with both commits reverted cost 1.66 and 1.75. Every copy arrived with a
matching SHA-256. That includes copies between updated and official qubes, between Debian and Fedora qubes, from dom0,
and a backup restore check.

As of 18 December 2026 the pull request is open at head `11ba3658`, whose tree is `04cb1399`, the branch described below. The
maintainers labelled it Low priority.

## What was tested

The branch has three commits on `main` 3272160, with tree `04cb1399`:

1. Add a test for the file copy checksum
2. Compute the file copy checksum with zlib
3. Copy file data in 64 KiB chunks

Below, "both commits" means the two code commits, 2 and 3.

The packages on the test machines come from an earlier version of the two code commits (tree `11e4dbf9`), applied to
`v4.3.19`, the version the machines had installed. That tree differs from the branch in one line of `crc32.c` and one
line of the Arch Linux build file. With the same compiler, both trees build the same file copy library, `crc32.o` and
`copy-file.o`, byte for byte ([unit-branch/same-library-as-tested-tree.log](unit-branch/same-library-as-tested-tree.log)).
The RPM spec and the Debian files are the same in both trees.

Between the installed version and `main`, the files the branch touches differ in one Makefile line and five spec lines. None of
them is a line the commits change.

## Machines

The Fedora and dom0 runs used a bare-metal Qubes OS 4.3.2 machine with Xen 4.19.6 and dom0 kernel 6.18.66. Its dom0
has `qubes-utils-libs` 4.3.19 and zlib-ng-compat 2.2.3. KSM was off (`ksm 0` in each log header), so page merging
doesn't affect the CPU numbers. Other tests shared the machine, and each log lists the domains that ran beside the
test qubes.

The test qubes are AppVMs with 2 vCPUs, 1000 MB of memory and no net qube. Their template is `fedora-44-xfce` with
zlib-ng-compat 2.3.3, or a clone of it with one test build installed
([logs/setup-stock-qubes.log](logs/setup-stock-qubes.log)).

The Debian runs used a second bare-metal Qubes OS machine, also with KSM off. There, a clone of the Debian 13 template
with zlib 1.3.1 got the Debian test build, and a clone of the Fedora 44 template got the Fedora test build.

## Builds

Each arm is the repository's own RPM spec, built in a Fedora container with the Qubes R4.3 repository
([scripts/build-all.sh](scripts/build-all.sh), [scripts/build/](scripts/build/)). Test builds carry the release label
`luw2<arm>`, so `rpm -q` shows which arm a qube runs. [build/builds.txt](build/builds.txt) has the source commit and
the package hashes of every arm.

| Arm | Built from | File copy library links zlib |
|---|---|---|
| official | the Qubes package `4.3.19-1.fc44` | no |
| checksum commit only | `v4.3.19` with the zlib commit | yes |
| both commits | `v4.3.19` with both code commits | yes |
| both reverted | both commits, then their reverts | no |

The library links can be seen in the `ldd` lines of [traces.md](traces.md). The RPM build ran the new test in its
check step ([build/rpm-check-excerpt.log](build/rpm-check-excerpt.log)).

The Debian packages were built with `dpkg-buildpackage` in a Debian 13 container. Their file copy library package
now depends on `zlib1g (>= 1:1.2.11.dfsg)`. In an Arch Linux container, `make -C qrexec-lib all check` ran the new test,
and the library links `libz.so.1`.

## 512 MiB copies

Each row is 5 runs of `qvm-copy-to-vm` with a 512 MiB file, interleaved with the runs of the other rows. CPU is the
busy time of the whole qube during the copy (user, nice, system, irq and softirq from `/proc/stat`), so qrexec and
the kernel count too. In the tables, "from" is the sending qube and "to" the receiving one. The table shows the median, with the range of the 5 runs in brackets.

| From -> to | Wall (s) | CPU, from (s) | CPU, to (s) |
|---|---|---|---|
| official -> official | 2.06 [1.82-2.46] | 1.64 [1.53-1.72] | 1.71 [1.66-1.78] |
| checksum commit only, both ends | 1.21 [0.97-1.67] | 0.61 [0.57-0.63] | 0.71 [0.70-0.74] |
| both commits, both ends | 0.97 [0.73-1.66] | 0.44 [0.41-0.50] | 0.60 [0.55-0.63] |
| both reverted, both ends | 2.02 [1.79-2.11] | 1.66 [1.55-1.93] | 1.75 [1.69-1.93] |
| official -> both commits | 1.82 [1.63-2.57] | 2.32 [1.74-2.39] | 1.25 [0.82-1.49] |
| both commits -> official | 2.05 [1.73-2.71] | 0.53 [0.45-0.60] | 1.71 [1.63-1.86] |

All 30 copies exited 0, and each received file had the SHA-256 of its source
([logs/fedora-and-dom0.log](logs/fedora-and-dom0.log)).

## Official sender into an updated receiver

An official sender uses more CPU when the receiver is updated (2.32 s in the table above). Five more interleaved
rounds show that the checksum commit alone causes this ([logs/followup.log](logs/followup.log)):

| From -> to | Wall (s) | CPU, from (s) | CPU, to (s) |
|---|---|---|---|
| official -> official | 1.90 [1.83-2.09] | 1.81 [1.70-2.00] | 1.87 [1.73-2.01] |
| official -> checksum commit only | 1.77 [1.59-1.87] | 2.31 [2.27-2.53] | 1.45 [1.32-1.65] |
| official -> both commits | 1.76 [1.63-1.91] | 2.32 [2.27-2.42] | 1.50 [1.41-1.58] |

In this case the copy still finishes sooner and the receiver uses less CPU. But the old sender's qube uses about 0.5 s
more per 512 MiB, and the cause wasn't measured. Once the sender is updated as well, its qube uses 0.41 to 0.60 s.

A first attempt at these rounds broke when another test on the machine restarted qubesd, and its output was dropped.
The rounds above come from the repeated run, whose script waits for qubesd before each copy
([scripts/t156r2.sh](scripts/t156r2.sh)).

## The checksum alone

[scripts/crcprobe.c](scripts/crcprobe.c) times three checksum functions over 1 GiB in 64 KiB pieces. They are the byte
loop of `main`, the slicing-by-4 code of the earlier version of this PR, and zlib's `crc32_z()`. The table shows CPU
seconds per GiB, as the range over 5 rounds inside a qube.

| Qube | Byte loop of `main` | Earlier version of this PR | zlib |
|---|---|---|---|
| Fedora 44, zlib-ng-compat 2.3.3 | 1.87-1.90 | 0.69-0.70 | 0.018-0.019 |
| Debian 13, zlib 1.3.1 | 1.92-1.96 | 0.69-0.73 | 0.197-0.207 |

Before timing, the probe checks that all three give the same result on 320,114 inputs. These are every length from 0
to 5,000 bytes at 16 alignments with 4 start values, and 50 chained runs over 3 MiB. All three also give the standard
check value `cbf43926`. The Fedora row is in [logs/fedora-and-dom0.log](logs/fedora-and-dom0.log), the Debian row in
[logs/debian.log](logs/debian.log). The same probe on two build hosts outside Qubes OS is in [probe/](probe/).

## Other checks

- Directory trees arrived intact from an updated to an updated qube, from an official to an updated qube and from an
  updated to an official qube. Each tree has 207 files, 4 symlinks, an empty file and files of 65,536 and 65,537
  bytes. The digest of all files, the symlink target and the file sizes matched.
- `qvm-move-to-vm` in the same three pairs removed the source, and the received file matched.
- From dom0, a 64 MiB file arrived intact in three cases. dom0's own library sent to an updated qube, and the updated
  fc41 library sent to an official and to an updated qube. For the updated library dom0 loaded it through
  `LD_LIBRARY_PATH`, so the installed package stayed as it was.
- `qvm-backup-restore --verify-only` ended with "-> Done." in three setups. It reads a backup kept in a qube through
  `tar2qfile` in that qube and the unpacker in dom0. The setups were an updated qube with dom0's own unpacker, an
  updated qube with the updated dom0 unpacker, and an official qube with the updated dom0 unpacker.
- A Debian 13 qube with the update sent to and received from an updated and an official Fedora 44 qube. All 8 transfers
  of a 64 MiB file and a directory tree arrived intact ([logs/debian.log](logs/debian.log)). These transfers join the
  file copy agent of one qube to the `qubes.Filecopy` service of the other in dom0, as `qvm-copy-to-vm` does.

An interrupted copy was tried twice. The first run killed the sender's file agent 0.5 s into a 512 MiB copy, in the
same three pairs. Afterwards the official receivers had no file, and the updated receiver had one:

```text
b1->b2 interrupted: left in receiver: 1
s1->b2 interrupted: left in receiver: 0
b1->s2 interrupted: left in receiver: 0
```

That copy had probably finished before the kill. The receiver writes into an unnamed temporary file and gives it its
name only after all data has arrived. This is the `O_TMPFILE` code in `qrexec-lib/unpack.c`. The script didn't record
the size of that file.

The second run killed the sender 0.5 s into a 2 GiB copy, with an updated pair and with an official pair. Both
receivers' incoming folders were empty afterwards, and the used space in their home was 2 MiB, as before the copy
([logs/followup.log](logs/followup.log)). The last progress line before the kill was `sent 0/2097152 KB`, so this run
doesn't show how much data had gone through.

## Unit tests

- The test commands of the repository's CI pass on `main` and on each of the three commits: the imgconverter tests,
  the qrexec-lib checks with the coverage flags of CI, and the gptfixer test
  ([unit-branch/per-commit-ci.log](unit-branch/per-commit-ci.log)).
- The new test passes with the old checksum code of `main`, which is what the first commit tests. It fails once the
  guard for empty calls is removed:

  ```text
  filecopy-test: filecopy-test.c:20: main: Assertion `Crc32_ComputeBuf(check, NULL, 0) == check' failed.
  ```

  The qrexec-lib checks also pass with gcc ASan and UBSan
  ([unit-branch/arms-and-sanitizers.log](unit-branch/arms-and-sanitizers.log)).
- A clang build with warnings as errors stops at the first object, because the Makefile passes `-pie` to compile
  steps. That flag
  comes from `main`, and the branch doesn't touch it. CI builds with gcc.

[unit/](unit/) keeps the logs of the unit runs of the earlier session on 15 Dec. Two of its files are empty. The logs
in [unit-branch/](unit-branch/) cover the same checks on this branch.

## Not covered

- An Arch Linux template. Only the library build and `make check` ran, in an Arch container.
- A real `qubes-dom0-update`. Its receiving side, the dom0 unpacker, ran in the restore check.

## Files on this page

| Path | Contents |
|---|---|
| [traces.md](traces.md) | the log lines of each run, one fold per run |
| [logs/](logs/) | full output of the qube runs |
| [unit-branch/](unit-branch/) | CI commands on each commit, test arms, same-library check |
| [build/](build/) | package hashes, RPM check step |
| [probe/](probe/) | checksum probe on the build hosts |
| [scripts/](scripts/) | build, setup and test scripts |

## Qube names in the logs

The scripts use the part of each name after `test-`. A test policy allowed `qubes.Filecopy` only between qubes tagged
`test`.

| Name | Role |
|---|---|
| `test-s1`, `test-s2` | official packages, AppVMs of `fedora-44-xfce` |
| `test-c1`, `test-c2` | checksum commit only, template `test-t-crc` |
| `test-b1`, `test-b2` | both commits, template `test-t-both` |
| `test-r1`, `test-r2` | both reverted, template `test-t-rev` |
| `test-bk` | an empty qube used as backup content |
| `test-d1` | Debian 13 with both commits, template `test-td` |
| `test-f1`, `test-fs` | Fedora 44 with both commits (template `test-tf`), Fedora 44 official |

Written with AI assistance: AI agents built the packages and ran the tests, and Claude Opus 5.5 revised this text with a review by GPT 6.3 Astra, with nothing done by hand.

<!-- models: QubesOS/qubes-linux-utils#156 -->
## Models used for each step of QubesOS/qubes-linux-utils#156

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json after DEEP-ATTRIB: found in the 9-12 Dec expansion passes, no record names the session); the problem itself was reported by users in QubesOS/qubes-issues#5866 |
| verification | Claude Opus 5.5 (lane RESUBMIT-CODE-linux-utils-w2, 15 Dec: bare-metal runs on the proof page, by that lane's notes; transcript not readable on aws2); Claude Opus 5.5 (this lane, 16 Dec: CI on every commit, test arms, same-library check; transcript /srv/lanes/RESUBMIT-V3-linux-utils/out.jsonl on aws2); earlier proof of the old head by Claude Opus 5.5 (L3-e2e-ipc, 12 Dec, replaced) |
| code | Claude Opus 5.5 (this lane, 16 Dec: all three commits written in this session; writer gate pick while Fable 5.2 access is constrained; transcript /srv/lanes/RESUBMIT-V3-linux-utils/out.jsonl on aws2). The old head was written by Claude Opus 5.5 (session 01a25998, 9 Dec) and is replaced entirely. |
| tests | Claude Opus 5.5 (this lane): qrexec-lib/filecopy-test.c |
| review | GPT 6.3 Astra: council round 1 plan (blocking, answered), round 2 patch (clean), round 3 shape (ship, tree 04cb1399), 16 Dec, GPT 6.3 Astra: prose cut and reader round, 16 Dec, GPT 6.3 Astra: body-r2 prose round 1 (cut and reader on body and title, clean), 16 Dec, GPT 6.3 Astra: body-r2 plan rounds 1 and 2 (blocking, answered in RESPONSES.md), 16 Dec, GPT 6.3 Astra: prose round 2 (cut and reader, clean), 16 Dec, on the full body and title after the pre-judge hold, GPT 6.3 Astra: earlier rework council rounds 1-2, 15 Dec (Gemini critics timed out), unknown: pre-posting review of the original PR (attribution.json) |
| text | Claude Opus 5.5 (prose_writer.py body-r2 draft, 16 Dec; its WRITER-OUT line names claude-opus-5-5, the writer gate's pick while Fable 5.2 is constrained); Claude Opus 5.5 (this lane: corrected FACTS.md, CI fold from the log, Related line moved to the end, disclosure sentence, title; two whole-sentence deletions after the cut); GPT 6.3 Astra (cut round RESUBMIT-V3-linux-utils-PR-156-body-r2 round 1). Final body is that round's cut text minus two deleted sentences, no words added. Earlier bodies (Claude Fable 5.1 draft, GPT 6.3 Astra cut rounds 1-2 of -prose) are replaced. |
| kind judgement | Claude Opus 5.5 with GPT 6.3 Astra (council round 1): perf:mid -> perf:low, following the maintainer's 'Low priority' label |
<!-- /models: QubesOS/qubes-linux-utils#156 -->
