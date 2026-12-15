To build the sparse map before a backup writes a volume, `get_sparse_map()` reads all of it and compares every 512-byte block with a zero block in Python (`qubes/tarwriter.py:104-115` at cbc49fc8), also in its all-zero parts.

This checks a full, all-zero 400 KiB buffer with one comparison and skips the per-block loop. At the first block of such a buffer the loop only ends an open data block, which the new branch does too; partial buffers still go through the loop, so the sparse map and the archive do not change.

- Unit tests: `test_022_zero_buffers_not_scanned_per_block` fails on main (3200 blocks checked, not 800) and passes with the change. `test_020`/`test_021` pin the sparse map around buffer boundaries and for odd sizes (they pass on both). Full `./run-tests`, black, pylint and mypy as in CI: nothing new.
- Same output: byte-identical archives for 335 sparse files and the fedora-44-xfce template root image (20 GiB, 5.0 GiB of data), and the same tar stream from a qube's private volume on Qubes OS (below).

Tested on a bare-metal Qubes OS 4.3.2 machine (Xeon E-2386G, Xen 4.19.6, KSM off in dom0) with `qubes-core-dom0` RPMs built from main `e27c86b6` and from this PR with the package's spec, each installed in turn and qubesd restarted. With both, `python3 -m qubes.tarwriter` wrote the same stream from a halted qube's private volume (`5fb7a542...`, 347763712 bytes, PID fixed), and `qvm-backup` of that qube and `qvm-backup-restore --verify-only` returned 0. The signed 4.3.53 package was reinstalled afterwards (`rpm -V` clean). A second run on the same machine with the same two RPMs also did a full `qvm-backup-restore`; the restored private volume was byte-identical to the original with both, and a 20 GiB template root gave the same tar stream with both.

Scan CPU time in that dom0, with the `tarwriter.py` from each RPM, median (min-max) of interleaved runs, one fresh `python3` per run:

| input | runs | main | this PR |
|---|---|---|---|
| fedora-44-xfce root volume (20 GiB LV, 6.1 GB data) | 7 | 7.97 s (7.65-8.47) | 4.48 s (4.22-4.75) |
| empty 20 GiB volume | 7 | 7.45 s (7.31-8.11) | 2.30 s (2.09-2.45) |
| 2 GiB random data | 7 | 0.86 s (0.81-1.00) | 0.89 s (0.84-0.96) |
| worst case: every buffer zero but its last block (1 GiB) | 21 | 0.516 s (0.435-0.569) | 0.526 s (0.460-0.592) |

The per-block loop ran for 13.6 M instead of 41.9 M blocks of that root volume, and for 640 of the empty one. Wall time of the root-volume scan went from 11.1 s to 7.4 s here; it depends on the disk.

So in a Qubes dom0 the scan needs about 45% less CPU on a template root volume and about 70% less on an empty volume, with no change on random data and one extra compare per buffer in the worst case. An earlier run on a cloud VM outside Qubes (Xeon 6975P-C, Python 3.12, KSM state not recorded) showed the same pattern: template image 10.9 s -> 6.9 s, empty volume 10.7 s -> 4.8 s, worst case 0.335 s -> 0.347 s.

Commands, raw logs and RPM build logs: [benchmark and backup/verify run](https://github.com/faycalbaklouti/qubes-os-performance-review/blob/dce1c012e117024ea9bd25d86a6ec8f158536aeb/impl/maintenance/evidence/bare-metal-rpm-tarwriter/README.md), [full restore run](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/965608b557758d3f4cb51a2fe4aedaa5e39251ba/proofs/QubesOS__qubes-core-admin__1007/README.md).

`test_022` counts the per-block loop by shadowing `range` in the module; I can drop it if you prefer only the map tests.

release4.3 has the same loop: the code hunk applies as is, the test hunk needs main's `test_013` as context; I can send a 4.3 version. #970 and #939 also touch `tarwriter.py`; `git merge-tree` is conflict-free; I can rebase if needed.

<details><summary>Same tar stream, backup and verify with each RPM installed (bare metal)</summary>

```text
[14:23:52] KSM in dom0: run=0 pages_shared=0 full_scans=0; Xen: 4.19.6; dom0 6.18.64-1.qubes.fc41.x86_64; Qubes release 4.3.2 (R4.3);  Intel(R) Xeon(R) E-2386G CPU @ 3.50GHz
[14:23:55] private volume of e2e-px2-a: sha256 157a206da5f1410f85d1b2c9246938e1cf892ecef0873659f48d59f370f5577e (qube halted for the whole run)
[14:23:55] ##### ARM before: px2base1007 (qubes-core-admin e27c86b604addabc59b89ebac42cfe50f3fe2908)
[14:24:00] [before] now: qubes-core-dom0-4.4.1-1.px2base1007.fc41.noarch; installed tarwriter: 404d7f77a6586c0f3a621c0ee460a3c4b3a4957423e29bcc5038e8f4aead1e22  /usr/lib/python3.13/site-packages/qubes/tarwriter.py
[14:24:01] [before] tarwriter stream 1 of vm-e2e-px2-a-private: 5fb7a54206a3c790d157728b96ed89731905880836c7ada56ebb795ab92a4a66 347763712 bytes; -rw-r--r-- 0/0      2147483648 1970-01-01 00:00 private.img
[14:24:03] [before] tarwriter stream 2 of vm-e2e-px2-a-private: 5fb7a54206a3c790d157728b96ed89731905880836c7ada56ebb795ab92a4a66 347763712 bytes; -rw-r--r-- 0/0      2147483648 1970-01-01 00:00 private.img
[14:24:18] [before] qvm-backup rc=0 in 15.0 s: 256245760 bytes /var/tmp/e2e-px2/bk1007/bk/qubes-2026-12-12T142405
      qubesadmin.backup: -> Verifying e2e-px2-a...
      qubesadmin.backup: -> Done.
[14:24:30] [before] qvm-backup-restore --verify-only rc=0
[14:24:31] ##### ARM after: px2pr1007 (qubes-core-admin 5ba01b24ab92f134361ab7dab3862e8048f7c83d)
[14:24:36] [after] now: qubes-core-dom0-4.4.1-1.px2pr1007.fc41.noarch; installed tarwriter: 6d653d80ece04d767a83db33e29c9ecc736517c3ac7416b524ad1b0c2a24f780  /usr/lib/python3.13/site-packages/qubes/tarwriter.py
[14:24:37] [after] tarwriter stream 1 of vm-e2e-px2-a-private: 5fb7a54206a3c790d157728b96ed89731905880836c7ada56ebb795ab92a4a66 347763712 bytes; -rw-r--r-- 0/0      2147483648 1970-01-01 00:00 private.img
[14:24:38] [after] tarwriter stream 2 of vm-e2e-px2-a-private: 5fb7a54206a3c790d157728b96ed89731905880836c7ada56ebb795ab92a4a66 347763712 bytes; -rw-r--r-- 0/0      2147483648 1970-01-01 00:00 private.img
[14:24:54] [after] qvm-backup rc=0 in 15.4 s: 256245760 bytes /var/tmp/e2e-px2/bk1007/bk/qubes-2026-12-12T142441
      qubesadmin.backup: -> Verifying e2e-px2-a...
      qubesadmin.backup: -> Done.
[14:25:05] [after] qvm-backup-restore --verify-only rc=0
[14:25:05] --- restore stock qubes-core-dom0 (trap)
[14:25:12] rpm -V qubes-core-dom0: clean (only the pre-existing /var/run/qubes mode note)
```

The stream is `python3 -m qubes.tarwriter --override-name=private.img /dev/qubes_dom0/vm-e2e-px2-a-private` with `os.getpid` fixed, since the GNU sparse member name holds the PID. The backup times are single runs, not a speed claim.

</details>

<details><summary>Scan benchmark output (bare metal, KSM off)</summary>

```text
vm-fedora-44-xfce-root     stock    n= 7 cpu 7.969 (7.647-8.470)  wall 11.146 (10.531-12.440)  blocks=41943040 map=d94e8c079752 entries=223853 data=6082797568 maps_equal=True
vm-fedora-44-xfce-root     patched  n= 7 cpu 4.482 (4.215-4.746)  wall 7.433 (5.846-8.689)  blocks=13579040 map=d94e8c079752 entries=223853 data=6082797568 maps_equal=True
vm-e2e-px2-empty-private   stock    n= 7 cpu 7.447 (7.312-8.107)  wall 8.222 (7.897-8.891)  blocks=41943040 map=1c16037d75db entries=1 data=0 maps_equal=True
vm-e2e-px2-empty-private   patched  n= 7 cpu 2.302 (2.089-2.452)  wall 2.849 (2.408-3.197)  blocks=640 map=1c16037d75db entries=1 data=0 maps_equal=True
rand2g.img                 stock    n= 7 cpu 0.863 (0.809-0.995)  wall 1.226 (1.082-1.348)  blocks=4194304 map=e593c50b052f entries=1 data=2147483648 maps_equal=True
rand2g.img                 patched  n= 7 cpu 0.892 (0.836-0.964)  wall 1.251 (1.206-1.339)  blocks=4194304 map=e593c50b052f entries=1 data=2147483648 maps_equal=True
worst1g.img                stock    n=21 cpu 0.516 (0.435-0.569)  wall 0.593 (0.457-0.667)  blocks=2096800 map=f7f7aa40dd91 entries=2621 data=1341952 maps_equal=True
worst1g.img                patched  n=21 cpu 0.526 (0.460-0.592)  wall 0.614 (0.500-0.701)  blocks=2096800 map=f7f7aa40dd91 entries=2621 data=1341952 maps_equal=True
```

`stock` is `tarwriter.py` from the main RPM (`404d7f77...`), `patched` the one from this PR's RPM (`6d653d80...`). Odd rounds ran stock first, even rounds patched first. Other test qubes were running on the machine (load 1.7-3.6).

</details>

Written with AI assistance.
