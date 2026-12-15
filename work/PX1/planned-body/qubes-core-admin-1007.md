To build the sparse map before a backup writes a volume, `get_sparse_map()` reads all of it and compares every 512-byte block with a zero block in Python (`qubes/tarwriter.py:104-115` at cbc49fc8), also in its all-zero parts.

This checks a full, all-zero 400 KiB buffer with one comparison and skips the per-block loop. At the first block of such a buffer the loop only ends an open data block, which the new branch does too; partial buffers still go through the loop, so the sparse map and the archive do not change.

- Unit tests: `test_022_zero_buffers_not_scanned_per_block` fails on main (3200 blocks checked, not 800) and passes with the change. `test_020`/`test_021` pin the sparse map around buffer boundaries and for odd sizes (they pass on both). Full `./run-tests`, black, pylint and mypy as in CI: nothing new.
- Same output: byte-identical archives for 335 sparse files and the fedora-44-xfce template root image (20 GiB, 5.0 GiB of data).
- Counts: the per-block loop runs for 11.8 M instead of 41.9 M blocks of that image, and for 640 of an empty 20 GiB volume.
- Scan CPU time on a cloud VM outside Qubes (Xeon 6975P-C, Python 3.12), median (min-max) of 7 interleaved runs at two host loads: image 10.9 s (10.2-11.6) -> 6.9 s (6.5-7.3) and 8.9 s (8.3-9.6) -> 5.4 s (5.2-5.9); empty volume 10.7 s (10.0-11.2) -> 4.8 s (4.5-4.9) and 8.5 s (8.1-8.9) -> 3.9 s (3.8-4.0). Random data: no change. Worst case, every buffer zero but its last block (1 GiB, 21 runs): 0.335 s (0.324-0.362) -> 0.347 s (0.321-0.471), one extra compare per buffer. Wall time depends on the disk.

Tested on Qubes OS 4.3.2 (nested test system, qubes-core-dom0 4.3.53, LVM thin pool) with this commit's `tarwriter.py` hunk applied to the installed module. The stock and the patched module wrote the same tar stream from a qube's private volume (2 GiB, 200 MiB of data): sha256 `613fcea0...` and 210125312 bytes both times. With the patched module installed, `qvm-backup` of that qube and `qvm-backup-restore --verify-only` of the result both returned 0. Commands and raw logs: https://github.com/faycalbaklouti/qubes-os-performance-review/blob/6b3d17ada400f3082ff1086589324228000488b3/impl/maintenance/evidence/live-lab-tarwriter/README.md

`test_022` counts the per-block loop by shadowing `range` in the module; I can drop it if you prefer only the map tests.

release4.3 has the same loop: the code hunk applies as is, the test hunk needs main's `test_013` as context; I can send a 4.3 version. #970 and #939 also touch `tarwriter.py`; `git merge-tree` is conflict-free; I can rebase if needed.

<details><summary>Same tar stream from a qube's private volume, stock and patched module</summary>

```text
+ sudo python3 -c 'import os, runpy, sys; os.getpid = lambda: 4242; f = sys.argv.pop(1); sys.argv[0] = f; runpy.run_path(f, run_name="__main__")' /home/user/tw-live/tarwriter.py.stock --override-name=private.img /dev/qubes_dom0/vm-perf2b2-tw-live-test-private
+ sha256sum
+ tee stock.sha
613fcea0d717b85a8cef298444d0246f528ec25b879ecd0c414e07a69fc5d0cb  -
+ echo 'pipestatus=0 0 0'
pipestatus=0 0 0
+ sudo python3 -c 'import os, runpy, sys; os.getpid = lambda: 4242; f = sys.argv.pop(1); sys.argv[0] = f; runpy.run_path(f, run_name="__main__")' /home/user/tw-live/tarwriter.py --override-name=private.img /dev/qubes_dom0/vm-perf2b2-tw-live-test-private
+ sha256sum
+ tee patched.sha
613fcea0d717b85a8cef298444d0246f528ec25b879ecd0c414e07a69fc5d0cb  -
+ echo 'pipestatus=0 0 0'
pipestatus=0 0 0
+ cmp -s stock.sha patched.sha
+ echo CHECK1_PASS
CHECK1_PASS
[... the same two commands piped to wc -c ...]
210125312
210125312
+ tar -tvvf -
-rw-r--r-- 0/0      2147483648 1970-01-01 00:00 private.img
```

`tarwriter.py.stock` is the installed file (sha256 `d47c52aa...`), `tarwriter.py` the same file with this commit's hunk (sha256 `158a1f9e...`).

</details>

<details><summary>qvm-backup and qvm-backup-restore --verify-only with the patched module installed</summary>

```text
+ sudo cp /home/user/tw-live/tarwriter.py /usr/lib/python3.13/site-packages/qubes/tarwriter.py
+ sha256sum /usr/lib/python3.13/site-packages/qubes/tarwriter.py /home/user/tw-live/tarwriter.py
158a1f9e32ef7081a2a194ed4d0b47f2358a03e5cb6b6d79d618dc8caa4d0f43  /usr/lib/python3.13/site-packages/qubes/tarwriter.py
158a1f9e32ef7081a2a194ed4d0b47f2358a03e5cb6b6d79d618dc8caa4d0f43  /home/user/tw-live/tarwriter.py
+ qvm-backup --yes -p /home/user/tw-live/pass /home/user/tw-live/backup perf2b2-tw-live-test
------------------+--------------+--------------+
               VM |         type |         size |
------------------+--------------+--------------+
perf2b2-tw-live-test |           VM |    298.4 MiB |
------------------+--------------+--------------+
      Total size: |                   298.4 MiB |
------------------+--------------+--------------+
[... progress lines and the list of VMs not selected ...]
+ echo 'backup rc=0'
backup rc=0
[... a first verify with a glob that matched no file name; see the full log ...]
+ qvm-backup-restore --verify-only -p /home/user/tw-live/pass /home/user/tw-live/backup/qubes-2026-12-09T134430
app: Checking backup content...
app: The above VM archive(s) will be verified.
app: Existing VMs will NOT be removed or altered.
qubesadmin.backup: -> Verifying perf2b2-tw-live-test...
qubesadmin.backup: Extracting data: 298.4 MiB to restore
The following VMs are included in the backup:
----------------------+-------+----------------+-----------+-------+
                 name |  type |       template |     netvm | label |
----------------------+-------+----------------+-----------+-------+
 perf2b2-tw-live-test | AppVM | fedora-44-xfce | (default) |   red |
qubesadmin.backup: -> Done.
+ echo 'verify rc=0'
verify rc=0
+ stat -c '%n size=%s mode=%a owner=%U:%G mtime=%Y inode=%i links=%h' [...]
/usr/lib/python3.13/site-packages/qubes/tarwriter.py size=7322 mode=644 owner=root:root mtime=1796823870 inode=972848 links=1
/usr/lib/python3.13/site-packages/qubes/__pycache__/tarwriter.cpython-313.pyc size=9178 mode=644 owner=root:root mtime=1796823876 inode=970244 links=1
```

The backup ran the patched module: its bytecode was rebuilt at 13:44:36 UTC, during the backup. The stock module was restored afterwards and `rpm -V qubes-core-dom0` shows no tarwriter line.

</details>

Written with AI assistance.
