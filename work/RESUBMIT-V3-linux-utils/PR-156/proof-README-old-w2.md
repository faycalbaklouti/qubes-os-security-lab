# qubes-linux-utils#156, revised: file copy checksum with zlib, 64 KiB chunks

With both commits, a 512 MiB copy between two Fedora 44 qubes used 0.44 CPU seconds in the sending qube and 0.60 in
the receiving one. The official packages used 1.64 and 1.71, and a build with both commits reverted used 1.66 and
1.75. These are medians of 5 interleaved runs on bare metal. Every copy arrived intact. That includes copies between
updated and not updated qubes in both directions, between Debian and Fedora qubes, from dom0, and through a backup
restore.

The PR branch has three commits on `main` 3272160, tree `04cb1399`:

- Add a test for the file copy checksum
- Compute the file copy checksum with zlib
- Copy file data in 64 KiB chunks

The test packages were built from an earlier version of the same two code commits, tree `11e4dbf9`, applied to
`v4.3.19`, the version installed on the test machines. That tree differs from this branch in one code comment and
in one build dependency for Arch Linux. Built from both trees with the same compiler, the file copy library and its
object files are byte for byte the same (`unit-branch/same-library-as-tested-tree.log`). The RPM spec and the Debian
files are the same in both trees. The touched files differ between `v4.3.19` and `main` only in lines the commits
don't change.

## Machines

- Bare-metal Qubes OS 4.3.2 with Xen 4.19.6 and dom0 kernel 6.18.66. Its dom0 has `qubes-utils-libs` 4.3.19 and
  zlib-ng-compat 2.2.3. KSM was off during the runs, so it doesn't affect the CPU times. Other tests ran on the
  machine at the same time, and each log lists their qubes.
- The test qubes are AppVMs with 2 vCPUs, 1000 MB and no network. Their template is `fedora-44-xfce` with
  zlib-ng-compat 2.3.3, or a clone of it with one test build.
- A second bare-metal Qubes OS 4.3.2 machine ran the Debian check. Its clone of `debian-13-xfce` has zlib 1.3.1 and the
  test build of `libqubes-rpc-filecopy2`.

## Builds

Each arm is a build of the repository's RPM spec in a Fedora container with the Qubes R4.3 repository. The scripts are
in `scripts/`, and `build/builds.txt` has the package hashes. Test builds carry the release label `luw2<arm>`.

| Arm | Source | The file copy library links zlib |
|---|---|---|
| official | the Qubes package `4.3.19-1.fc44` | no |
| checksum commit only | `v4.3.19` and `a02b4614` | yes |
| both commits | `v4.3.19` and both commits | yes |
| both reverted | both commits and their reverts, tree equal to `v4.3.19` | no |

rpm adds the zlib dependency to `qubes-utils-libs` by itself. The Debian package gets `zlib1g` from shlibs, built with
`dpkg-buildpackage` in a Debian 13 container. An Arch Linux container ran `make -C qrexec-lib all check`. The RPM
build ran the new test in its check step.

## Copies

Each row is 5 runs of `qvm-copy-to-vm` with a 512 MiB file, interleaved with the other rows. CPU is the busy time of
the whole qube over the copy, so it includes qrexec and the kernel. The table shows medians, with the range of the 5
runs in brackets.

| Sender -> receiver | Wall (s) | Sender qube CPU (s) | Receiver qube CPU (s) |
|---|---|---|---|
| official -> official | 2.06 [1.82-2.46] | 1.64 [1.53-1.72] | 1.71 [1.66-1.78] |
| checksum commit only, both ends | 1.21 [0.97-1.67] | 0.61 [0.57-0.63] | 0.71 [0.70-0.74] |
| both commits, both ends | 0.97 [0.73-1.66] | 0.44 [0.41-0.50] | 0.60 [0.55-0.63] |
| both reverted, both ends | 2.02 [1.79-2.11] | 1.66 [1.55-1.93] | 1.75 [1.69-1.93] |
| official -> both commits | 1.82 [1.63-2.57] | 2.32 [1.74-2.39] | 1.25 [0.82-1.49] |
| both commits -> official | 2.05 [1.73-2.71] | 0.53 [0.45-0.60] | 1.71 [1.63-1.86] |

Every copy exited 0, and the received file had the same SHA-256 as the source. The raw output is in
`logs/fedora-and-dom0.log`.

A sender that isn't updated yet uses more CPU when the receiver is updated. Five more interleaved rounds show that the
checksum commit alone causes this (`logs/followup.log`):

| Sender -> receiver | Wall (s) | Sender qube CPU (s) | Receiver qube CPU (s) |
|---|---|---|---|
| official -> official | 1.90 [1.83-2.09] | 1.81 [1.70-2.00] | 1.87 [1.73-2.01] |
| official -> checksum commit only | 1.77 [1.59-1.87] | 2.31 [2.27-2.53] | 1.45 [1.32-1.65] |
| official -> both commits | 1.76 [1.63-1.91] | 2.32 [2.27-2.42] | 1.50 [1.41-1.58] |

The copy finishes sooner and the receiver uses less CPU. But the old sender's qube uses about 0.5 s more per 512 MiB.
I didn't measure why. An updated sender's qube uses 0.41 to 0.60 s.

## The checksum alone

`scripts/crcprobe.c` times each checksum over 1 GiB in 64 KiB pieces inside a qube. The table shows CPU seconds per
GiB over 5 runs.

| Qube | Byte loop on `main` | Previous version of this PR | zlib |
|---|---|---|---|
| Fedora 44, zlib-ng-compat 2.3.3 | 1.87-1.90 | 0.69-0.70 | 0.018-0.019 |
| Debian 13, zlib 1.3.1 | 1.92-1.96 | 0.69-0.73 | 0.197-0.207 |

All three agree on 320,114 inputs. They are every length up to 5,000 at 16 alignments with 4 start values, and 50
chained runs over 3 MiB.

## Also checked

- Directory trees between updated and official qubes in both directions arrived intact, with their symlinks. The
  trees have 207 files, 4 symlinks, an empty file and files of 65,536 and 65,537 bytes.
- After `qvm-move-to-vm` the source was gone and the received file matched.
- An interrupted copy left nothing behind. The sender was killed 0.5 s into a 2 GiB copy, with an updated pair and
  with an official pair.
- Copies of a 64 MiB file from dom0 arrived intact. dom0's own library sent to an updated qube. The updated fc41
  library sent to an official and to an updated qube. For those two commands dom0 loaded the updated library through
  `LD_LIBRARY_PATH`, and the installed package stayed as it was.
- A restore from a backup kept in a qube ended with "-> Done." in three setups. `qvm-backup-restore --verify-only`
  streams the backup through tar2qfile in the qube into the dom0 unpacker. The setups were an updated qube with the
  library of dom0, an updated qube with the updated dom0 library, and an official qube with the updated dom0 library.
- A Debian 13 qube with the update sent to and received from an updated and an official Fedora 44 qube. All 8
  transfers of a 64 MiB file and a directory tree arrived intact (`logs/debian.log`). These copies connect the file
  copy agent of one qube to the `qubes.Filecopy` service of the other through dom0, as dom0's `qvm-copy-to-vm` does.
- The test commands of the repository's CI pass on `main` and on each of the three commits
  (`unit-branch/per-commit-ci.log`). They are the imgconverter tests, the qrexec-lib checks with the coverage flags of
  CI, and the gptfixer test. The qrexec-lib checks also pass with gcc ASan and UBSan.
- The new test passes with the old checksum code of `main` (the first commit). It fails without the guard for empty
  calls (`unit-branch/arms-and-sanitizers.log`).
- A clang build doesn't get past the first compile step, on `main` as on the branch, because the Makefile passes
  `-pie` when compiling.

## Not covered

- An Arch Linux template. Only the library build and `make check` ran, in an Arch container.
- A real `qubes-dom0-update`. Its receiver, the dom0 unpacker, ran in the restore check.
- Another test on the machine restarted qubesd during a first attempt of the follow-up rounds. I discarded that output
  and repeated the rounds.

## Qube names in the logs

| Name | Role |
|---|---|
| `test-s1`, `test-s2` | official packages, AppVMs of `fedora-44-xfce` |
| `test-c1`, `test-c2` | checksum commit only, template `test-t-crc` |
| `test-b1`, `test-b2` | both commits, template `test-t-both` |
| `test-r1`, `test-r2` | both reverted, template `test-t-rev` |
| `test-bk` | an empty qube used as backup content |
| `test-d1` | Debian 13 with both commits, template `test-td` |
| `test-f1`, `test-fs` | Fedora 44 with both commits (template `test-tf`), Fedora 44 official |

The scripts use the short codes after `test-`. A test policy allowed `qubes.Filecopy` only between these qubes. The
policy and the qubes were removed afterwards.

Written with AI assistance: AI agents built the packages, ran every test on this page and wrote this text, with no step done by hand.
