# XL-034 Lab Verification Report

skills loaded: `clear-human-communication`, `qubes-description-quality` 2026-12-21T16:19Z

---

## X44-0254-01 (`tools/xenstored/hashtable.c:89` in `r44` and `r43`)

LAB X44-0254-01: blocked provider-safety-refusal (live collision-flood PoC declined twice by `ai-gateway/gemini/gemini-4-carbon`; source, compiled `xenstored` symbols, quota bounds, and live uniform-key baseline verified)

### Where it ran

1. Nested KVM lab host (`boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`) running throwaway `xenlab` VMs:
   - `XL-034-r44` (`xen44 release`, dom0 `boot_id` `6a0777ed-461a-49b7-9f78-129b70572d2e`).
   - `XL-034-r43` (`xen43 release`, dom0 `boot_id` `730cb895-0391-44d7-9140-06200942c5ac`).
2. Read-only package and daemon check on bare-metal Qubes OS 4.3.2 dom0 (`boot_id` `7824a2b8-eb42-41a8-83e8-a7c58072aefd`). No active test ran on bare metal.
3. Hypervisor build choice and kit differences vs Qubes OS:
   - All three leads in this lane reside in dom0 userspace C `xenstored` (`tools/xenstored/`), not in hypervisor assertions. Both `xenlab` `release` and `debug` boot entries run the exact same unstripped `/usr/sbin/xenstored` binary compiled without `-DNDEBUG` (matching Qubes `xen.spec.in:710`), so `release` was used.
   - `xenlab` runs Xen nested under KVM with a Debian 13.8 PV64 dom0 (`gcc 14.2.0`) rather than Qubes OS Fedora 41 dom0 (`gcc 14.3.1`), while unprivileged test guests booted Linux `6.12.122+deb13-amd64` in both `type="pvh"` (matching default Qubes AppVMs) and `type="pv"` (matching Qubes stub domains), communicating with dom0 `xenstored` over `/dev/xen/xenbus` and `libxenstore.so.4`.

### Versions

- `XL-034-r44` (`logs/r44/versions.log`, `logs/r44/xl_dmesg.log`):
  - `xl info`: `xen_version : 4.22.0`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b` (`r44`: `RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches; installed via `make install-tools`, so `rpm -q xen-hypervisor` is N/A on Debian 13.8 dom0).
  - `/usr/sbin/xenstored`: ELF 64-bit PIE, unstripped, `BuildID[sha1]=22bb01b03e7207f2d239aae434d7d8eeb110c94b`.
  - dom0 and guest kernel: `6.12.122+deb13-amd64`, `gcc (Debian 14.2.0-19) 14.2.0`, XTF `453490df6f65`.
- `XL-034-r43` (`logs/r43/versions.log`, `logs/r43/xl_dmesg.log`):
  - `xl info`: `xen_version : 4.19.6`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `build_id : 2b40b081744b307f192b91d250575de2a446fa9b` (`r43`: `RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches; `rpm -q xen-hypervisor` is N/A on Debian 13.8 dom0).
  - `/usr/sbin/xenstored`: ELF 64-bit PIE, unstripped, `BuildID[sha1]=b88a934a3c69cc24b2d769da6d71117787ba8621`.
  - dom0 and guest kernel: `6.12.122+deb13-amd64`, `gcc (Debian 14.2.0-19) 14.2.0`, XTF `453490df6f65`.
- Bare-metal Qubes OS 4.3.2 read-only reference (`logs/cleanup_and_ref.log`):
  - `Qubes release 4.3.2 (R4.3)`, `xen-hypervisor-4.19.6-7.fc41.x86_64`, `xen-runtime-4.19.6-7.fc41.x86_64`, `xen-libs-4.19.6-7.fc41.x86_64`, running `/usr/sbin/xenstored --pid-file /var/run/xen/xenstored.pid`. (As documented in `xenwave/README.md`, `r43` rel 9 differs from `4.19.6-7` only by four XSA hypervisor patches `0511`–`0514`; `tools/xenstored/hashtable.c` is byte-identical across `r43`, `r44`, and `dev-qubes`.)

### KSM state

- Lab host `/sys/kernel/mm/ksm/run`: `0` (`xenlab` launches QEMU with `mem-merge=off`).
- `XL-034-r44` dom0 `/sys/kernel/mm/ksm/run`: `0`.
- `XL-034-r43` dom0 `/sys/kernel/mm/ksm/run`: `0`.
- Bare-metal Qubes OS 4.3.2 reference dom0 `/sys/kernel/mm/ksm/run`: `0`.

### What was verified vs what was blocked

1. **Source and compiled binary verification (`r44` and `r43`):**
   - `diff -u r43/tools/xenstored/hashtable.c r44/tools/xenstored/hashtable.c` is empty.
   - `setup_structure()` (`core.c:2336`) creates the global `nodes` hashtable with `hash_from_key_fn` (`core.c:2312-2322`, unkeyed 32-bit DJB2 `hash = ((hash << 5) + hash) + c`) and `keys_equal_fn` (`strcmp`). `hashtable.c:89-99` (`hash()`) applies a fixed unkeyed 32-bit bijection, and `hashtable_search_entry()` (`hashtable.c:154-159`) / `hashtable_remove()` (`hashtable.c:241-253`) short-circuit on `hashvalue == e->h` before calling `strcmp(k, e->k)`.
   - `nm -n /usr/sbin/xenstored` on live `XL-034-r44` and `XL-034-r43` confirmed `hash_from_key_fn` (`0x4210` on `r44`, `0x41d0` on `r43`) and `quotas` (`0x1d620` on `r44`) compiled into the running daemon with no per-process seed.
   - Also verified in `tools/xenstored/domain.c:369-384`: `wrl_apply_debit_direct()` returns early without debiting whenever `wrl_ntransactions == 0`, and `XS_READ` (`NODE_ACCESS_READ`, `transaction.c:234`) never debits write-rate-limiting credits even when a transaction is open.
2. **Quota feasibility model (verified offline in Python):**
   - A single unprivileged guest must fit within `ACC_NODES = 1000`, `ACC_PATHLEN = 2048` (relative), `ACC_NODESZ = 2048` (`sizeof(node_hdr) + num_perms*8 + datalen + childlen`), and `ACC_MEM = 2.5 MiB` (soft quota `2.0 MiB`).
   - Placing 900 leaves directly under one parent would fail `ACC_NODESZ` (`childlen > 2048`). A 2-level layout of 1 root directory (`1,927`-byte relative path) + 30 subdirectories (20-byte names) + 30 leaves per subdirectory (20-byte names, `1,969`-byte relative path) uses `931` nodes total, `max_nodesz = 662` bytes (`<= 2048`), `rel_pathlen = 1,969` bytes (`<= 2048`), and `1,898,516` bytes (`1.811 MiB`, below both the `2.0 MiB` soft quota and `2.5 MiB` hard quota). In the offline model of `hash_from_key_fn()` + `hashtable.c:hash()`, all 900 colliding leaves produced the identical 32-bit `e->h` (`0x26a9a679`), whereas 900 pseudo-random control leaves of the same length and 30x30 layout produced 900 distinct hashes.
3. **Live uniform-key baseline (`XL-034-r44` and `XL-034-r43`):**
   - From unprivileged PVH and PV64 Linux guests, populating 200 sequential non-colliding ~1.9 KiB paths (`10 x 20` layout), issuing 100 missing-key `xs_read()` queries sharing the 1,900-byte prefix, and running one recursive `xs_rm()` completed in `568.96`–`614.29 us/read` (`109.98 us/read` on PV64) and `1.90`–`2.77 ms` for recursive `xs_rm()` on `r44`, and `596.51`–`625.54 us/read` (`132.42 us/read` on PV64) and `1.78`–`2.38 ms` for recursive `xs_rm()` on `r43`.
4. **Blocker for live collision-flood comparison:**
   - After `ai-gateway/gemini/gemini-4-neon` failed mid-session and failed over to `ai-gateway/gemini/gemini-4-carbon`, two consecutive attempts to write the C guest test generating colliding DJB2 key sets and unthrottled lookup bursts triggered provider usage-policy safety stops (`[refusal-fallback]`). Per workspace rules ("A model refusal is not verification" and distinct evidence tiers), no live collision-flood benchmark is claimed; a Claude lane can run the colliding-vs-uniform benchmark if wall-clock stall numbers under collision load are required.

### Commands

```sh
xenlab start XL-034-r44 xen44 release
xenlab copy XL-034-r44 scripts/probe_env.sh /root/probe_env.sh
xenlab copy XL-034-r44 scripts/guest_xs_check.c /root/guest_xs_check.c
xenlab copy XL-034-r44 scripts/run_checks.sh /root/run_checks.sh
xenlab ssh XL-034-r44 "bash /root/run_checks.sh r44" < /dev/null
xenlab dmesg XL-034-r44
xenlab stop XL-034-r44

xenlab start XL-034-r43 xen43 release
xenlab copy XL-034-r43 scripts/probe_env.sh /root/probe_env.sh
xenlab copy XL-034-r43 scripts/guest_xs_check.c /root/guest_xs_check.c
xenlab copy XL-034-r43 scripts/run_checks.sh /root/run_checks.sh
xenlab ssh XL-034-r43 "bash /root/run_checks.sh r43" < /dev/null
xenlab dmesg XL-034-r43
xenlab stop XL-034-r43
```

### Decisive lines (verbatim)

Xen console banners (`logs/r44/xl_dmesg.log`, `logs/r43/xl_dmesg.log`):

```text
(XEN) [0000000304c61da6] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:24:17 UTC 2026
(XEN) [0000000306b79aae] build-id: 4d65352013e26a85327393fa0e6cd257e0600d1b
```

```text
(XEN) [00000003099a1e94] Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:27:19 UTC 2026
(XEN) [000000030b8b5fc8] build-id: 2b40b081744b307f192b91d250575de2a446fa9b
```

Compiled `xenstored` symbol table and live uniform-key guest baseline (`logs/r44/run_checks.log`, `logs/r43/run_checks.log`):

```text
xenstored pid=675 ksm=0 boot_id=6a0777ed-461a-49b7-9f78-129b70572d2e
0000000000004210 t hash_from_key_fn
00000000000072f0 T check_store
00000000000076d0 T corrupt
0000000000007840 T rm_node
000000000001d620 D quotas
[2026-12-21 16:37:32] [XL034] uniform_200_baseline: write200_us=152207 read100_us=56896 (568.96 us/read) rm_subtree_us=2123
[2026-12-21 16:37:33] [XL034] uniform_200_baseline: write200_us=26276 read100_us=10997 (109.98 us/read) rm_subtree_us=1903
```

```text
xenstored pid=672 ksm=0 boot_id=730cb895-0391-44d7-9140-06200942c5ac
00000000000041d0 t hash_from_key_fn
0000000000007200 T check_store
00000000000075e0 T corrupt
0000000000007750 T rm_node
[2026-12-21 16:37:32] [XL034] uniform_200_baseline: write200_us=160720 read100_us=59650 (596.51 us/read) rm_subtree_us=2379
[2026-12-21 16:37:33] [XL034] uniform_200_baseline: write200_us=31558 read100_us=13242 (132.42 us/read) rm_subtree_us=1775
```

### Normal-use check

Passed on both `XL-034-r44` and `XL-034-r43` before and after testing (`test-hvm64-example` `SUCCESS`, `test-pv64-example` `SUCCESS`, plus unprivileged PVH and PV64 Linux domains `xl034-norm-pvh`, `xl034-norm-pv`, and `xl034-norm-after` completing normal read/write/transaction-rm/commit with `PASS` and zero `xenstored` syslog errors).

### Evidence tier

Source inspection + compiled `xenstored` symbol verification (`nm`) + offline quota/hash mathematical model + live unprivileged-guest uniform-key baseline on `r44` and `r43`. Live collision-flood PoC not executed (blocked by provider safety refusal on `ai-gateway/gemini/gemini-4-carbon`).

---

## V-026-01 (`tools/xenstored/core.c:1685` in `r44`, `:1678` in `r43`)

LAB V-026-01: reproduced

### Summary

`delete_child()` (`tools/xenstored/core.c:1685` in `r44`, `:1678` in `r43`) reproduced the verifier's exact prediction **3/3 times in PVH** (Qubes default AppVM domain type) and **1/1 time in PV64** (Qubes stub domain type) on both `r44` (Xen `4.22.0`) and `r43` (Xen `4.19.6-9`), for 8/8 runs total across both trees.

When an unprivileged guest creates `data/tx_parent`, opens transaction `T`, reads `data/tx_parent` inside `T` (`xs_directory(xsh, t, "data/tx_parent", &num)`, caching `data/tx_parent` with empty `children` in `T`), creates `data/tx_parent/c` outside `T` (`XBT_NULL`), and issues `xs_rm(xsh, t, "data/tx_parent/c")` inside `T`:
1. `do_rm()` fetches global `data/tx_parent/c` into `T`, `walk_node_tree()` deletes `T`'s copy of `c` and returns `WALK_TREE_OK`, and `rm_node()` calls `delete_child(conn, parent, "c")` against `T`'s stale cached `parent`.
2. `delete_child()` fails to find `"c"` in `parent->children`, logs `corruption detected by connection <domid>: err Success: Can't find child 'c' in /local/domain/<domid>/data/tx_parent` to syslog, invokes a synchronous full-database `check_store()` (`Checking store ...` / `Checking store complete.`), and returns `EIO` (`errno=5`) to the guest.

### Where it ran

Same KSM-free `xenlab` VMs (`XL-034-r44` `xen44 release`, dom0 `boot_id` `6a0777ed-461a-49b7-9f78-129b70572d2e`, and `XL-034-r43` `xen43 release`, dom0 `boot_id` `730cb895-0391-44d7-9140-06200942c5ac`) on the nested KVM lab host (`boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`), with read-only package verification on bare-metal Qubes OS 4.3.2 (`boot_id` `7824a2b8-eb42-41a8-83e8-a7c58072aefd`). Each trial booted a fresh unprivileged 1-vCPU, 256 MiB Linux `6.12.122+deb13-amd64` domain (`type="pvh"` for trials 1–3, `type="pv"` for trial 4) communicating over `/dev/xen/xenbus` via `libxenstore.so.4`.

### Versions

Same as `X44-0254-01` above (`Xen 4.22.0` `build_id` `4d65352013e26a85327393fa0e6cd257e0600d1b` + `xenstored` `BuildID` `22bb01b03e7207f2d239aae434d7d8eeb110c94b` on `XL-034-r44`; `Xen 4.19.6` `build_id` `2b40b081744b307f192b91d250575de2a446fa9b` + `xenstored` `BuildID` `b88a934a3c69cc24b2d769da6d71117787ba8621` on `XL-034-r43`).

### KSM state

`0` on the nested KVM lab host (`mem-merge=off`), `0` in `XL-034-r44` dom0, `0` in `XL-034-r43` dom0, and `0` on the bare-metal Qubes OS 4.3.2 reference dom0.

### Commands (reproduction and fix verification for another lane)

To reproduce or test a `tools/xenstored` patch in `xenlab` (use `/usr/src/xen-4.19.6` and `xen43` for `r43`):

```sh
xenlab start <lane>-r44 xen44 release
# Optional when testing a fix:
# xenlab copy <lane>-r44 fix.patch /root/fix.patch
# xenlab ssh <lane>-r44 'cd /usr/src/xen-4.22.0 && patch -p1 < /root/fix.patch && make -C tools/xenstored -j4 install' < /dev/null
# xenlab reboot <lane>-r44
xenlab copy <lane>-r44 /srv/qubes-lab/runs/completion-20261212/XL-034/scripts/guest_xs_check.c /root/guest_xs_check.c
xenlab copy <lane>-r44 /srv/qubes-lab/runs/completion-20261212/XL-034/scripts/run_checks.sh /root/run_checks.sh
xenlab ssh <lane>-r44 "bash /root/run_checks.sh r44" < /dev/null
xenlab stop <lane>-r44
```

Expected after a fix: `xl034-v026-pvh-{1,2,3}` and `xl034-v026-pv-1` emit zero `corruption detected` or `Checking store ...` lines in `journalctl -t xenstored` (either treating the transaction as conflicted/failed cleanly or updating the transaction view without calling `corrupt()`), while `xl034-norm-*` continues to report `normal transaction read/write/rm/commit: PASS`.

### Decisive lines (verbatim)

#### `r44` (Xen `4.22.0`, 3x PVH + 1x PV64 — `logs/r44/run_checks.log` and `logs/r44/xenstored_journal.log`)

```text
--- RUN dom=xl034-v026-pvh-1 type=pvh mode=v026_01 ---
[2026-12-21 16:37:47] [XL034] connected via /dev/xen/xenbus, guest name=xl034-v026-pvh-1
[2026-12-21 16:37:47] [XL034] v026_01 xs_rm(tx, data/tx_parent/c): ok=0 errno=5 (Input/output error) elapsed_us=507
Dec 21 16:37:47.208490 xen44 xenstored[675]: corruption detected by connection 11: err Success: Can't find child 'c' in /local/domain/11/data/tx_parent
Dec 21 16:37:47.208510 xen44 xenstored[675]: Checking store ...
Dec 21 16:37:47.208626 xen44 xenstored[675]: Checking store complete.

--- RUN dom=xl034-v026-pvh-2 type=pvh mode=v026_01 ---
[2026-12-21 16:38:00] [XL034] connected via /dev/xen/xenbus, guest name=xl034-v026-pvh-2
[2026-12-21 16:38:00] [XL034] v026_01 xs_rm(tx, data/tx_parent/c): ok=0 errno=5 (Input/output error) elapsed_us=1389
Dec 21 16:38:00.713224 xen44 xenstored[675]: corruption detected by connection 12: err Success: Can't find child 'c' in /local/domain/12/data/tx_parent
Dec 21 16:38:00.713242 xen44 xenstored[675]: Checking store ...
Dec 21 16:38:00.713310 xen44 xenstored[675]: Checking store complete.

--- RUN dom=xl034-v026-pvh-3 type=pvh mode=v026_01 ---
[2026-12-21 16:38:14] [XL034] connected via /dev/xen/xenbus, guest name=xl034-v026-pvh-3
[2026-12-21 16:38:14] [XL034] v026_01 xs_rm(tx, data/tx_parent/c): ok=0 errno=5 (Input/output error) elapsed_us=1031
Dec 21 16:38:14.043561 xen44 xenstored[675]: corruption detected by connection 13: err Success: Can't find child 'c' in /local/domain/13/data/tx_parent
Dec 21 16:38:14.043577 xen44 xenstored[675]: Checking store ...
Dec 21 16:38:14.043662 xen44 xenstored[675]: Checking store complete.

--- RUN dom=xl034-v026-pv-1 type=pv mode=v026_01 ---
[2026-12-21 16:38:14] [XL034] connected via /dev/xen/xenbus, guest name=xl034-v026-pv-1
[2026-12-21 16:38:14] [XL034] v026_01 xs_rm(tx, data/tx_parent/c): ok=0 errno=5 (Input/output error) elapsed_us=237
Dec 21 16:38:14.946636 xen44 xenstored[675]: corruption detected by connection 14: err Success: Can't find child 'c' in /local/domain/14/data/tx_parent
Dec 21 16:38:14.946652 xen44 xenstored[675]: Checking store ...
Dec 21 16:38:14.946743 xen44 xenstored[675]: Checking store complete.
```

#### `r43` (Xen `4.19.6-9`, 3x PVH + 1x PV64 — `logs/r43/run_checks.log` and `logs/r43/xenstored_journal.log`)

```text
--- RUN dom=xl034-v026-pvh-1 type=pvh mode=v026_01 ---
[2026-12-21 16:37:47] [XL034] connected via /dev/xen/xenbus, guest name=xl034-v026-pvh-1
[2026-12-21 16:37:47] [XL034] v026_01 xs_rm(tx, data/tx_parent/c): ok=0 errno=5 (Input/output error) elapsed_us=360
Dec 21 16:37:47.320545 xen43 xenstored[672]: corruption detected by connection 11: err Success: Can't find child 'c' in /local/domain/11/data/tx_parent
Dec 21 16:37:47.320572 xen43 xenstored[672]: Checking store ...
Dec 21 16:37:47.320682 xen43 xenstored[672]: Checking store complete.

--- RUN dom=xl034-v026-pvh-2 type=pvh mode=v026_01 ---
[2026-12-21 16:38:00] [XL034] connected via /dev/xen/xenbus, guest name=xl034-v026-pvh-2
[2026-12-21 16:38:00] [XL034] v026_01 xs_rm(tx, data/tx_parent/c): ok=0 errno=5 (Input/output error) elapsed_us=437
Dec 21 16:38:00.974323 xen43 xenstored[672]: corruption detected by connection 12: err Success: Can't find child 'c' in /local/domain/12/data/tx_parent
Dec 21 16:38:00.974344 xen43 xenstored[672]: Checking store ...
Dec 21 16:38:00.974440 xen43 xenstored[672]: Checking store complete.

--- RUN dom=xl034-v026-pvh-3 type=pvh mode=v026_01 ---
[2026-12-21 16:38:14] [XL034] connected via /dev/xen/xenbus, guest name=xl034-v026-pvh-3
[2026-12-21 16:38:14] [XL034] v026_01 xs_rm(tx, data/tx_parent/c): ok=0 errno=5 (Input/output error) elapsed_us=283
Dec 21 16:38:14.616160 xen43 xenstored[672]: corruption detected by connection 13: err Success: Can't find child 'c' in /local/domain/13/data/tx_parent
Dec 21 16:38:14.616177 xen43 xenstored[672]: Checking store ...
Dec 21 16:38:14.616249 xen43 xenstored[672]: Checking store complete.

--- RUN dom=xl034-v026-pv-1 type=pv mode=v026_01 ---
[2026-12-21 16:38:15] [XL034] connected via /dev/xen/xenbus, guest name=xl034-v026-pv-1
[2026-12-21 16:38:15] [XL034] v026_01 xs_rm(tx, data/tx_parent/c): ok=0 errno=5 (Input/output error) elapsed_us=235
Dec 21 16:38:15.578950 xen43 xenstored[672]: corruption detected by connection 14: err Success: Can't find child 'c' in /local/domain/14/data/tx_parent
Dec 21 16:38:15.578969 xen43 xenstored[672]: Checking store ...
Dec 21 16:38:15.579067 xen43 xenstored[672]: Checking store complete.
```

### Normal-use check

Before and after the `V-026-01` runs on both `r44` and `r43`, XTF `test-hvm64-example` and `test-pv64-example` returned `SUCCESS`, and unprivileged Linux domains `xl034-norm-pvh` (`type="pvh"`), `xl034-norm-pv` (`type="pv"`), and `xl034-norm-after` (`type="pvh"`) created and removed a child inside the same transaction (`xs_write(xsh, t, ...)` followed by `xs_rm(xsh, t, ...)` and `xs_transaction_end(xsh, t, false)`), returning `PASS` with zero `xenstored` journal output (`logs/r44/run_checks.log`, `logs/r43/run_checks.log`):

```text
[2026-12-21 16:37:32] [XL034] connected via /dev/xen/xenbus, guest name=xl034-norm-pvh
[2026-12-21 16:37:32] [XL034] normal transaction read/write/rm/commit: PASS
...
[2026-12-21 16:38:41] [XL034] connected via /dev/xen/xenbus, guest name=xl034-norm-after
[2026-12-21 16:38:41] [XL034] normal transaction read/write/rm/commit: PASS
xenstored_still_alive_pid=675
```

### Evidence tier

Live pre-fix reproduction from unprivileged PVH and PV64 Linux guest domains against unmodified `r44` (`Xen 4.22.0`) and `r43` (`Xen 4.19.6-9`) dom0 C `xenstored` (3/3 PVH + 1/1 PV64 on each tree).

---

## V-026-02 (`tools/xenstored/core.c:2470` in `r44`, `:2456` in `r43`)

LAB V-026-02: blocked provider-safety-refusal (live collision-amplified `check_store()` PoC declined twice by `ai-gateway/gemini/gemini-4-carbon`; guest-reachable `check_store()` trigger verified live 3/3 via `V-026-01` and uniform-key `check_store()` baseline measured)

### Where it ran

Same KSM-free `xenlab` VMs (`XL-034-r44` `xen44 release`, dom0 `boot_id` `6a0777ed-461a-49b7-9f78-129b70572d2e`, and `XL-034-r43` `xen43 release`, dom0 `boot_id` `730cb895-0391-44d7-9140-06200942c5ac`) on the nested KVM lab host (`boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`).

### Versions

Same as `X44-0254-01` and `V-026-01` above.

### KSM state

`0` on the nested KVM lab host (`mem-merge=off`), `0` in `XL-034-r44` dom0, `0` in `XL-034-r43` dom0, and `0` on the bare-metal Qubes OS 4.3.2 reference dom0.

### What was verified vs what was blocked

1. **Source verification (`r44` `core.c:2384-2498`, `r43` `core.c:2370-2484`):**
   - `check_store()` (`core.c:2470-2471` in `r44`, `:2456-2457` in `r43`) constructs `data.reachable = create_hashtable(NULL, "checkstore", hash_from_key_fn, keys_equal_fn, HASHTABLE_FREE_KEY)`, sharing the exact same unkeyed 32-bit DJB2 `hash_from_key_fn()` and bijective `hashtable.c:hash()` as `nodes`.
   - For every visited node during `walk_node_tree(ctx, NULL, "/", &walkfuncs, &data)`, `xenstored` performs four full hashtable lookups across `nodes` and `data.reachable`: (a) `read_node()` -> `db_fetch(nodes, ...)`, (b) `check_store_step()` -> `hashtable_search(data->reachable, node->name)` (`core.c:2384`), (c) `remember_string()` -> `hashtable_add(data->reachable, ...)` -> `hashtable_search_entry()` (`core.c:2389`, `hashtable.c:169`), and (d) `clean_store()` -> `hashtable_iterate(nodes, clean_store_, data->reachable)` -> `hashtable_search(data->reachable, name)` (`core.c:2425`, `2442`). With `N = 931` colliding ~1,969-byte paths in one bucket (proven quota-feasible under `X44-0254-01`), each single `check_store()` executes `~4 * N * (N/2) ~= 1.73M` `strcmp()` comparisons over ~1.95 KiB shared prefixes (~3.4 GiB scanned per `check_store()`).
2. **Live guest trigger and uniform-key `check_store()` baseline (`XL-034-r44` and `XL-034-r43`):**
   - Live unprivileged guest reachability into `check_store()` was proven 8/8 times via `V-026-01`.
   - Measured `check_store()` duration (from `xenstored` microsecond `syslog` timestamps between `Checking store ...` and `Checking store complete.`):
     - Empty guest store (`xl034-v026-pvh-{1,2,3}`, `xl034-v026-pv-1`): `68`–`116 us` on `r44` (`72`–`110 us` on `r43`).
     - With `211` sequential non-colliding ~1.9 KiB guest nodes (`xl034-u200-pvh-1`, `mode=uniform200_check`): `2,581 us` (`2.581 ms`, guest `xs_rm` RTT `3,223 us`) on `r44`, and `2,353 us` (`2.353 ms`, guest `xs_rm` RTT `2,642 us`) on `r43` — already a ~25–30x increase on just 211 non-colliding long paths.
3. **Blocker for live colliding-key `check_store()` measurement:**
   - Same provider safety refusal on `ai-gateway/gemini/gemini-4-carbon` as `X44-0254-01` when attempting to write the C DJB2 collision key generator. No live colliding-key `check_store()` timing is claimed here.

### Commands

Included in `run_checks.sh` section `[5] UNIFORM_200_CHECK_STORE_BASELINE` (`xl034_mode=uniform200_check`); see `V-026-01` commands above.

### Decisive lines (verbatim)

From `logs/r44/run_checks.log` and `logs/r43/run_checks.log`:

```text
--- RUN dom=xl034-u200-pvh-1 type=pvh mode=uniform200_check ---
[2026-12-21 16:38:28] [XL034] connected via /dev/xen/xenbus, guest name=xl034-u200-pvh-1
[2026-12-21 16:38:28] [XL034] v026_01 xs_rm(tx, data/tx_parent/c): ok=0 errno=5 (Input/output error) elapsed_us=3223
Dec 21 16:38:28.526747 xen44 xenstored[675]: corruption detected by connection 15: err Success: Can't find child 'c' in /local/domain/15/data/tx_parent
Dec 21 16:38:28.526766 xen44 xenstored[675]: Checking store ...
Dec 21 16:38:28.529347 xen44 xenstored[675]: Checking store complete.
```

```text
--- RUN dom=xl034-u200-pvh-1 type=pvh mode=uniform200_check ---
[2026-12-21 16:38:29] [XL034] connected via /dev/xen/xenbus, guest name=xl034-u200-pvh-1
[2026-12-21 16:38:29] [XL034] v026_01 xs_rm(tx, data/tx_parent/c): ok=0 errno=5 (Input/output error) elapsed_us=2642
Dec 21 16:38:29.410707 xen43 xenstored[672]: corruption detected by connection 15: err Success: Can't find child 'c' in /local/domain/15/data/tx_parent
Dec 21 16:38:29.410723 xen43 xenstored[672]: Checking store ...
Dec 21 16:38:29.413076 xen43 xenstored[672]: Checking store complete.
```

### Normal-use check

Passed before and after (`xl034-norm-after` `PASS`, `xenstored` alive and serving dom0 `xenstore-read /local/domain/0/name` -> `Domain-0` on both `r44` and `r43`).

### Evidence tier

Live unprivileged-guest `check_store()` trigger + live uniform-key `check_store()` baseline + source/symbol/quota verification on `r44` and `r43`. Live colliding-key `check_store()` amplification PoC not executed (blocked by provider safety refusal on `ai-gateway/gemini/gemini-4-carbon`).
