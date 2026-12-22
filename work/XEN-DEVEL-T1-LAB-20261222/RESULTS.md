# T1 Live Verification Results: `tools/xenstored` `DOMID_ANY` from a Socket Client Crashes `xenstored`

**Verdict:** `VERIFIED` (reproduced 4/4 times across 4 independent fresh boots on unmodified `xen44` `release`: 3/3 via `xenstore-chmod` CLI and 1/1 via a `libxenstore` C client using `<xen/xen.h>` `DOMID_ANY`).

**Classification note:** Ordinary dom0-local socket bug (NOT a security vulnerability under Xen `AGENTS.md` §5.1). Only a privileged dom0 process able to connect to `/var/run/xenstored/socket` (`srw------- root:root`) reaches `domain_alloc_permrefs()` with `conn->domain == NULL`.

## Important Constant Clarification (`DOMID_ANY` vs `DOMID_IDLE`)

In `xen/include/public/xen.h` (both in `/srv/lanes/xenwave/trees/r44/xen/include/public/xen.h` and `/usr/include/xen/xen.h` on `xen44` dom0):
- Line 616: `#define DOMID_ANY            xen_mk_uint(0x7FF5)` (**`32757`**)
- Line 619: `#define DOMID_IDLE           xen_mk_uint(0x7FFF)` (**`32767`**)

The task prompt parenthetically noted `32767 / 0x7fff`; live control checks confirmed that `n0 r32767` (`DOMID_IDLE`) does **not** crash `xenstored` (it does not match `domid == DOMID_ANY` and falls through to `xenmanage_get_domain_info()`), whereas `n0 r32757` (`DOMID_ANY = 0x7FF5`) deterministically crashes `xenstored` with `SIGSEGV`.

## Test Environment and Exact Versions

- **Host:** `xenlab` (`aws`), `host_boot_id=843bd23c-1911-4b25-977e-80b053fa9928`
- **KSM:** `0` on both host (`/sys/kernel/mm/ksm/run = 0` before boot, between runs, and after stop) and dom0 (`/sys/kernel/mm/ksm/run = 0` on all 4 boots); QEMU launched with `-machine q35,accel=kvm,mem-merge=off` (`mem_merge=off` in `xenlab` `info`).
- **VM:** Throwaway `xenlab` VM `XEN-T1-xen44-rel`, image `xen44`, build `release`, 4 vCPUs, 8192 MiB RAM (`dom0_mem=2048M,max:2048M`).
- **Image checksum:** `xen44.qcow2` SHA-512 `78fc8a0fd36dd1abaf5d5319fa665cb21c7ac60141dcaaa7d0ea496e3f26d6d667fa7968b35e0361836481f7e69e9388bdd389bd11ac7c4a7921d5bab0e159f3` (built from Xen `RELEASE-4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`, tree `/srv/lanes/xenwave/trees/r44`).
- **Xen hypervisor (`xl info`):** `xen_version: 4.22.0`, `build_id: 1732212c769a56f201d9028c8c9b09debda9d5bd`, `cc_compiler: gcc (Debian 14.2.0-19) 14.2.0`, `cc_compile_date: Mon Dec 21 18:18:31 UTC 2026`, `xen_scheduler: credit2`.
- **Dom0 OS / kernel:** Debian 13.8, `Linux xen44 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64 GNU/Linux`.
- **Unmodified C `xenstored`:** `/usr/sbin/xenstored` (`ELF 64-bit LSB pie executable, x86-64, not stripped`, `BuildID[sha1]=22bb01b03e7207f2d239aae434d7d8eeb110c94b`, SHA-256 `56fa46efa64de4d75eeb4f5b64c865044c4d5bbe82fdbbf0ce9c35779a00872a`).
- **Client binary:** `/usr/bin/xenstore-chmod` (SHA-256 `695efba84b828c27921683faad027cf624f5c2a648c92225e223bb733b072bd6`).
- **Systemd unit:** `/usr/lib/systemd/system/xenstored.service` (`Type=notify`, `RemainAfterExit=true`, `ExecStart=/etc/xen/scripts/launch-xenstore`).

## Source and Binary Root-Cause Confirmation

1. `tools/xenstored/posix.c:271-287` (`accept_connection()`) allocates Unix socket connections via `new_connection(&socket_funcs)` with `conn->domain == NULL`.
2. `tools/xenstored/core.c:1820-1844` (`do_set_perms()`) parses permission strings via `xenstore_strings_to_perms()` and calls `domain_alloc_permrefs(conn, &perms)`.
3. `tools/xenstored/domain.c:1783-1786` (`domain_alloc_permrefs()`):
   ```c
   if (domid == DOMID_ANY) {
       if (!(conn->domain->features &
             XENSTORE_SERVER_FEATURE_DOMID_ANY))
           perms->p[i].perms |= XS_PERM_IGNORE;
       continue;
   }
   ```
   When `conn->domain == NULL`, reading `conn->domain->features` (`offsetof(struct domain, features) == 0x14`) triggers a user-mode read page fault at virtual address `0x14` (`SIGSEGV`, `error 4`).
4. Disassembly of `/usr/sbin/xenstored` (`logs/xenstored-symbol-check.log`) confirms offset `0xd3d3` is `domain_alloc_permrefs+115`:
   ```text
   0x000000000000d3c2 <+98>:  mov    (%rax),%ebp
   0x000000000000d3c4 <+100>: cmp    $0x7ff5,%ebp
   0x000000000000d3ca <+106>: jne    0xd390 <domain_alloc_permrefs+48>
   0x000000000000d3cc <+108>: mov    0x98(%r14),%rdx
   0x000000000000d3d3 <+115>: testb  $0x8,0x14(%rdx)
   ```
   Every live crash across all 4 boots faulted at exact instruction offset `0xd3d3` and fault address `0x14`.

## Summary Table Across All 4 Fresh Boots

| Run | Dom0 `boot_id` | `KSM` (host / dom0) | Normal Control (`n0 r1`) | `DOMID_IDLE` (`n0 r32767`) Control | Trigger Client (`DOMID_ANY` = `32757` / `0x7ff5`) | `xenstored` PID Before -> After | Kernel Segfault Line | Post-Trigger `timeout 5 xenstore-ls /` |
|---|---|---|---|---|---|---|---|---|
| Run 1 | `c5877d73-95e3-41a7-b6c4-0699c6c4dd08` | `0` / `0` | PASS (`PID 676` alive) | PASS (`PID 676` alive) | `xenstore-chmod /t1-domid-any n0 r32757` (exit `1`, `EBADF`) | `676` -> `NONE` (`Tasks: 0`) | `xenstored[676]: segfault at 14 ... error 4 in xenstored[d3d3,...]` | exit `124` (hung/dead) |
| Run 2 | `1bd6d3fa-3db7-4b81-acba-06b9cade847e` | `0` / `0` | PASS (`(n0,r1)`, `PID 675` alive) | PASS (`(n0,r32767)`, `PID 675` alive) | `xenstore-chmod /t1-domid-any n0 r32757` (exit `1`, `EBADF`) | `675` -> `NONE` (`Tasks: 0`) | `xenstored[675]: segfault at 14 ... error 4 in xenstored[d3d3,...]` | exit `124` (hung/dead) |
| Run 3 | `8834238a-0178-40e1-a3e6-bf162706b0bc` | `0` / `0` | PASS (`(n0,r1)`, `PID 671` alive) | n/a | `xenstore-chmod /t1-domid-any n0 r32757` (exit `1`, `EBADF`) | `671` -> `NONE` (`Tasks: 0`) | `xenstored[671]: segfault at 14 ... error 4 in xenstored[d3d3,...]` | exit `124` (hung/dead) |
| Run 4 | `20fa8ccd-56db-4ddd-91c4-53a211e49ada` | `0` / `0` | PASS (CLI + `libxenstore` `n0 r1`, `PID 671` alive) | PASS (`libxenstore` `n0 r32767`, `PID 671` alive) | `/root/t1_domid_any_client domid_any` (`libxenstore`, `strace` confirmed `/var/run/xenstored/socket`, exit `1`, `EBADF`) | `671` -> `NONE` (`Tasks: 0`) | `xenstored[671]: segfault at 14 ... error 4 in xenstored[d3d3,...]` | exit `124` (hung/dead) |

## Exact Commands Run

```bash
# On aws host
xenlab start XEN-T1-xen44-rel xen44 release
xenlab ssh XEN-T1-xen44-rel "/root/run_t1_in_dom0.sh cli-plain run1 1"
xenlab reboot XEN-T1-xen44-rel release
xenlab ssh XEN-T1-xen44-rel "/root/run_t1_in_dom0.sh cli-plain run2 1"
xenlab reboot XEN-T1-xen44-rel release
xenlab ssh XEN-T1-xen44-rel "/root/run_t1_in_dom0.sh cli-plain run3 0"
xenlab reboot XEN-T1-xen44-rel release
xenlab ssh XEN-T1-xen44-rel "/root/run_t1_in_dom0.sh libxenstore run4-libxenstore 0"
xenlab stop XEN-T1-xen44-rel
xenlab list --running
```

Inside dom0 (`scripts/run_t1_in_dom0.sh`):
- **Normal-use control:**
  ```bash
  xenstore-write /t1-ctrl "control-ok"
  xenstore-chmod /t1-ctrl n0 r1
  xenstore-ls -p / | grep -E 't1-ctrl|tool ='
  xenstore-read /t1-ctrl
  xenstore-rm /t1-ctrl
  ```
- **`DOMID_IDLE` (`0x7fff` / `32767`) distinction control:**
  ```bash
  xenstore-write /t1-idle-ctrl "idle-ctrl"
  xenstore-chmod /t1-idle-ctrl n0 r32767
  xenstore-ls -p / | grep 't1-idle-ctrl'
  xenstore-rm /t1-idle-ctrl
  ```
- **`T1` trigger (Runs 1–3, CLI):**
  ```bash
  xenstore-write /t1-domid-any "t1-probe"
  xenstore-chmod /t1-domid-any n0 r32757
  ```
- **`T1` trigger (Run 4, `libxenstore` C client `scripts/t1_domid_any_client.c`):**
  ```bash
  gcc -Wall -Wextra -O2 /root/t1_domid_any_client.c -lxenstore -o /root/t1_domid_any_client
  /root/t1_domid_any_client control
  /root/t1_domid_any_client domid_idle
  strace -e trace=connect,writev,read,readv -s 80 /root/t1_domid_any_client domid_any
  ```

## Verbatim Decisive Lines

### Normal-use baseline and `DOMID_IDLE` control (from `logs/run2-cli-plain.log`)

```text
PID_BEFORE=675
xenstore-write /t1-ctrl rc=0
xenstore-chmod /t1-ctrl n0 r1 rc=0
tool = ""  . . . . . . . . . . . . . . . . . . . . . . . . .  (n0)
t1-ctrl = "control-ok" . . . . . . . . . . . . . . . . . . .  (n0,r1)
xenstore-read /t1-ctrl -> control-ok
xenstore-rm /t1-ctrl rc=0
PID_AFTER_CTRL=675 (unchanged: YES)

xenstore-chmod /t1-idle-ctrl n0 r32767 rc=0
t1-idle-ctrl = "idle-ctrl" . . . . . . . . . . . . . . . . .  (n0,r32767)
PID_AFTER_IDLE=675 (unchanged: YES)
```

### Run 1 trigger (`logs/run1-cli-plain.log`)

```text
+ xenstore-write /t1-domid-any t1-probe
+ xenstore-chmod /t1-domid-any n0 r32757
xenstore-chmod: Error occurred setting permissions on '/t1-domid-any': Bad file descriptor
TRIGGER_EXIT_CODE=1
PID_BEFORE=676
PID_AFTER=NONE
OLD_PID_ALIVE=NO
(no xenstored process running)
[   48.183235] xenstored[676]: segfault at 14 ip 0000563a761283d3 sp 00007ffc39de5040 error 4 in xenstored[d3d3,563a7611e000+11000] likely on CPU 0 (core 0, socket 0)
POST_TRIGGER_XENSTORE_LS_RC=124
```

### Run 2 trigger (`logs/run2-cli-plain.log`)

```text
xenstore-chmod: Error occurred setting permissions on '/t1-domid-any': Bad file descriptor
TRIGGER_EXIT_CODE=1
PID_BEFORE=675
PID_AFTER=NONE
OLD_PID_ALIVE=NO
Dec 22 17:28:06 xen44 kernel: xenstored[675]: segfault at 14 ip 0000565438bdf3d3 sp 00007ffe794a3c30 error 4 in xenstored[d3d3,565438bd5000+11000] likely on CPU 2 (core 2, socket 0)
POST_TRIGGER_XENSTORE_LS_RC=124
```

### Run 3 trigger (`logs/run3-cli-plain.log`)

```text
xenstore-chmod: Error occurred setting permissions on '/t1-domid-any': Bad file descriptor
TRIGGER_EXIT_CODE=1
PID_BEFORE=671
PID_AFTER=NONE
OLD_PID_ALIVE=NO
Dec 22 17:28:27 xen44 kernel: xenstored[671]: segfault at 14 ip 000056386e21d3d3 sp 00007ffc6995de80 error 4 in xenstored[d3d3,56386e213000+11000] likely on CPU 0 (core 0, socket 0)
POST_TRIGGER_XENSTORE_LS_RC=124
```

### Run 4 `libxenstore` C client with Unix-socket `strace` (`logs/run4-libxenstore.log`)

```text
--- libxenstore control (n0 r1) ---
headers: DOMID_ANY=32757 (0x7ff5), DOMID_IDLE=32767 (0x7fff)
xs_write(/t1-libxs-ctrl) OK
xs_set_permissions(/t1-libxs-ctrl, [n0, r1]) -> ok=1 errno=0 (Success)
xs_get_permissions(/t1-libxs-ctrl) -> n0 r1
LIBXS_CTRL_RC=0
--- libxenstore domid_idle (n0 r32767 / 0x7fff) ---
headers: DOMID_ANY=32757 (0x7ff5), DOMID_IDLE=32767 (0x7fff)
xs_write(/t1-libxs-idle) OK
xs_set_permissions(/t1-libxs-idle, [n0, r32767]) -> ok=1 errno=0 (Success)
xs_get_permissions(/t1-libxs-idle) -> n0 r32767
LIBXS_IDLE_RC=0
--- libxenstore domid_any (n0 r32757 / 0x7ff5) with socket trace ---
headers: DOMID_ANY=32757 (0x7ff5), DOMID_IDLE=32767 (0x7fff)
connect(3, {sa_family=AF_UNIX, sun_path="/var/run/xenstored/socket"}, 110) = 0
read(3, "\v\0\0\0\0\0\0\0\0\0\0\0\3\0\0\0", 16) = 16
read(3, "OK\0", 3)                      = 3
xs_write(/t1-libxs-any) OK
read(3, "", 16)                         = 0
xs_set_permissions(/t1-libxs-any, [n0, r32757]) -> ok=0 errno=9 (Bad file descriptor)
+++ exited with 1 +++
Dec 22 17:29:14 xen44 kernel: xenstored[671]: segfault at 14 ip 000055f26c9813d3 sp 00007fff9c1f51b0 error 4 in xenstored[d3d3,55f26c977000+11000] likely on CPU 3 (core 3, socket 0)
```

### `systemctl status xenstored` and `journalctl -u xenstored` Observation

Because `/usr/lib/systemd/system/xenstored.service` sets `RemainAfterExit=true` and `Main PID` is the exited launcher `/etc/xen/scripts/launch-xenstore`, `systemctl status xenstored` continues to display `Active: active (exited)` after `xenstored` dies; however, `Tasks:` drops from `1` to `0` and the `CGroup: /system.slice/xenstored.service` becomes empty (no `xenstored` process), while `journalctl -u xenstored -b` records no post-startup messages and the `SIGSEGV` is recorded by the kernel in `journalctl -k -b` / `dmesg`:

```text
# Before trigger (Run 2):
      Tasks: 1 (limit: 2228)
     CGroup: /system.slice/xenstored.service
             └─675 /usr/sbin/xenstored --pid-file /var/run/xen/xenstored.pid

# After trigger (Run 2):
     Active: active (exited) since Tue 2026-12-22 17:28:02 UTC; 4s ago
      Tasks: 0 (limit: 2228)
     CGroup: /system.slice/xenstored.service
```

## VM Teardown Verification (`logs/xenlab-cleanup-list-running.log`)

```text
xenlab: XEN-T1-xen44-rel stopped, overlay deleted; serial log kept in /srv/qubes-lab/xenlab/run/XEN-T1-xen44-rel
NAME                     IMAGE  BUILD    STATE    PORT   STARTED
running 0/8; MemAvailable 111 GB; 770 GB free disk; ksm/run 0
```
