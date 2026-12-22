# XL-045 lab results: X44-0249R-06

## X44-0249R-06 (`tools/xenstored/core.c:2427`)

LAB X44-0249R-06: reproduced

`clean_store_()` (`tools/xenstored/core.c:2409-2433` in `r44`, `:2381-2405` in `r43`) copies each key in `nodes` into `name` and, when `name[0] != '/'`, terminates `name` at the first `'/'`, turning a transaction key `<gen>//local/domain/...` into `<gen>`. Once the transaction has ended, `hashtable_search(reachable, name)` returns `NULL`, so `clean_store_()` logs `clean_store: '<gen>' is orphaned!` and calls `db_delete(NULL, name, NULL)` with `"<gen>"` instead of the full `key`. Because no entry `"<gen>"` exists in `nodes`, nothing is deleted.

The defect reproduced 3/3 independent boots on unmodified `xen44` (`r44`, Xen `4.22.0`) and 3/3 independent boots on unmodified `xen43` (`r43`, Xen `4.19.6`), plus three variations on `r44` (`XS_TRANSACTION_END "T"` returning `EAGAIN`, write-only permissions where refused `XS_READ` returning `EACCES` still creates the transaction copy, and HVM64 guests). In every bug run, two consecutive `xenstore-control check` calls after the transaction ended and after both test guests were destroyed logged the exact same count of `clean_store: '<gen>' is orphaned!` lines for the same generation, `xenstore-control memreport` showed all 500 leaked `<gen>//local/domain/<domA>/data/shared/...` entries still allocated inside `nodes` (~1.00 MB), and `xenstored`'s `VmRSS` and `RssAnon` stayed elevated by ~2.0-2.5 MiB. Enabling `+tdb` tracing on a third check in Run 3 on both trees captured `clean_store: '<gen>' is orphaned!` immediately followed by `tdb: delete <gen>` (the truncated generation string).

No fix was written. Both throwaway `xenlab` VMs were stopped and their overlays deleted.

### Where it ran

1. Nested KVM lab host (`hostname=xenlab`, `boot_id=843bd23c-1911-4b25-977e-80b053fa9928`, Linux `6.8.0-155-generic`) running throwaway `xenlab` VMs:
   - `XL-045-r44` (`xen44 release`, 4 independent boots: `64d3e95b-6d3c-43b9-bb58-8f6a1e060581`, `b0a3e738-2bad-43d5-9790-d03e5a0406c6`, `7adb3dd8-3d74-4341-b2ee-b867c6c3ba1d`, `f534840a-aaa6-4fc3-9ecc-89bbf7d23348`).
   - `XL-045-r43` (`xen43 release`, 3 independent boots: `1df84d10-2ec7-4813-a922-82f3ef54516b`, `97b2c69b-f67b-4026-8137-69ee85e214ac`, `f25b047c-2f69-4be1-8448-5be59f897285`).
2. Read-only package and daemon check on bare-metal Qubes OS 4.3.2 dom0 (`boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`, `logs/host/perf2bm_ref.log`). No active leak test ran on shared bare metal because leaked `xenstored` entries persist until `xenstored` restarts.
3. Hypervisor build and kit differences vs Qubes OS:
   - The defect is in dom0 userspace C `xenstored` (`tools/xenstored/core.c`). Both `release` and `debug` `xenlab` boot entries run the same unstripped `/usr/sbin/xenstored` binary built with `--with-xenstored=xenstored`, so `release` was used.
   - `xenlab` runs nested Xen with a Debian 13.8 PV dom0 (`gcc 14.2.0`) and `xenstored` installed via `make install-tools` instead of Fedora 41 RPMs, and the two unprivileged guest domains are XTF (`pv64` and `hvm64`) domains rather than full Qubes AppVMs. The xenbus ring protocol and C `xenstored` code paths in `core.c`, `transaction.c`, and `domain.c` are identical.

### Versions

- `XL-045-r44` (`logs/r44/boot1/versions.log`, `logs/r44/boot1/xenlab_dmesg.log`):
  - `xenlab` image `xen44.qcow2` SHA-512: `78fc8a0fd36dd1abaf5d5319fa665cb21c7ac60141dcaaa7d0ea496e3f26d6d667fa7968b35e0361836481f7e69e9388bdd389bd11ac7c4a7921d5bab0e159f3`
  - `xl info`: `xen_version : 4.22.0`, `xen_extra : .0`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd` (tree `r44`: `RELEASE-4.22.0` + `qubes-vmm-xen` `main` patches; no RPM on Debian 13.8)
  - Xen banner: `(XEN) [00000001e411314f] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:18:31 UTC 2026`
  - `/usr/sbin/xenstored`: ELF 64-bit PIE, unstripped, `BuildID[sha1]=22bb01b03e7207f2d239aae434d7d8eeb110c94b`, SHA-256 `56fa46efa64de4d75eeb4f5b64c865044c4d5bbe82fdbbf0ce9c35779a00872a`
  - dom0 kernel: `Linux xen44 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64`
- `XL-045-r43` (`logs/r43/boot1/versions.log`, `logs/r43/boot1/xenlab_dmesg.log`):
  - `xenlab` image `xen43.qcow2` SHA-512: `6cc2b0cfaabb7ea9cc74bddde5440e81f9f60d24d671984ce773722687f448a477429def91ddf524d2cd0f7807da4fc6f18e4d322248d2cd8e06e29305c907bd`
  - `xl info`: `xen_version : 4.19.6`, `xen_extra : .6`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2` (tree `r43`: `RELEASE-4.19.6` + `qubes-vmm-xen` `release4.3` rel 9 patches; no RPM on Debian 13.8)
  - Xen banner: `(XEN) [00000001caf59986] Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:17:30 UTC 2026`
  - `/usr/sbin/xenstored`: ELF 64-bit PIE, unstripped, `BuildID[sha1]=b88a934a3c69cc24b2d769da6d71117787ba8621`, SHA-256 `cbbdd86134c93d46674b364d571da35558690b24ba649a80dede560109c0c836`
  - dom0 kernel: `Linux xen43 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64`
- Bare-metal Qubes OS 4.3.2 read-only reference (`logs/host/perf2bm_ref.log`):
  - `Qubes release 4.3.2 (R4.3)`
  - `rpm -q`: `xen-hypervisor-4.19.6-9.fc41.x86_64`, `xen-runtime-4.19.6-9.fc41.x86_64`, `xen-libs-4.19.6-9.fc41.x86_64`
  - Running daemon: `/usr/sbin/xenstored --pid-file /var/run/xen/xenstored.pid` (C `xenstored`)

### KSM state

- Lab host (`xenlab`, `boot_id=843bd23c-1911-4b25-977e-80b053fa9928`): `/sys/kernel/mm/ksm/run = 0` (`xenlab` also launches QEMU with `mem_merge=off`).
- `XL-045-r44` dom0 (all 4 boots): `/sys/kernel/mm/ksm/run = 0`.
- `XL-045-r43` dom0 (all 3 boots): `/sys/kernel/mm/ksm/run = 0`.
- Bare-metal Qubes OS 4.3.2 reference dom0: `/sys/kernel/mm/ksm/run = 0`.

### Commands

Commands run on the lab host (`S=/srv/qubes-lab/runs/completion-20261212/XL-045/scripts`):

```sh
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
xenlab start XL-045-r44 xen44 release
xenlab copy XL-045-r44 "$S/xl045-clean-store" /opt/xtf/tests/
xenlab copy XL-045-r44 "$S/run_x44_0249r_06.py" /root/run_x44_0249r_06.py
xenlab ssh XL-045-r44 "make -C /opt/xtf -j4" < /dev/null

# Normal-use checks (stock XTF + two-guest transaction with Guest B alive)
xenlab xtf XL-045-r44 test-pv64-example
xenlab xtf XL-045-r44 test-hvm64-example
xenlab ssh XL-045-r44 "python3 -u /root/run_x44_0249r_06.py --mode normal --env pv64 --ndirs 4 --nperdir 25 --valsize 1850 --end-mode T --perm-mode rw --out-dir /tmp/xl045-out/r44-normal" < /dev/null

# Primary Run 1 (500 nodes x 1850 B), then reboot + Run 2, then reboot + Run 3 (+ --tdb-trace after check 1 & 2)
xenlab ssh XL-045-r44 "python3 -u /root/run_x44_0249r_06.py --mode bug --env pv64 --ndirs 10 --nperdir 50 --valsize 1850 --end-mode F --perm-mode rw --out-dir /tmp/xl045-out/r44-bug-run1" < /dev/null
xenlab reboot XL-045-r44
xenlab ssh XL-045-r44 "python3 -u /root/run_x44_0249r_06.py --mode bug --env pv64 --ndirs 10 --nperdir 50 --valsize 1850 --end-mode F --perm-mode rw --out-dir /tmp/xl045-out/r44-bug-run2" < /dev/null
xenlab reboot XL-045-r44
xenlab ssh XL-045-r44 "python3 -u /root/run_x44_0249r_06.py --mode bug --env pv64 --ndirs 10 --nperdir 50 --valsize 1850 --end-mode F --perm-mode rw --tdb-trace --out-dir /tmp/xl045-out/r44-bug-run3" < /dev/null

# Variations on a fresh boot (commit->EAGAIN, refused-read->EACCES, HVM64)
xenlab reboot XL-045-r44
xenlab ssh XL-045-r44 "python3 -u /root/run_x44_0249r_06.py --mode bug --env pv64 --ndirs 2 --nperdir 5 --valsize 1850 --end-mode T --perm-mode rw --out-dir /tmp/xl045-out/r44-var-commit-eagain" < /dev/null
xenlab ssh XL-045-r44 "python3 -u /root/run_x44_0249r_06.py --mode bug --env pv64 --ndirs 2 --nperdir 5 --valsize 1850 --end-mode F --perm-mode wo --out-dir /tmp/xl045-out/r44-var-refused-read" < /dev/null
xenlab ssh XL-045-r44 "python3 -u /root/run_x44_0249r_06.py --mode bug --env hvm64 --ndirs 2 --nperdir 5 --valsize 1850 --end-mode F --perm-mode rw --out-dir /tmp/xl045-out/r44-var-hvm64" < /dev/null

xenlab stop XL-045-r44
```

The identical normal-use checks and three independent primary runs (`r43-normal`, `r43-bug-run1`, `r43-bug-run2`, `r43-bug-run3` with `--tdb-trace`) ran on `XL-045-r43` (`xen43 release`), followed by `xenlab stop XL-045-r43`.

Commands for another lane to test a fix in `xenlab` (use `xen43` and `/usr/src/xen-4.19.6` for `r43`):

```sh
S=/srv/qubes-lab/runs/completion-20261212/XL-045/scripts
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
xenlab start XL-FIX-r44 xen44 release
xenlab copy XL-FIX-r44 fix.patch /root/fix.patch
xenlab ssh XL-FIX-r44 "cd /usr/src/xen-4.22.0 && patch -p1 < /root/fix.patch && make -C tools/xenstored -j4 install" < /dev/null
xenlab reboot XL-FIX-r44
xenlab copy XL-FIX-r44 "$S/xl045-clean-store" /opt/xtf/tests/
xenlab copy XL-FIX-r44 "$S/run_x44_0249r_06.py" /root/run_x44_0249r_06.py
xenlab ssh XL-FIX-r44 "make -C /opt/xtf -j4" < /dev/null

xenlab ssh XL-FIX-r44 "python3 -u /root/run_x44_0249r_06.py --mode normal --env pv64 --ndirs 4 --nperdir 25 --valsize 1850 --end-mode T --perm-mode rw --out-dir /tmp/xl045-out/fix-normal" < /dev/null
xenlab ssh XL-FIX-r44 "python3 -u /root/run_x44_0249r_06.py --mode bug --env pv64 --ndirs 10 --nperdir 50 --valsize 1850 --end-mode F --perm-mode rw --tdb-trace --out-dir /tmp/xl045-out/fix-bug" < /dev/null
xenlab stop XL-FIX-r44
```

Expected pass criteria after a fix for `X44-0249R-06` alone (without fixing `X44-0249R-05`):
- `check1` logs `clean_store: ... is orphaned!` once per leaked copy, deletes the full `<gen>//local/domain/...` key, and does NOT trigger nested `Missing domain` / `corrupt()` recursion (`V-R03-01` caution).
- `check2` logs zero `clean_store: ... is orphaned!` lines (`orphan_lines: 0`).
- `memreport_post` has `tx_key_count: 0` and `nodes_bytes` returns to baseline (~4-8 KiB).
- `fix-normal` continues to report `rm_ok=100, rm_eio=0, end=OK`, `orphan_lines: 0`, and `tx_key_count: 0`.
(If `X44-0249R-05` is also fixed, `check1` logs zero orphans too.)

### Decisive lines, verbatim

Guest console output from `r44` Run 1 (`logs/r44/boot1-out/r44-bug-run1/guest_a_console.log` and `guest_b_console.log`):

```text
[2026-12-21 18:50:44] --- Xen Test Framework ---
[2026-12-21 18:50:44] Environment: PV 64bit (Long mode 4 levels)
[2026-12-21 18:50:44] XL-045 xenstored clean_store_ orphan verification
[2026-12-21 18:50:44] XL045_A domid=5 peer=6 shared=/local/domain/5/data/shared perms=n5,b5,b6 ndirs=10 nperdir=50
[2026-12-21 18:50:44] XL045_A TX_OPEN:tx=1:ok=500:eacces=0:other=0
[2026-12-21 18:50:44] XL045_A DONE:tx=1:rm_ok=0:rm_eio=500:rm_other=0:end=OK
[2026-12-21 18:50:44] Test result: SUCCESS
```

```text
[2026-12-21 18:50:44] XL045_B domid=6 WRITTEN:ok=500:err=0
[2026-12-21 18:50:44] XL045_B domid=6 exiting
[2026-12-21 18:50:44] Test result: SUCCESS
```

Dom0 `journalctl -t xenstored` during Guest A's `XS_RM` calls while Guest B (`domid=6`) is already released (`logs/r44/boot1-out/r44-bug-run1/dorm_journal.log`, first 6 lines):

```text
Dec 21 18:50:44 xen44 xenstored[670]: corruption detected by connection 5: err No such file or directory: Missing domain 6
Dec 21 18:50:44 xen44 xenstored[670]: Checking store ...
Dec 21 18:50:44 xen44 xenstored[670]: Checking store complete.
Dec 21 18:50:44 xen44 xenstored[670]: corruption detected by connection 5: err No such file or directory: error when deleting sub-nodes of /local/domain/5/data/shared/d00/n00
Dec 21 18:50:44 xen44 xenstored[670]: Checking store ...
Dec 21 18:50:44 xen44 xenstored[670]: Checking store complete.
```

Dom0 `journalctl -t xenstored` on Check 1 and Check 2 (`xenstore-control check` run twice after transaction end and after both guests exited, `xl list` showing only `Domain-0`; `logs/r44/boot1-out/r44-bug-run1/check1.log` and `check2.log`):

```text
# Check 1 (500 identical orphan lines for generation 3666):
Dec 21 18:50:45 xen44 xenstored[670]: Checking store ...
Dec 21 18:50:45 xen44 xenstored[670]: clean_store: '3666' is orphaned!
Dec 21 18:50:45 xen44 xenstored[670]: clean_store: '3666' is orphaned!
... (500 lines total) ...
Dec 21 18:50:45 xen44 xenstored[670]: clean_store: '3666' is orphaned!
Dec 21 18:50:45 xen44 xenstored[670]: Checking store complete.

# Check 2 (all 500 lines repeat for the same generation 3666):
Dec 21 18:50:45 xen44 xenstored[670]: Checking store ...
Dec 21 18:50:45 xen44 xenstored[670]: clean_store: '3666' is orphaned!
Dec 21 18:50:45 xen44 xenstored[670]: clean_store: '3666' is orphaned!
... (500 lines total) ...
Dec 21 18:50:45 xen44 xenstored[670]: clean_store: '3666' is orphaned!
Dec 21 18:50:45 xen44 xenstored[670]: Checking store complete.
```

Dom0 `xenstore-control memreport` after Check 2 and after both test guests were destroyed (`logs/r44/boot1-out/r44-bug-run1/memreport_post.txt`, head):

```text
full talloc report on 'null_context' (total 1011156 bytes in 1634 blocks)
    talloc_new: core.c:2093        contains     63 bytes in   3 blocks (ref 0)
        /tmp/xl045-out/r44-bug-run1/memreport_post.txt contains     47 bytes in   1 blocks (ref 0)
        char *                         contains     16 bytes in   1 blocks (ref 0)
    nodes                          contains 1008350 bytes in 1577 blocks (ref 0)
        struct entry                   contains   1963 bytes in   3 blocks (ref 0)
            core.c:835                     contains   1890 bytes in   1 blocks (ref 0)
            3666//local/domain/5/data/shared/d09/n49 contains     41 bytes in   1 blocks (ref 0)
        struct entry                   contains   1963 bytes in   3 blocks (ref 0)
            core.c:835                     contains   1890 bytes in   1 blocks (ref 0)
            3666//local/domain/5/data/shared/d09/n48 contains     41 bytes in   1 blocks (ref 0)
```

Direct `+tdb` trace on `r44` Run 3 (`logs/r44/boot3-out/r44-bug-run3/xenstored_tdb.log`) and `r43` Run 3 (`logs/r43/boot3-out/r43-bug-run3/xenstored_tdb.log`), proving `clean_store_()` calls `db_delete()` with the truncated generation string instead of `<gen>//local/domain/...`:

```text
# r44 Run 3:
Checking store ...
clean_store: '1944' is orphaned!
tdb: delete 1944
clean_store: '1944' is orphaned!
tdb: delete 1944

# r43 Run 3:
Checking store ...
clean_store: '1578' is orphaned!
tdb: delete 1578
clean_store: '1578' is orphaned!
tdb: delete 1578
```

Variations on `r44` boot 4 (`logs/r44/boot4-vars-out/`):

```text
# Commit mode ("T") returns EAGAIN and still leaks all 10 entries (gen 573):
[2026-12-21 18:53:04] XL045_A DONE:tx=1:rm_ok=0:rm_eio=10:rm_other=0:end=EAGAIN
Dec 21 18:53:04 xen44 xenstored[676]: clean_store: '573' is orphaned!  (10x on Check 1, 10x on Check 2)

# Refused-read variation (perms n3,w3,b4: every XS_READ fails with EACCES, yet still creates copies; gen 1454):
[2026-12-21 18:53:05] XL045_A domid=3 peer=4 shared=/local/domain/3/data/shared perms=n3,w3,b4 ndirs=2 nperdir=5
[2026-12-21 18:53:05] XL045_A TX_OPEN:tx=1:ok=0:eacces=10:other=0
[2026-12-21 18:53:06] XL045_A DONE:tx=1:rm_ok=0:rm_eio=10:rm_other=0:end=OK
# Check 1 & Check 2 both log 10x '1454' plus the 10x '573' retained from the previous pair (20 total)

# HVM64 guests (gen 2451):
[2026-12-21 18:53:07] Environment: HVM 64bit (Long mode 4 levels)
[2026-12-21 18:53:08] XL045_A TX_OPEN:tx=1:ok=10:eacces=0:other=0
[2026-12-21 18:53:08] XL045_A DONE:tx=1:rm_ok=0:rm_eio=10:rm_other=0:end=OK
# Check 1 & Check 2 both log 10x '2451' plus 10x '1454' and 10x '573' (30 total)
```

### Summary of all runs

| Run | Tree / Env | Boot ID (short) | Mode / Perms / End | `XS_RM` (`ok`/`EIO`) / `tx_end` | Check 1 orphans | Check 2 orphans | `xenstored` `VmRSS` pre -> post | `xenstored` `RssAnon` pre -> post | `memreport` `nodes` bytes (`tx_keys`) pre -> post |
|---|---|---|---|---|---|---|---|---|---|
| `r44-normal` | `r44` / PV64 | `64d3e95b` | normal / `rw` / `T` | `100` / `0` / `OK` | `0` | `0` | `1896 -> 2372 kB` | `276 -> 752 kB` | `3,762 (0) -> 8,370 (0)` |
| `r44-bug-run1` | `r44` / PV64 | `64d3e95b` | bug / `rw` / `F` | `0` / `500` / `OK` | `500` (`'3666'`) | `500` (`'3666'`) | `2372 -> 4476 kB` | `752 -> 2708 kB` | `8,370 (0) -> 1,008,350 (500)` |
| `r44-bug-run2` | `r44` / PV64 | `b0a3e738` | bug / `rw` / `F` | `0` / `500` / `OK` | `500` (`'1944'`) | `500` (`'1944'`) | `1932 -> 4464 kB` | `260 -> 2704 kB` | `3,762 (0) -> 1,008,350 (500)` |
| `r44-bug-run3` | `r44` / PV64 | `7adb3dd8` | bug / `rw` / `F` (+tdb) | `0` / `500` / `OK` | `500` (`'1944'`) | `500` (`'1944'`) | `1908 -> 4432 kB` | `260 -> 2708 kB` | `3,762 (0) -> 1,008,350 (500)` |
| `r44-var-commit-eagain` | `r44` / PV64 | `f534840a` | bug / `rw` / `T` | `0` / `10` / `EAGAIN` | `10` (`'573'`) | `10` (`'573'`) | `1948 -> 2100 kB` | `184 -> 332 kB` | `2,510 (0) -> 24,950 (10)` |
| `r44-var-refused-read` | `r44` / PV64 | `f534840a` | bug / `wo` (`EACCES`) / `F` | `0` / `10` / `OK` | `20` (`'573'`, `'1454'`) | `20` (`'573'`, `'1454'`) | `2100 -> 2152 kB` | `332 -> 384 kB` | `24,950 (10) -> 44,580 (20)` |
| `r44-var-hvm64` | `r44` / HVM64 | `f534840a` | bug / `rw` / `F` | `0` / `10` / `OK` | `30` (`'573'`, `'1454'`, `'2451'`) | `30` (`'573'`, `'1454'`, `'2451'`) | `2152 -> 2208 kB` | `384 -> 440 kB` | `44,580 (20) -> 67,250 (30)` |
| `r43-normal` | `r43` / PV64 | `1df84d10` | normal / `rw` / `T` | `100` / `0` / `OK` | `0` | `0` | `2172 -> 2648 kB` | `292 -> 768 kB` | `4,100 (0) -> 8,708 (0)` |
| `r43-bug-run1` | `r43` / PV64 | `1df84d10` | bug / `rw` / `F` | `0` / `500` / `OK` | `500` (`'3673'`) | `500` (`'3673'`) | `2648 -> 4608 kB` | `768 -> 2728 kB` | `8,708 (0) -> 1,008,688 (500)` |
| `r43-bug-run2` | `r43` / PV64 | `97b2c69b` | bug / `rw` / `F` | `0` / `500` / `OK` | `500` (`'1578'`) | `500` (`'1578'`) | `2052 -> 4608 kB` | `208 -> 2728 kB` | `2,848 (0) -> 1,008,688 (500)` |
| `r43-bug-run3` | `r43` / PV64 | `f25b047c` | bug / `rw` / `F` (+tdb) | `0` / `500` / `OK` | `500` (`'1578'`) | `500` (`'1578'`) | `1900 -> 4632 kB` | `204 -> 2724 kB` | `2,848 (0) -> 1,008,688 (500)` |

### Normal-use check

On both `XL-045-r44` and `XL-045-r43`, stock XTF `test-pv64-example` and `test-hvm64-example` booted and returned `Test result: SUCCESS`. In the two-guest normal-use control (`r44-normal` and `r43-normal`), Guest A and Guest B ran the exact same shared directory setup, permissions (`n<A>,b<A>,b<B>`), 100-node write, transaction read, `XS_RM`, and commit while Guest B stayed alive. All 100 `XS_RM` calls and `XS_TRANSACTION_END "T"` returned `OK` (`rm_ok=100, rm_eio=0, end=OK`). After both guests exited, both consecutive `xenstore-control check` runs logged only `Checking store ...` / `Checking store complete.` with zero `clean_store: ... is orphaned!` lines, and `xenstore-control memreport` showed `tx_key_count = 0` and identical `nodes_blocks` (`77` on `r44`, `86` on `r43`) before and after the run. (The small `+476 kB` one-time RSS delta in `normal` reflects glibc heap high-water allocation from the first guest creations, with zero retained transaction blocks in `nodes`.)

### Evidence tier and limits

- Tier: Live execution of unmodified Qubes-patched `xenstored` built from `r44` (`Xen 4.22.0`, 3/3 independent boots + 3 variations) and `r43` (`Xen 4.19.6`, 3/3 independent boots) inside throwaway nested `xenlab` VMs (KSM off on both host and dom0), driven entirely through unprivileged PV64 and HVM64 guest xenbus rings, with verbatim `journalctl`, `xenstore-control memreport`, `/proc/<pid>/status`, and `+tdb` trace logs.
- Limits: Tested in `xenlab` (Debian 13.8 PV dom0 with `xl` and XTF guests) rather than on a bare-metal Qubes OS 4.3.2 dom0 (`perf2bm` was queried read-only to confirm `xen-hypervisor-4.19.6-9.fc41.x86_64`, `xen-runtime-4.19.6-9.fc41.x86_64`, and C `/usr/sbin/xenstored`). No fix was applied or tested.
