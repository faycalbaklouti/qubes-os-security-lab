# Independent Maintainer & Regression Review — Lane S6 (`verify-gemini-s6`)

- **Reviewer:** `gemini/gemini-4-carbon` (fresh-context independent adversarial maintainer review)
- **Date:** 2026-12-04
- **Reviewed Target:** `/srv/qubes-lab/runs/saturation-20261204/lane-s6/` — all 17 findings (`S6-01`..`S6-17`, including `S6-07a`/`S6-07b`), 2 clean repositories (`qubes-app-thunderbird`, `qubes-app-linux-gpg-sign`), and all 21 patch files in `lane-s6/patches/` (auditing both the initial `15:06` run and the `16:43` in-place patch revisions), plus the E2E container logs in `/srv/qubes-lab/runs/saturation-20261204/verify-opus-s6/logs/` and `ext/nm-dns-manager.c`.
- **Workspace:** `/srv/qubes-lab/runs/saturation-20261204/verify-gemini-s6/` (`/srv/qubes-lab/tracker/` and `/srv/qubes-lab/repos/` strictly untouched).

---

## Executive Verdict Table (`S6-01` .. `S6-17`)

> **Headline QSB Gate Finding:** **0 of 17** Lane S6 findings qualify for `advisories/01-in-qubes-threat-model-qsb/`. Every valid Lane S6 finding belongs in **`advisories/02-outside-threat-model-worth-fixing/` (Non-QSB)** — `S6-09` requires an optional non-default package plus `dom0` key-file misconfiguration, `S6-03` requires non-default `RemoteVM` plus simultaneous `policy.sock` outage, `S6-02` requires opt-in IPv6 plus post-boot RDNSS arrival and emits a desktop error banner, `S6-07a` (`gptfix`) runs inside the guest VM's own initramfs (never in `dom0`), and `S6-15` is per-request CTAP2 protocol/availability handling from `sys-usb`.
>
> **Headline Patch Regressions Caught:**
> 1. **`S6-01` (`qubes-core-agent-linux-main.patch`):** `verify-opus-s6` E2E logs caught an odd-copy bind-mount leak (`1, 0, 1, 0`) and broken user-owned `~/QubesIncoming` symlinks in the `15:06` patch. Our review of the `16:43` revision caught **two remaining regressions on `main`**: (a) explicit `incoming_dir` arguments with trailing `/` (e.g. `/home/user/QubesIncoming/backup#restore/tmp1/`) or `.` fail with `Invalid incoming directory`, and (b) the child's `chroot(".")` still executes **underneath** the bind mount (`mnt_id=1451` vs `853`) because `cwd` was entered before `mount(".", ".", ...)`. Fixed and E2E-verified in `verify-gemini-s6/patches/qubes-core-agent-linux-main.patch`.
> 2. **`S6-04` (`qubes-core-qrexec-{main,r43}.patch`):** `s6-04-realshape.log` + `qubes/api/internal.py:150-160` refuted `findings.md`'s `KeyError: 'guivm'` and `uuid:` `relayvm` claims; additionally, the `15:06` draft's `effective_source = requested_source or source` introduced a **cross-GuiVM deny-notification spoofing bug** whenever an untrusted AppVM sent a forged `requested_source` in `MSG_TRIGGER_SERVICE4` (`RequestError` subclasses `AccessDenied`). The `16:43` patch already dropped `_source_guivm` and kept only the real `--path` `AttributeError` fix (`PASS`), while `lane-s6/findings.md` still needs updating to match.
> 3. **`S6-05` (`qubes-core-qubesdb-{main,r43}.patch`):** `qdb_open()` sets `errno = EINVAL` when `malloc(sizeof(*h))` fails (clobbering `ENOMEM`), and `r43` `qdb_multiread()` leaves `free(ret)` instead of `free_multiread_entries(ret, count)` on 5 remaining OOM/read-failure paths. Fixed in `verify-gemini-s6/patches/qubes-core-qubesdb-{main,r43}.patch`.

| ID | Repository | Patch Verdict | Threat-Model / Claim Verdict | Summary |
|---|---|---|---|---|
| **S6-01** | `qubes-core-agent-linux` | **SURGICAL FIX (`main`)** / **PASS (`r43`)** | **PASS (`Non-QSB`)** | `16:43` fixed mount leak & `~/QubesIncoming` user symlinks, but `main` still breaks trailing `/` and `.` explicit target dirs and chroots underneath the bind mount. Replacement: `verify-gemini-s6/patches/qubes-core-agent-linux-main.patch`. |
| **S6-02** | `qubes-core-agent-linux` | **PASS** (`main` & `r43`) | **DOWNGRADE** (`QSB-Adjacent` -> **`Non-QSB`**) | `nm-dns-manager.c:617-626` + `nm-30-qubes.conf` (`rc-manager=file`) + live `ip netns` (`3/3` leaked IPv6 pings on `accept -> drop`) 100% confirm the bug. Non-QSB because IPv6 is off by default, fresh VM starts fail closed (`0/3`), and `notify-send` alerts the user. |
| **S6-03** | `qubes-core-qrexec` | **PASS** (`16:43` `main` & `r43`) | **DOWNGRADE** (`QSB Candidate` -> **`Non-QSB`**) | Real fail-open `qrexec-policy-exec` fallback on relayed `requested_source_domain != remote_domain_name`, plus DispVM `Start`-failure `Kill` and FD/buffer fixes. Non-QSB: requires non-default `RemoteVM` + simultaneous `policy.sock` unavailability. |
| **S6-04** | `qubes-core-qrexec` | **PASS** (`16:43` `main` & `r43`) | **REFUTE/PARTIAL (`Non-QSB`)** | `qubes/api/internal.py` sets `"guivm": None` and `"relayvm": <name|None>` (no `KeyError`, no `uuid:` `relayvm`), and `15:06` `_source_guivm` allowed forged `requested_source` deny-notification spoofing. `16:43` patch cleanly keeps only `parsed_args.path[2:]` (`PASS`); update `findings.md`. |
| **S6-05** | `qubes-core-qubesdb` | **SURGICAL FIX** (`main` & `r43`) | **DOWNGRADE (`Non-QSB` hygiene)** | `qubesdb-read -r -e` `argv` NUL overwrite and Python stale-`ENOENT` bug are real; `hdr.data_len` `0xFFFFFFFF` overflow is defensive library hygiene (`qubesdb-daemon` enforces `QDB_MAX_DATA = 3072`). Drop `errno = EINVAL` on `qdb_open` OOM + complete `r43` `free_multiread_entries`. |
| **S6-06** | `qubes-core-vchan-xen` | **PASS** (`main` & `r43`) | **PASS (`Non-QSB`)** | `libvchan_server_init()` `domain`/`port` bounds check and `xs_rm` cleanup on `xc_interface_open()` failure match `libvchan_client_init_async()` / `libvchan_close()`. |
| **S6-07a** | `qubes-linux-utils` | **PASS** (`main` & `r43`) | **REFUTE `dom0` claim -> `Non-QSB`** | `gptfix` (`gptfixer/gpt.c`) is packaged **only** in VM-side `qubes-kernel-vm-support` (guest initramfs on `/dev/xvda`) and **never** runs in `dom0` or storage domains. `return 0` on `MyLBA != sector_offset` + underflow guard is clean guest hygiene. |
| **S6-07b** | `qubes-linux-utils` | **PASS** (`main` & `r43`) | **REFUTE live crash -> `Non-QSB` hygiene** | Linux `fs/proc/meminfo.c` unconditionally prints `SwapTotal`/`SwapFree` before `HugePages_*` even when swap is disabled, so real `/proc/meminfo` reaches `nitems == 63` before EOF/non-`kB` lines. `&& *ptr`, `strchr`, `malloc` check, and `strncmp` are clean UB/bounds fixes; update `findings.md`. |
| **S6-08** | `qubes-app-linux-usb-proxy` | **PASS** (`main` & `r43`) | **PASS (`Non-QSB`)** | Verified against Linux `drivers/usb/usbip/vhci_sysfs.c:41` (`"hs  %04u %03u "`). Fixes real stray `\` in `usb-export` `cleanup()`, `r43` `[[` bashism in `#!/bin/sh` `usb-import`, `1-1` vs `1-10` prefix lookup, `b':::'` empty interfaces, and `devices_cache` rollback. |
| **S6-09** | `qubes-app-yubikey` | **PASS** (`16:43` `main`) | **DOWNGRADE** (`QSB Candidate` -> **`Non-QSB`**) | End-to-end PAM test (`s6-09-e2e-pam*.log`) confirms `"x" = "x"` unlock with no YubiKey when `yk-secret-key.hex` is empty/malformed/CRLF and `00000000` NK3 fallback, plus `qvm-run --` compatibility on Python 3.13/3.14. Non-QSB: optional package + requires `dom0` key-file misconfiguration. |
| **S6-10** | `qubes-app-shutdown-idle` | **PASS** (`main`) | **PASS (`Non-QSB`)** | `NetworkWatcher.init_device_list()` filtering `vif*` fixes real broken NetVM idle detection (`lo`/`eth0` kept `self.devices` permanently non-empty); `WindowError` and `wait_future` guards are clean. |
| **S6-11** | `qubes-app-linux-snapd-helper` | **PASS** (`main`) | **PASS (`Non-QSB`)** | Fixes empty-dir `ls` noise, parallel snap instance `<snap>_<key>_<rev>.snap` splitting (`${base%_*}` / `${base##*_}`), `x<N>` local revisions, and `.mount` unit filename validation under `/bin/sh`. |
| **S6-12** | `qubes-app-linux-split-gpg` | **PASS** (`main`) | **PASS (`Non-QSB`)** | Fixes real `0xF4` UTF-8 validation bug (`total_size = 4` missing -> `U+100000..U+10FFFF` rejected), server negative `hdr.fd_num` exit, `sigchld_handler` `errno`/`wait() > 0`, `qrexec-client-vm --`, and `--auto-key-locate=local,wkd`. |
| **S6-13** | `qubes-app-linux-split-gpg2` | **PASS** (`main`) | **PASS (`Non-QSB`)** | Fixes duplicate Assuan `ERR` + session kill when `SIGKEY`/`SETKEY` probes an absent key, `<=1000`-byte `_parse_sexpr` `RecursionError`, `inquire_command_D` canonical line chunking, `setup_subkey_keyring()` parent `exporter.stdout` pipe deadlock, and dotted VM names. |
| **S6-14** | `qubes-app-linux-split-ssh` | **PASS** (`main`) | **PASS (`Non-QSB`)** | Moves `mkdir`/`rm` in `start-forwarder` inside `runuser -u "$USER"`, validates `/rw/config/split-ssh-vault` without shell interpolation, passes `qrexec-client-vm --` (verified against `getopt_long("+...")`), checks `$SOCK` in `start-agent`, and guards `split-ssh enroll` arg count. |
| **S6-15** | `qubes-app-u2f` | **PASS** (`main`) | **DOWNGRADE** (`QSB-Adjacent` -> **`Non-QSB`**) | Verified against `python-fido2` `2.2.1` `CtapHidDevice._do_call()` (`r_cmd == TYPE_INIT | cmd` rejects `CTAPHID.MSG` `0x03` on `CTAPHID.CBOR` `0x10` requests with `INVALID_COMMAND`), `CtapError` catch, `MAX_MSG_SIZE` check, `allow_list` validation, multi-credential `NO_CREDENTIALS` retry, and `uhid_event.get_report.id`. |
| **S6-16** | `qubes-app-linux-pdf-converter` | **PASS** (`main`) | **PASS (`Non-QSB`)** | Fixes `/tmp` -> `~/QubesUntrustedPDFs` `EXDEV` via `shutil.move()`, `LimitOverrunError` in `recvline()`, NUL-byte password check, idempotent `CLIENT_VM_CMD[-1]`, `gm identify` returncode check, task cancellation, and `qvm-convert-pdf.gnome` private FIFO + two-line `ocr_settings.py` parsing. |
| **S6-17** | `qubes-app-linux-img-converter` | **PASS** (`main`) | **PASS (`Non-QSB`)** | Passes `--` to `mv` and `qimg-convert-client` (verified against `argparse`), replaces `| zenity` exit-code masking with private FIFO + `wait "$conv_pid"`, and removes `[[` bashism in `#!/bin/sh` `qvm-convert-img-gnome`. |

---

## 1. Inspection of `verify-opus-s6/logs/` & Upstream Cross-Checks

1. **`s6-01-qfile-unpacker-e2e.log`, `s6-01-qfile-unpacker-e2e-2.log`, `s6-01-qfile-unpacker-e2e-fix.log` (`S6-01`):**
   - **Caught in `15:06` patch:** Every odd-numbered `qvm-copy` on `main` left a leaked bind mount on `/home/user/QubesIncoming/work` (`T1.1: 1`, `T1.2: 0`, `T1.3: 1`) because `statx(AT_FDCWD, ".", ...)` inspected `current->fs->pwd` **underneath** the newly created bind mount and skipped `umount2(".")`. In addition, `O_NOFOLLOW` on `open(incoming_dir_root, ...)` broke user-owned `~/QubesIncoming -> /data/qi` symlinks (`T2: Not a directory`) on both `main` and `release4.3`.
   - **Caught by our fresh review on top of `s6-01-qfile-unpacker-e2e-fix.log` (`16:43` patch):** See Section 2.1 below — `16:43` still breaks explicit `incoming_dir` paths with trailing slashes (`/dir/`) or `.`, and leaves the child's `chroot(".")` underneath the bind mount.
2. **`s6-02-netns-packet-test.log` & `ext/nm-dns-manager.c` (`S6-02`):**
   - `ext/nm-dns-manager.c:617-626` (`merge_one_l3cd`) appends `%<ifname>` whenever `IN6_IS_ADDR_LINKLOCAL(&a)` is true (`g_strlcat(buf, "%", ...); g_strlcat(buf, ifname, ...)`), and Qubes OS `network/nm-30-qubes.conf` + `network/qubes-fix-nm-conf.sh` explicitly configure `[main] rc-manager=file` and `dns=default` in NetVMs.
   - `s6-02-netns-packet-test.log` (Fedora 41, `nftables v1.0.9`, kernel `7.0.0-1018-aws`) demonstrates end-to-end packet behavior: when `nameserver fe80::1%eth0` appears after an IPv6 qube started with `accept`, tightening to `drop` fails in both `apply_rules()` and `handle_addr()`'s fallback (`uplink saw IPv6 echo requests: 3/3` pre-fix vs `0/3` post-fix). Step 4 also shows that a qube starting **after** `fe80::1%eth0` is already present fails **closed** (`0/3`) because `create_chain()` jumps to an empty per-VM chain before `forward`'s `policy drop`. (`s6-02-netns-packet-test-fc44.log` exited `125` from container CLI setup, not a test failure.)
3. **`s6-03-04-qrexec-suite-*.log` & `s6-04-realshape.log` (`S6-03`, `S6-04`):**
   - All 4 `qrexec` C suites (`main`/`release4.3`, base/s6) built cleanly under `clang 19.1.7 -Wall -Wextra -Werror -fsanitize=address,undefined`.
   - `s6-04-realshape.log` tested real `qubes-core-admin` `qubes/api/internal.py:150-160` `system_info` dicts, proving `"guivm"` is `None` (never missing -> no `KeyError`) and `"relayvm"` is `domain.relayvm.name` (never `uuid:...`), while confirming `D: EXCEPTION AttributeError: 'list' object has no attribute 'path'` on `qrexec-policy-exec --path` (`rc=0` post-fix).
   - Independently, we verified that the `15:06` `_source_guivm` / `effective_source = requested_source or source` change in `handle_request()` allowed any untrusted AppVM (`guivm='sys-gui-untrusted'`) to send a forged `requested_source='vault'` in `MSG_TRIGGER_SERVICE4` and spoof `'source': 'vault'` to `'dom0'` when `Request.__init__` raised `RequestError(AccessDenied)`. The `16:43` `qubes-core-qrexec-{main,r43}.patch` already removed `_source_guivm` and retained only the `--path` fix (`PASS`).
4. **`s6-09-e2e-pam*.log` & `s6-09-qvm-run-argparse.log` (`S6-09`):**
   - Real `rpmbuild` + `pam_exec.so` + `pamtester` on Fedora 41 (OpenSSL 3.2.6) and Fedora 44 (OpenSSL 3.5.9) reproduced `GRANT` with **no YubiKey** on default comment-only `yk-secret-key.hex` (`T1`, `T1u`), malformed hex `0xINVALIDHEX` (`T2`), odd-length hex `abc` (`T2b`), password-only with empty key (`T7d`), and invalid NK3 secret + `00000000` reply from `sys-usb` (`T8b`), all fixed to `DENY` post-patch while preserving valid YubiKey/NK3 `GRANT` (`T4`, `T4u`, `T5`, `T7`, `T7c`, `T8c`).
   - Note on `T8c` in `s6-09-e2e-pam.log` (`fc41`): minimal `fc41` container lacked `dom0`'s NOPASSWD `sudo` account setup — notice **unpatched** `up` on `fc41` ALSO printed `counter file now: No such file or directory` while returning `GRANT` (proving upstream silently ignored `sudo tee` failure and left the HOTP counter un-incremented!), whereas `s6-09-e2e-pam-fc41-sudoshim.log` and `fc44` passed 19/19 (`counter file now: 2`). Real Qubes `dom0` ships `%qubes ALL=(ALL) NOPASSWD: ALL` and `Defaults !requiretty` in `qubes-core-admin-linux`.
   - `s6-09-qvm-run-argparse.log` verified `qubesadmin.tools.qvm_run.parser.parse_args()` with `-a -u root --nogui -p -- sys-usb ...` on Python 3.13.9 and 3.14.10.

---

## 2. Detailed Technical Review & Surgical Fixes

### 2.1 `S6-01` — `qubes-core-agent-linux` (`qubes-rpc/qfile-unpacker.c`) — **SURGICAL FIX (`main`) / PASS (`r43`)**

In the `16:43` `lane-s6/patches/qubes-core-agent-linux-main.patch`:
1. **Explicit target directory regression (`qfile-unpacker.c:267-270`):**
   ```c
   const char *slash = strrchr(incoming_dir, '/');
   incoming_dir_name = slash ? slash + 1 : incoming_dir;
   if (!is_valid_remote_domain(incoming_dir_name))
       gui_fatal("Invalid incoming directory %s", incoming_dir);
   ```
   When `qfile-unpacker <uid> <dir>` is called with a trailing slash (e.g. `/home/user/QubesIncoming/backup#restore/tmp1/`) or `.`, `incoming_dir_name` evaluates to `""` or `"."` and aborts with `Invalid incoming directory` (whereas upstream `realpath(incoming_dir, NULL)` succeeded).
2. **`chroot(".")` executes underneath the bind mount (`qfile-unpacker.c:286,356`):**
   `fchdir(incoming_dir_fd)` runs *before* `mount(".", ".", MS_BIND | ...)`. In Linux VFS, mounting onto `.` does not advance `current->fs->pwd`, nor does `chroot(".")` follow the stacked mount (`dot mnt_id=1451, bind mnt_id=853 -> child chroot(".") / mnt_id=1451 UNDERNEATH_BIND_MOUNT`). Re-opening `openat(incoming_dir_parent_fd, incoming_dir_name, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)` and calling `fchdir()` after the `flock`/`mount` block places `cwd` and the child's `chroot(".")` onto the bind mount while keeping `incoming_dir_fd` open for `flock()` and remaining 100% compatible with `selinux/qubes-qfile-unpacker.te` (no `/proc` readlink needed).

**Verified E2E before/after trace (`verify-gemini-s6/logs/s6-01-{before,after}-surgical.log`):**
```text
=== CURRENT-LANE-S6 (16:43) ===
5) Explicit directory WITH trailing slash (/home/user/QubesIncoming/backup#restore/tmp1/):
   trailing_slash: rc=1 err=[qfile-unpacker: Fatal error: Invalid incoming directory /home/user/QubesIncoming/backup#re] file=no mounts=0
6) Explicit directory '.' from cwd (/home/user/QubesIncoming/backup#restore/tmp2):
   dot_arg: rc=1 err=[qfile-unpacker: Fatal error: Invalid incoming directory . (error type: No such process) ] file=no mounts=0
=== SURGICAL-FIX (verify-gemini-s6) ===
5) Explicit directory WITH trailing slash (/home/user/QubesIncoming/backup#restore/tmp1/):
   trailing_slash: rc=0 err=[] file=yes mounts=0
6) Explicit directory '.' from cwd (/home/user/QubesIncoming/backup#restore/tmp2):
   dot_arg: rc=0 err=[] file=yes mounts=0
```

**Surgical fix diff on top of `lane-s6/patches/qubes-core-agent-linux-main.patch`** (full replacement patch exported to `/srv/qubes-lab/runs/saturation-20261204/verify-gemini-s6/patches/qubes-core-agent-linux-main.patch`):
```diff
diff --git a/qubes-rpc/qfile-unpacker.c b/qubes-rpc/qfile-unpacker.c
index 11b79e5a..3b671f0b 100644
--- a/qubes-rpc/qfile-unpacker.c
+++ b/qubes-rpc/qfile-unpacker.c
@@ -232,6 +232,8 @@ int main(int argc, char ** argv)
     int incoming_dir_fd = -1;
     int incoming_dir_parent_fd = -1;
     bool free_incoming_dirs = false;
+    char *incoming_dir_copy = NULL;
+    char *resolved_cwd = NULL;
     const char *incoming_dir_name = NULL;
     struct stat st_dir;
 
@@ -264,11 +266,15 @@ int main(int argc, char ** argv)
         if (incoming_dir_fd < 0)
             gui_fatal("Failed to open directory %s", incoming_dir);
     } else {
-        const char *slash = strrchr(incoming_dir, '/');
-        incoming_dir_name = slash ? slash + 1 : incoming_dir;
-        if (!is_valid_remote_domain(incoming_dir_name))
+        incoming_dir_copy = strdup(incoming_dir);
+        if (!incoming_dir_copy)
+            gui_fatal("Error allocating memory");
+        size_t dir_len = strlen(incoming_dir_copy);
+        while (dir_len > 1 && incoming_dir_copy[dir_len - 1] == '/')
+            incoming_dir_copy[--dir_len] = '\0';
+        if (incoming_dir_copy[0] == '\0' || strcmp(incoming_dir_copy, "/") == 0)
             gui_fatal("Invalid incoming directory %s", incoming_dir);
-        incoming_dir_fd = open(incoming_dir,
+        incoming_dir_fd = open(incoming_dir_copy,
                                O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
         if (incoming_dir_fd < 0)
             gui_fatal("Failed to open directory %s", incoming_dir);
@@ -286,6 +292,22 @@ int main(int argc, char ** argv)
     if (fchdir(incoming_dir_fd))
         gui_fatal("Error chdir to %s", incoming_dir);
 
+    if (incoming_dir_name == NULL) {
+        const char *slash = strrchr(incoming_dir_copy, '/');
+        const char *base = slash ? slash + 1 : incoming_dir_copy;
+        if (is_valid_remote_domain(base)) {
+            incoming_dir_name = base;
+        } else {
+            resolved_cwd = getcwd(NULL, 0);
+            if (!resolved_cwd || strcmp(resolved_cwd, "/") == 0)
+                gui_fatal("Invalid incoming directory %s", incoming_dir);
+            slash = strrchr(resolved_cwd, '/');
+            incoming_dir_name = slash ? slash + 1 : resolved_cwd;
+            if (!is_valid_remote_domain(incoming_dir_name))
+                gui_fatal("Invalid incoming directory %s", incoming_dir);
+        }
+    }
+
     if (flock(incoming_dir_fd, LOCK_EX | LOCK_NB) == 0) {
         if (!is_mounted_same_dev(incoming_dir_parent_fd, incoming_dir_name, uid, caller_uid)) {
             if (mount(".", ".", NULL, MS_BIND | MS_NODEV | MS_NOEXEC | MS_NOSUID, NULL) < 0)
@@ -321,6 +343,18 @@ int main(int argc, char ** argv)
         }
     }
 
+    {
+        int mounted_fd = openat(incoming_dir_parent_fd, incoming_dir_name,
+                                O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
+        if (mounted_fd < 0)
+            gui_fatal("Failed to open mounted directory %s", incoming_dir);
+        if (fchdir(mounted_fd) < 0) {
+            close(mounted_fd);
+            gui_fatal("Error chdir to mounted %s", incoming_dir);
+        }
+        close(mounted_fd);
+    }
+
     /* parse the input in unprivileged child process, parent will hold root
      * access to unmount incoming dir */
     switch (pid=fork()) {
@@ -366,6 +400,8 @@ int main(int argc, char ** argv)
 
     close(incoming_dir_fd);
     close(incoming_dir_parent_fd);
+    free(incoming_dir_copy);
+    free(resolved_cwd);
     if (free_incoming_dirs) {
         free(incoming_dir);
         free(incoming_dir_root);
```

### 2.2 `S6-05` — `qubes-core-qubesdb` (`client/qdb-client.c`) — **SURGICAL FIX (`main` & `r43`) / DOWNGRADE CLAIM**

1. **Errno bug (`client/qdb-client.c:278`):** `qdb_open()` sets `errno = EINVAL;` when `malloc(sizeof(*h))` returns `NULL`, overwriting POSIX `ENOMEM` (whereas `strdup(vmname)` failure three lines below preserves `ENOMEM`).
2. **Incomplete `r43` leak cleanup (`client/qdb-client.c:604,630,644,656,668`):** `qubes-core-qubesdb-r43.patch` backported `free_multiread_entries(ret, count)` to 3 error paths in `qdb_multiread()` while leaving `free(ret)` (leaking `2 * count` strings) on the other 5 error paths in the same function.
3. **Claim accuracy:** `qubesdb-daemon` already rejects `hdr.data_len > QDB_MAX_DATA` (`3072`) in `sanitize_hdr()`; update `lane-s6/findings.md` to match the `16:43` commit message framing (`hdr.data_len + 1` check in `libqubesdb` is defensive protocol hygiene, while `qubesdb-cmd -r -e` `argv` NUL overwrite and Python stale-`ENOENT` masking are real local bugs).

**Surgical fix diffs** (full replacement patches exported to `/srv/qubes-lab/runs/saturation-20261204/verify-gemini-s6/patches/qubes-core-qubesdb-{main,r43}.patch`, verified under `-Wall -Wextra -Werror -fsanitize=address,undefined` + Python C extension build in `logs/s6-05-qubesdb-surgical.log`):
```diff
--- a/client/qdb-client.c
+++ b/client/qdb-client.c
@@ -275,10 +275,8 @@ qdb_handle_t qdb_open(char *vmname) {
     struct qdb_handle *h;
 
     h = malloc(sizeof(*h));
-    if (!h) {
-        errno = EINVAL;
+    if (!h)
         return NULL;
-    }
```
*(Plus replacing the 5 remaining `free(ret);` calls in `qdb_multiread()` on `release4.3` with `free_multiread_entries(ret, count);` — see `s6-05/surgical-fix-r43-on-top-of-s6.diff`.)*

### 2.3 Required Sync Edits to `lane-s6/findings.md`

Because 9 patches in `lane-s6/patches/` were updated at `16:43` while `lane-s6/findings.md` remains at its `15:09` text, `lane-s6/findings.md` currently contradicts both upstream reality and its own patches in four places:
1. **Move all 5 Part I items (`S6-09`, `S6-03`, `S6-02`, `S6-07a`, `S6-15`) out of QSB / QSB-Adjacent into Non-QSB (`02-outside-threat-model-worth-fixing`)** for the reasons documented in the Executive Verdict Table.
2. **`S6-07a` (`gptfixer`):** Remove the false claim that `gptfixer` runs in `dom0`/storage VMs on untrusted guest disk images; state accurately that `/usr/sbin/gptfix` is packaged only in VM-side `qubes-kernel-vm-support` and runs in the guest's own initramfs on `/dev/xvda`.
3. **`S6-07b` (`meminfo-writer`):** Remove the false claim that swapless Linux VMs segfault `meminfo-writer` (`fs/proc/meminfo.c` always prints `SwapTotal`/`SwapFree` before `HugePages_*`), matching the `16:43` commit message.
4. **`S6-04` (`qrexec` Python CLI) & `S6-05` (`qubesdb`):** Update `S6-04` to describe only the `qrexec-policy-exec --path` `AttributeError` fix (dropping the refuted `KeyError: 'guivm'` and `uuid:` `relayvm` claims already removed from the `16:43` patch), and update `S6-05` to note that `qubesdb-daemon` already enforces `QDB_MAX_DATA = 3072`.

---

## 3. `git am --whitespace=error` Stacking Verification Across All 21 Patches

Verified in `/srv/qubes-lab/runs/saturation-20261204/verify-gemini-s6/check_stacking.sh` (`logs/stacking.log`) against fresh clones of `/srv/qubes-lab/repos/*` with `git am --whitespace=error` and `git diff --check` (`diffcheck=0` on every branch), plus `dash -n` / `bash -n` across all 18 touched shell scripts (`logs/shell-syntax.log`):

| # | Repository | Branch | Upstream Base | Verified Baseline Stack Applied Before S6 | `git am --whitespace=error` |
|---|---|---|---|---|---|
| 1 | `qubes-core-agent-linux` | `main` | `573c5c057134` | `qubes-core-agent-linux.patch` (13 commits incl. `firewall-leaks`) **and** standalone `qubes-core-agent-linux-firewall-leaks.patch` + `11320` + `11321` + `h12-04` | **PASS** (both `lane-s6` & surgical replacement, `diffcheck=0`) |
| 2 | `qubes-core-agent-linux` | `release4.3` | `e1cf5585c031` | Both (`11320` + `11321` + `h12-04`) **and** (`qubes-core-agent-linux-firewall-leaks.patch` + `11320` + `11321` + `h12-04`) | **PASS** (`diffcheck=0`) |
| 3 | `qubes-core-qrexec` | `main` | `662cbf08f743` | `11331a-qubes-core-qrexec-daemon-safety-main.patch` + `h02-qubes-core-qrexec-policy-main.patch` | **PASS** (`diffcheck=0`) |
| 4 | `qubes-core-qrexec` | `release4.3` | `205db68abd6d` | `11331a-qubes-core-qrexec-daemon-safety-r43.patch` + `h02-qubes-core-qrexec-policy-r43.patch` | **PASS** (`diffcheck=0`) |
| 5 | `qubes-core-qubesdb` | `main` | `0e21ba358084` | `11322-01-qubes-core-qubesdb-wextra-clean-main.patch` + `11322-02-qubes-core-qubesdb-zero-hdr-main.patch` *(supersedes legacy `tracker/patches/qubes-core-qubesdb.patch`)* | **PASS** (both `lane-s6` & surgical replacement, `diffcheck=0`) |
| 6 | `qubes-core-qubesdb` | `release4.3` | `aeb3c8d84866` | `11322-01-qubes-core-qubesdb-wextra-clean-r43.patch` + `11322-02-qubes-core-qubesdb-zero-hdr-r43.patch` | **PASS** (both `lane-s6` & surgical replacement, `diffcheck=0`) |
| 7 | `qubes-core-vchan-xen` | `main` | `6a629c8bd911` | `11327b-qubes-core-vchan-xen-init-cleanup-main.patch` | **PASS** (`diffcheck=0`) |
| 8 | `qubes-core-vchan-xen` | `release4.3` | `a1337c282ffe` | `11327b-qubes-core-vchan-xen-init-cleanup-r43.patch` | **PASS** (`diffcheck=0`) |
| 9 | `qubes-linux-utils` | `main` | `a760ba7cd959` | `qubes-linux-utils.patch` + `frontiers/qubes-linux-utils-imgconverter-main.patch` | **PASS** (`diffcheck=0`) |
| 10 | `qubes-linux-utils` | `release4.3` | `2c79ddbf9d9f` | `frontiers/qubes-linux-utils-imgconverter-r43.patch` | **PASS** (`diffcheck=0`) |
| 11 | `qubes-app-linux-usb-proxy` | `main` | `e15ab90f9afb` | `qubes-app-linux-usb-proxy.patch` | **PASS** (`diffcheck=0`) |
| 12 | `qubes-app-linux-usb-proxy` | `release4.3` | `207cf66afac1` | *(upstream `release4.3`)* | **PASS** (`diffcheck=0`) |
| 13 | `qubes-app-yubikey` | `main` | `da8f9e368261` | *(upstream `main`)* | **PASS** (`diffcheck=0`) |
| 14 | `qubes-app-shutdown-idle` | `main` | `5d99d3b3bfd9` | *(upstream `main`)* | **PASS** (`diffcheck=0`) |
| 15 | `qubes-app-linux-snapd-helper` | `main` | `98932848c9be` | *(upstream `main`)* | **PASS** (`diffcheck=0`) |
| 16 | `qubes-app-linux-split-gpg` | `main` | `fc30cff92b74` | `qubes-app-linux-split-gpg.patch` | **PASS** (`diffcheck=0`) |
| 17 | `qubes-app-linux-split-gpg2` | `main` | `506ed5d5d17d` | `qubes-app-linux-split-gpg2.patch` | **PASS** (`diffcheck=0`) |
| 18 | `qubes-app-linux-split-ssh` | `main` | `b7082e9c22cf` | `frontiers/qubes-app-linux-split-ssh-main.patch` | **PASS** (`diffcheck=0`) |
| 19 | `qubes-app-u2f` | `main` | `c3e581b080c4` | `h07-qubes-app-u2f-ctap-main.patch` *(supersedes legacy `tracker/patches/qubes-app-u2f.patch`)* | **PASS** (`diffcheck=0`) |
| 20 | `qubes-app-linux-pdf-converter` | `main` | `655ef2e736b4` | `frontiers/qubes-app-linux-pdf-converter-main.patch` | **PASS** (`diffcheck=0`) |
| 21 | `qubes-app-linux-img-converter` | `main` | `a2a93245a43c` | *(upstream `main`)* | **PASS** (`diffcheck=0`) |
