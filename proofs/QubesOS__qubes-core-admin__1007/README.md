# qubes-core-admin#1007: the backup's tar writer checks a whole zero buffer at once (withdrawn)

The backup tar writer scans each volume for zero blocks before writing it. With the pull request, the tar writer used less than half the user CPU time on bare-metal Qubes OS 4.3.2. It used 0.26 to 0.28 s instead of 0.67 s for a 2 GiB private volume, and about 2.9 s instead of 6.0 s for a 20 GiB template root. The tar streams after their headers had the same sha256 with both packages, and a backup and restore of a test qube worked with both. The run was on 12 December 2026 from 13:36 to 13:39 UTC, and its log is [`raw/run-1007.log`](raw/run-1007.log).

The pull request is [QubesOS/qubes-core-admin#1007](https://github.com/QubesOS/qubes-core-admin/pull/1007), "tarwriter: check a whole zero buffer at once", then titled "perf(tarwriter): check a whole zero buffer at once". This record tested its head `5ba01b24ab92f134361ab7dab3862e8048f7c83d` against the base `main`. On 16 December 2026 the audit [closed the pull request without merging it](https://github.com/QubesOS/qubes-core-admin/pull/1007#issuecomment-7767307899): no user had reported the scan as a problem, and the change cut its CPU time without showing that backups finish sooner.

## Result

| | `main` `e27c86b6` | PR head `5ba01b24` |
|---|---|---|
| user CPU, private volume, 2 runs | 0.67 s, 0.67 s | 0.26 s, 0.28 s |
| user CPU / wall, template root, 2 runs | 6.02 / 16.2 s, 6.05 / 16.3 s | 2.93 / 13.1 s, 2.87 / 13.2 s |
| `qvm-backup`, `--verify-only`, restore | rc 0, 0, 0 | rc 0, 0, 0 |

The tar stream after the header of the 2 GiB private volume has the sha256 `681bba3e...4221d1` and 220,632,576 bytes with both packages. The stream of the 20 GiB template root, with 6.1 GB of data, has the sha256 `7474043c...81ed55b4` and 6,086,436,864 bytes with both. With both packages the restored private volume had the sha256 of the original.

The eight runs of the tar writer, lines 36 to 39 and 75 to 78 of [`raw/run-1007.log`](raw/run-1007.log):

```text
[13:36:21] [before] tarwriter /dev/qubes_dom0/vm-e2e-l1-a-private run 1: header 1536 bytes (name x/img, realsize 2147483648); after-header sha256 681bba3e036cf5a2b341a1941616aa56a7c0c6da1305ac59c0082734bc4221d1; stream 220632576 bytes; tarwriter 1.55 s wall, 0.67 s user
[13:36:22] [before] tarwriter /dev/qubes_dom0/vm-e2e-l1-a-private run 2: header 1536 bytes (name x/img, realsize 2147483648); after-header sha256 681bba3e036cf5a2b341a1941616aa56a7c0c6da1305ac59c0082734bc4221d1; stream 220632576 bytes; tarwriter 1.52 s wall, 0.67 s user
[13:36:39] [before] tarwriter /dev/qubes_dom0/vm-e2e-l1-ntpl-root-1797071926-back run 1: header 1536 bytes (name x/img, realsize 21474836480); after-header sha256 7474043c130ea536d85b9156cfdcf175e760485515ef6c7750d1175481ed55b4; stream 6086436864 bytes; tarwriter 16.16 s wall, 6.02 s user
[13:36:55] [before] tarwriter /dev/qubes_dom0/vm-e2e-l1-ntpl-root-1797071926-back run 2: header 1536 bytes (name x/img, realsize 21474836480); after-header sha256 7474043c130ea536d85b9156cfdcf175e760485515ef6c7750d1175481ed55b4; stream 6086436864 bytes; tarwriter 16.33 s wall, 6.05 s user
[13:38:02] [after] tarwriter /dev/qubes_dom0/vm-e2e-l1-a-private run 1: header 1536 bytes (name x/img, realsize 2147483648); after-header sha256 681bba3e036cf5a2b341a1941616aa56a7c0c6da1305ac59c0082734bc4221d1; stream 220632576 bytes; tarwriter 1.16 s wall, 0.26 s user
[13:38:04] [after] tarwriter /dev/qubes_dom0/vm-e2e-l1-a-private run 2: header 1536 bytes (name x/img, realsize 2147483648); after-header sha256 681bba3e036cf5a2b341a1941616aa56a7c0c6da1305ac59c0082734bc4221d1; stream 220632576 bytes; tarwriter 1.21 s wall, 0.28 s user
[13:38:17] [after] tarwriter /dev/qubes_dom0/vm-e2e-l1-ntpl-root-1797071926-back run 1: header 1536 bytes (name x/img, realsize 21474836480); after-header sha256 7474043c130ea536d85b9156cfdcf175e760485515ef6c7750d1175481ed55b4; stream 6086436864 bytes; tarwriter 13.09 s wall, 2.93 s user
[13:38:30] [after] tarwriter /dev/qubes_dom0/vm-e2e-l1-ntpl-root-1797071926-back run 2: header 1536 bytes (name x/img, realsize 21474836480); after-header sha256 7474043c130ea536d85b9156cfdcf175e760485515ef6c7750d1175481ed55b4; stream 6086436864 bytes; tarwriter 13.15 s wall, 2.87 s user
```

<details><summary>The backup, verification and restore with both packages</summary>

Lines 43 to 51 of [`raw/run-1007.log`](raw/run-1007.log), `main`:

```text
[13:37:07] [before] qvm-backup rc done in 11.6071 s: 175411200 /var/tmp/e2e-l1-1007/bk-before/qubes-2026-12-12T133658

qubesadmin.backup: -> Done.
[13:37:16] [before] verify-only rc=0
qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
[13:37:36] [before] restore rc=0
[13:37:36] [before] restored as: e2e-l1-a-1
[13:37:40] [before] private volume sha256: original cb37b49e0d011943a790b02d52e2b919885c5d64bcd2e064ec2baf33f51302d3 restored cb37b49e0d011943a790b02d52e2b919885c5d64bcd2e064ec2baf33f51302d3 IDENTICAL
```

Lines 82 to 90, the PR head:

```text
[13:38:41] [after] qvm-backup rc done in 11.2218 s: 175411200 /var/tmp/e2e-l1-1007/bk-after/qubes-2026-12-12T133833

qubesadmin.backup: -> Done.
[13:38:50] [after] verify-only rc=0
qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
[13:39:11] [after] restore rc=0
[13:39:11] [after] restored as: e2e-l1-a-1
[13:39:15] [after] private volume sha256: original cb37b49e0d011943a790b02d52e2b919885c5d64bcd2e064ec2baf33f51302d3 restored cb37b49e0d011943a790b02d52e2b919885c5d64bcd2e064ec2baf33f51302d3 IDENTICAL
```

</details>

In the logs the test qube has a lab prefix before `a`, and the template clone is `ntpl`.

## How it was tested

The whole `main` qubes-core-dom0 package was installed on a Qubes OS 4.3.2 dom0: before is `main` `e27c86b6`, the merge base of the PR, and after is the PR head, both built as RPMs. The `qubes.xml` round trip from `main` to 4.3.53 was checked offline first. KSM was off in dom0, but other tests used the same machine during the timings.

1. The tar writer ran on two volumes that don't change between the runs. They are the private volume of a halted test qube and a saved revision of the 20 GiB root of a fedora-44-xfce clone. The command is `python3 -m qubes.tarwriter --override-name x/img <volume> - | tarhash.py`, twice per run. The member name in the tar header contains the PID of the writer (`GNUSparseFile.<pid>`), so [`raw/tarhash.py`](raw/tarhash.py) hashes everything after the file's own header: the GNU sparse map, the data and the end blocks.
2. `qvm-backup` of the test qube, with default compression and encryption, then `qvm-backup-restore --verify-only` and a full restore with `--rename-conflicting`. The restored private volume is compared with the original by sha256. The private volume holds 150 MiB of random data, 400 MiB of written zeros, and 200 times 4 KiB of random data followed by 1 MiB of zeros.

At the end the signed `qubes-core-dom0-4.3.53-1.fc41` was reinstalled, with `rpm -V` clean apart from the pre-existing `/var/run/qubes` note, and the restored test qubes were removed.

| Item | Version |
|---|---|
| Machine | bare-metal Qubes OS 4.3.2 test machine, 32 GiB |
| Xen | 4.19.6 |
| dom0 kernel | 6.18.64-1.qubes.fc41 |
| `qubes-core-dom0`, outside the test | 4.3.53-1.fc41, stock |
| `python3-qubesadmin`, `qubes-core-admin-client` | 4.3.36 |
| `qubes-core-qrexec-dom0` | 4.3.15 |
| Test qubes | based on fedora-44-xfce |

## Not covered

- The timings come from single pairs of runs on a shared machine: they show the direction, not a benchmark.
- An earlier attempt, [`raw/run-1007-try2.log`](raw/run-1007-try2.log), compared a qube that was started between the runs, and a template root that failed to read. This run replaces it.

## Files

| File | What it holds |
|---|---|
| [raw/run-1007.log](raw/run-1007.log) | this run |
| [raw/run-1007-try2.log](raw/run-1007-try2.log) | the earlier attempt |
| [raw/tarhash.py](raw/tarhash.py) | hashes a tar stream after the header of its member |
| [traces.md](traces.md), [traces/](traces/) | the run as folds, and the same steps as separate text files |
| [tested-paragraph.md](tested-paragraph.md) | the test summary written for the PR description |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
