# Security Audit Findings: Q44-G-0150

## LEAD Q44-G-0150-01 | qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:232 | Cross-qube concurrent filecopy detached-mount race bypasses QSB-014 bind mount, leaks outside-chroot FD, and drops bind-mount security flags

- **Trust boundary:** `untrusted peer qube -> target AppVM / VaultVM` (via `qubes.Filecopy` / `qubes.Filecopy+allow-all-names`, default policy `qubes.Filecopy * @anyvm @anyvm ask` in `qubes-core-admin/qubes-rpc-policy/90-default.policy:31`).
- **Call chain:**
  1. Untrusted source qube invokes `qubes.Filecopy` (or `qubes.Filecopy+allow-all-names`) on the target VM -> `qubes-core-agent-linux/qubes-rpc/qubes.Filecopy:11` (`exec /usr/lib/qubes/qfile-unpacker $arg`).
  2. `qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:119` (`main`) resolves `incoming_dir_abs_path` (`224`), `chdir(incoming_dir)` (`229`), opens `incoming_dir_fd` (`232`) and `incoming_dir_parent_fd = openat(incoming_dir_fd, "..", O_RDONLY)` (`237`) **before** acquiring `flock()` (`242`/`257`), then calls `is_mounted(incoming_dir_abs_path, incoming_dir_parent_fd)` (`103-117`, called at `243, 260, 267, 315`), `mount()` (`247, 271`), `fork()` (`283`), `chroot(".")` (`297`), `do_unpack_ext(flags)` (`304`), and `umount2(incoming_dir_abs_path, MNT_DETACH)` (`316`).
- **Attacker control, vulnerable code, and failure mode:**
  During overlapping or back-to-back `qubes.Filecopy` transfers from the same source qube, the attacker controls the exact timing of when Transfer A finishes (by sending the end-of-transfer header or closing the stream) while Transfer B starts.
  ```c
  // qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:103-117
  bool is_mounted(const char *abs_path, int parent_fd)
  {
      struct statx stx_self, stx_parent;

      if (statx(AT_FDCWD, abs_path, 0, STATX_MNT_ID, &stx_self))
        gui_fatal("statx for directory failed");

      if (statx(parent_fd, "", AT_EMPTY_PATH, STATX_MNT_ID, &stx_parent))
        gui_fatal("statx for parent directory failed");

      if (!(stx_self.stx_mask & STATX_MNT_ID))
          gui_fatal("STATX_MNT_ID not populated, kernel may not support it");

      return (stx_self.stx_mnt_id != stx_parent.stx_mnt_id);
  }
  ```
  ```c
  // qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:229-251
      if (chdir(incoming_dir))
          gui_fatal("Error chdir to %s", incoming_dir);

      int incoming_dir_fd = open(incoming_dir_abs_path, O_RDONLY);

      if (incoming_dir_fd < 0)
          gui_fatal("Failed to open directory %s", incoming_dir);

      int incoming_dir_parent_fd = openat(incoming_dir_fd, "..", O_RDONLY);

      if (incoming_dir_parent_fd < 0)
          gui_fatal("Failed to open parent directory");

      if (flock(incoming_dir_fd, LOCK_EX | LOCK_NB) == 0) {
        if (is_mounted(incoming_dir_abs_path, incoming_dir_parent_fd)) {
            if (flock(incoming_dir_fd, LOCK_SH) < 0)
              gui_fatal("Failed to downgrade lock on directory %s", incoming_dir);
        } else {
            if (mount(incoming_dir_abs_path, incoming_dir_abs_path, NULL,MS_BIND | MS_NODEV | MS_NOEXEC | MS_NOSUID, NULL) < 0)
              gui_fatal("Failed to mount a directory %s", incoming_dir);
  ```
  ```c
  // qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:283-305
      switch (pid=fork()) {
          case -1:
              gui_fatal("Failed to create new process");
          case 0:
              if (asprintf(&procdir_path, "/proc/%d/fd", getpid()) < 0) {
                  gui_fatal("Error allocating memory");
              }
              procfs_fd = open(procdir_path, O_DIRECTORY | O_RDONLY | O_NOCTTY | O_CLOEXEC);
              if (procfs_fd < 0)
                  perror("Failed to open /proc");
              else
                  set_procfs_fd(procfs_fd);
              free(procdir_path);

              if (chroot("."))
                  gui_fatal("Error chroot to %s", incoming_dir);
              if (setuid(uid) < 0) {
                  /* no kdialog inside chroot */
                  perror("setuid");
                  exit(1);
              }
              return do_unpack_ext(flags);
      }
  ```
  Four compounding defects occur in this sequence:
  1. **Detached-mount `openat("..")` race bypasses QSB-014 bind mount:** Because lines 232 and 237 execute before `flock()`, Transfer B can open `incoming_dir_fd` on Transfer A's active bind mount (`M_bind`), and Transfer A can then call `flock(LOCK_UN)` (311), acquire `LOCK_EX | LOCK_NB` (314, succeeding because Transfer B has not locked yet), and call `umount2(incoming_dir_abs_path, MNT_DETACH)` (316) before Transfer B reaches line 237. On Linux, `openat(incoming_dir_fd, "..", O_RDONLY)` from the root of a detached mount cannot traverse above `M_bind` and returns an FD still on `M_bind` (`mnt_id = M_bind`). When Transfer B acquires `LOCK_EX` (242) and calls `is_mounted()` (243), `statx(AT_FDCWD, abs_path, ...)` sees the unmounted underlying filesystem (`M_rw`), while `statx(incoming_dir_parent_fd, "", AT_EMPTY_PATH, ...)` sees `M_bind`. Because `M_rw != M_bind`, `is_mounted()` returns a false-positive `true`. Transfer B skips `mount()`, runs `do_unpack_ext()` while `~/QubesIncoming/<remote_domain>` is **not bind-mounted** (so `rename()` by the victim user out of `QubesIncoming/<vm>` succeeds on the same mount instead of failing with `EXDEV`, breaking the QSB-014 protection), and then fails at exit (`316-317`) with `umount2` returning `EINVAL` (`Cannot umount incoming directory`).
  2. **Outside-chroot directory FD leaked into chrooted child:** The forked child (`286-305`) never closes `incoming_dir_parent_fd` (open FD to `~/QubesIncoming`, outside the chroot) or `incoming_dir_fd` before `chroot(".")` and `do_unpack_ext()`. Any compromise or FD confusion in the unpacker can escape `chroot(".")` directly via `openat(incoming_dir_parent_fd, "../...", ...)` or `fchdir(incoming_dir_parent_fd)` without `CAP_SYS_CHROOT`.
  3. **`chroot(".")` anchored underneath the bind mount:** `chdir(incoming_dir)` (`229`) runs before `mount()` (`247`/`271`), so the child's `chroot(".")` (`297`) anchors to the underlying `/rw` mount rather than the new bind mount.
  4. **`MS_NODEV | MS_NOEXEC | MS_NOSUID` silently ignored on initial `MS_BIND`:** On Linux, `mount(src, dst, NULL, MS_BIND | MS_NODEV | MS_NOEXEC | MS_NOSUID, NULL)` (`247`, `271`) ignores `MS_NODEV`, `MS_NOEXEC`, and `MS_NOSUID` unless followed by a separate `mount(..., MS_BIND | MS_REMOUNT | MS_NODEV | MS_NOEXEC | MS_NOSUID, NULL)` call.
- **Preconditions and unverified assumptions:**
  - Under Qubes OS defaults (`qubes.Filecopy * @anyvm @anyvm ask`), the user must approve two overlapping/back-to-back file transfers from the attacking qube (or have an `allow` policy between the two qubes) to trigger the concurrent detached-mount race.
  - Modern `unpack.c` (`qubes_pure_validate_file_name_v2` and `opendir_safe`) rejects `..` path components, which narrows the original QSB-014 `../../..` escape path, but an unmounted `~/QubesIncoming/<vm>` still permits atomic `rename()` of an active subdirectory out of `QubesIncoming` into a trusted directory while `qfile-unpacker` continues writing into it through an open `safe_dirfd`, and causes Transfer B to abort with `EINVAL` on unmount.
  - The leaked `incoming_dir_parent_fd`, `chdir`-before-`mount`, and ignored `MS_NODEV|MS_NOEXEC|MS_NOSUID` flags occur unconditionally on every default `qubes.Filecopy` transfer on `r44`.
- **Decisive verification observation:**
  - Start Transfer A (`qubes.Filecopy`) from source to target and pause Transfer B right between `open(incoming_dir_abs_path)` (line 232) and `openat(incoming_dir_fd, "..")` (line 237); finish Transfer A so `umount2(..., MNT_DETACH)` runs; resume Transfer B and observe: (1) `is_mounted()` returns `true` even though `/proc/self/mountinfo` shows no bind mount on `~/QubesIncoming/<vm>`, (2) `rename()` of a subdirectory out of `~/QubesIncoming/<vm>` succeeds instead of returning `EXDEV`, and (3) Transfer B exits with `Cannot umount incoming directory (error type: Invalid argument)`.
  - Separately inspect `/proc/<child_pid>/fd` while `do_unpack_ext` runs to confirm an open directory FD pointing to `~/QubesIncoming` (outside the chroot), and inspect `/proc/self/mountinfo` on a normal transfer to confirm `noexec,nosuid,nodev` are absent from the bind mount.
- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
    - `QSB-014` (2015) originally introduced the bind mount; this is a regression in `r44`'s concurrent-transfer rewrite.
    - `ADV:41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-qfile-unpacker-qrexec-and-u2f` (`S6-01`, tracker patch `patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-core-agent-linux-main.patch`, **not yet merged upstream in `r44`**) already reported the leaked parent FDs and `chdir`-before-`mount`.
    - **New (not in `history.tsv` or `ref/tracker`):** the concurrent cross-qube detached-mount `openat("..")` QSB-014 bypass race (note even `S6-01`'s explicit-`incoming_dir` `else` branch still opens `incoming_dir_fd` and `openat("..")` before `flock()`) and the single-call `MS_BIND` silently dropping `MS_NODEV|MS_NOEXEC|MS_NOSUID`.
- **r43 comparison:**
  - `r43` (`qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c`, 243 lines) does **not** have `is_mounted`, `flock`, `incoming_dir_fd`, or `incoming_dir_parent_fd`, so the detached-mount `openat("..")` race and leaked outside-chroot FD are **r44-only regressions**.
  - `r43` **does** have `chdir(incoming_dir)` before `mount(".", ".", NULL, MS_BIND | MS_NODEV | MS_NOEXEC | MS_NOSUID, NULL)` (`r43:203-206`), so `chroot(".")` beneath the bind mount and the ignored `MS_NODEV|MS_NOEXEC|MS_NOSUID` flags affect both `r43` and `r44`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:is_mounted` -> top hits `udev-block-add-change:is_attached/is_used`, `qvm-features-request:is_chroot`, `qubes-fs-tree-check.c:process_dirent`, `gptfixer/gpt.c:check_whole_block_device`, `not-script.c:process_blk_dev` (none uses `STATX_MNT_ID` or `mount`/`umount2`).
  - `qubesidx.py similar r44:qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:main` and `qubesidx.py query --tree r44 "mount MS_BIND umount2 chroot flock incoming_dir unpacker"` + repo-wide `rg "MS_BIND|umount2"` -> checked `qubes-linux-utils/qrexec-lib/unpack.c:do_unpack/do_unpack_ext/process_one_file_dir` (no mount/chroot) and `qubes-core-agent-linux/vm-systemd/bind-dirs.sh:bind_dirs` (boot-time root script, no `flock`/`chroot`/SUID). `qfile-unpacker.c` is the sole `MS_BIND`/`umount2` unpacker in `r44`.
- **Confidence:** `high` — every step follows deterministic Linux kernel VFS/mount semantics directly visible in `qfile-unpacker.c:103-117, 229-320`.

---

## LEAD Q44-G-0150-02 | qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:247 | SUID-root qfile-unpacker enables zero-race arbitrary mountpoint unmount and TOCTOU symlink-swap arbitrary bind-mount

- **Trust boundary:** `unprivileged local user -> root inside a VM` (note: default Qubes templates install `qubes-core-agent-passwordless-root`, so this is outside the default QSB threat model, but it breaks root/user isolation on any Qubes VM where passwordless-root is removed or a confined service user runs; `qfile-unpacker` explicitly treats SUID root separation as a security boundary — see `prepare_creds_return_dir:33`, `selinux/qubes-qfile-unpacker.te`, and `debian/changelog:807`).
- **Call chain:**
  1. Unprivileged local user directly executes `/usr/bin/qfile-unpacker` (installed `-m 4755` SUID-root and explicitly unconfined by SELinux, `qubes-rpc/Makefile:70-72`, `rpm_spec/core-agent.spec.in:1043`) or `/usr/lib/qubes/qfile-unpacker` (`-m 4755`, unconfined on Debian/Arch/non-enforcing templates) passing their own UID and an arbitrary `incoming_dir` (`qfile-unpacker <uid> <incoming_dir>`) or setting `QREXEC_REMOTE_DOMAIN=../../../<mountpoint>`.
  2. `qfile-unpacker.c:main` parses `uid`/`incoming_dir` (`135-138` or `170-176`) or constructs `incoming_dir` from unvalidated `QREXEC_REMOTE_DOMAIN` (`208-222`), calls `prepare_creds_return_dir(uid, caller_uid)` (`207`) which calls `setfsuid(uid)` while keeping `euid == 0` (`CAP_SYS_ADMIN` remains effective), resolves `incoming_dir_abs_path = realpath(incoming_dir, NULL)` (`224`), calls `is_mounted(incoming_dir_abs_path, incoming_dir_parent_fd)` (`103-117`, `243, 260, 267, 315`), `mount(incoming_dir_abs_path, incoming_dir_abs_path, NULL, MS_BIND | ..., NULL)` (`247, 271`), and `umount2(incoming_dir_abs_path, MNT_DETACH)` (`316`).
- **Attacker control, vulnerable code, and failure mode:**
  The unprivileged caller controls `incoming_dir` (and/or `QREXEC_REMOTE_DOMAIN` and symlink components under any user-writable directory) while `qfile-unpacker` holds `CAP_SYS_ADMIN`:
  ```c
  // qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:208-251
      if (incoming_dir == NULL) {
          remote_domain = getenv("QREXEC_REMOTE_DOMAIN");
          if (!remote_domain) {
              gui_fatal("Cannot get remote domain name");
          }
          ...
          if (asprintf(&incoming_dir, "%s/%s", incoming_dir_root, remote_domain) < 0)
              gui_fatal("Error allocating memory");
          mkdir(incoming_dir, 0700);
      }

      char *incoming_dir_abs_path = realpath(incoming_dir, NULL);
      ...
      if (flock(incoming_dir_fd, LOCK_EX | LOCK_NB) == 0) {
        if (is_mounted(incoming_dir_abs_path, incoming_dir_parent_fd)) {
            if (flock(incoming_dir_fd, LOCK_SH) < 0)
              gui_fatal("Failed to downgrade lock on directory %s", incoming_dir);
        } else {
            if (mount(incoming_dir_abs_path, incoming_dir_abs_path, NULL,MS_BIND | MS_NODEV | MS_NOEXEC | MS_NOSUID, NULL) < 0)
              gui_fatal("Failed to mount a directory %s", incoming_dir);
  ```
  ```c
  // qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:314-319
      if (flock(incoming_dir_fd, LOCK_EX | LOCK_NB) == 0) {
        if (is_mounted(incoming_dir_abs_path, incoming_dir_parent_fd)) {
          if (umount2(incoming_dir_abs_path, MNT_DETACH) < 0)
            gui_fatal("Cannot umount incoming directory");
        }
      }
  ```
  1. **Zero-race arbitrary filesystem unmount (`315-316`):** Passing any world-traversable mountpoint (e.g., `/rw`, `/tmp`, `/proc`, `/sys`, `/sys/fs/selinux`, `/dev/shm`, `/run`, `/dev/pts`, or any `bind-dirs` mountpoint) with empty stdin causes `is_mounted()` to return `true` before mounting (skipping `mount()` at line 243) and `true` after `waitpid()` (line 315), unconditionally executing `umount2(incoming_dir_abs_path, MNT_DETACH)` as root (`CAP_SYS_ADMIN`). `is_mounted` (`103-117`) also follows symlinks (`statx` flags=`0`) and fails to verify `stx_parent.stx_mask & STATX_MNT_ID` (`113`).
  2. **TOCTOU symlink-swap arbitrary bind-mount -> local root (`247, 271`):** Because `mount(incoming_dir_abs_path, incoming_dir_abs_path, NULL, MS_BIND | ..., NULL)` passes a path string under a user-writable directory as both `source` (`dev_name`) and `target` (`dir_name`), Linux `do_mount()` resolves `dir_name` first via `user_path_at(..., LOOKUP_FOLLOW)` and `do_loopback()` resolves `dev_name` second via `kern_path(..., LOOKUP_FOLLOW)`. Swapping a symlink component along `incoming_dir_abs_path` between those two lookups bind-mounts an attacker-owned writable directory onto a world-traversable root-owned directory (e.g., `/etc/pam.d`, `/etc/sudoers.d`, `/etc/cron.d`, `/etc/ld.so.conf.d`), yielding local root privilege escalation (including bypassing SELinux via unconfined `/usr/bin/qfile-unpacker`).
  3. **Unvalidated `QREXEC_REMOTE_DOMAIN` (`209-222`):** When `incoming_dir == NULL`, `QREXEC_REMOTE_DOMAIN` is concatenated directly into `%s/QubesIncoming/%s` without rejecting `/`, `.`, `..`, or empty strings, allowing path traversal out of `~/QubesIncoming` on direct SUID invocations.
- **Preconditions and unverified assumptions:**
  - Requires code execution as an unprivileged local user inside a Linux qube where root/user separation matters (`qubes-core-agent-passwordless-root` uninstalled or restricted). Not remotely triggerable across a VM boundary without local execution in the target VM.
  - The zero-race unmount requires only that the target mountpoint is traversable and readable (`O_RDONLY`) by `caller_uid`. The TOCTOU bind-mount requires winning the race between `user_path_at(dir_name)` and `kern_path(dev_name)` inside `sys_mount()`, which is repeatable without privilege loss on failure.
- **Decisive verification observation:**
  - As an unprivileged user (without `sudo`), invoke `/usr/bin/qfile-unpacker $(id -u) /tmp < /dev/null` (or a dedicated test mountpoint owned by root) and observe `/proc/self/mountinfo` showing the mountpoint detached after `qfile-unpacker` exits.
  - For the TOCTOU bind mount, confirm with a tracer/seccomp or symlink-swap loop on a user-owned directory path that `mount(abs_path, abs_path, NULL, MS_BIND|..., NULL)` resolves `target` and `source` separately and can stack a user directory over a root-owned directory.
- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
    - **Partially reported** in tracker `ADV:41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-qfile-unpacker-qrexec-and-u2f` (`S6-01`, `patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-core-agent-linux-main.patch`, **not yet merged upstream in `r44`**), which addressed cross-device mountpoint unmount, missing ownership/`O_NOFOLLOW` checks, `stx_parent.stx_mask`, and `QREXEC_REMOTE_DOMAIN` validation.
    - **New aspect not documented in `41-MEDIUM`:** the `mount(incoming_dir_abs_path, incoming_dir_abs_path, ...)` two-lookup symlink-swap arbitrary bind-mount LPE mechanism (mitigated in `S6-01`'s patch by switching back to `mount(".", ".", ...)` after `fchdir`).
- **r43 comparison:**
  - `r43` (`qfile-unpacker.c:203-239`) uses `mount(".", ".", ...)` and always stacks and unmounts its own bind mount via `umount2(".", MNT_DETACH)`. Thus both the zero-race pre-existing mountpoint unmount and the `mount(abs_path, abs_path)` two-lookup symlink-swap are **r44-only regressions**. (`r43` still lacks `QREXEC_REMOTE_DOMAIN` traversal validation and target ownership checks.)
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:main` and `qubesidx.py query --tree r44 "mount MS_BIND umount2 chroot flock incoming_dir unpacker"` + repo-wide `rg "MS_BIND|umount2"` -> checked `qubes-core-agent-linux/vm-systemd/bind-dirs.sh:bind_dirs` (runs once at boot as root, not SUID) and `qubes-linux-utils/qrexec-lib/unpack.c` (no mount/umount syscalls). No other SUID mount/umount binary exists in `r44`.
- **Confidence:** `high` — zero-race `umount2` is directly guaranteed by lines 103-117, 243, and 315-316; `mount(abs_path, abs_path)` two-lookup symlink race is standard Linux `do_mount`/`do_loopback` behavior.

---

## LEAD Q44-G-0150-03 | qubes-core-agent-linux/qubes-rpc/gui-fatal.c:45 | Untrusted receiver filename injects Pango markup (zenity) and Qt RichText HTML (kdialog) into trusted sender error dialog

- **Trust boundary:** `untrusted receiver qube -> trusted sender AppVM / VaultVM` (cross-qube RPC when the user copies or moves files from a trusted qube to an untrusted qube using the GUI file manager context menu `qvm-copy-to-vm.gnome` / `qvm-move-to-vm.gnome` / `qvm-copy-to-vm.kde` / `qvm-move-to-vm.kde`, which sets `PROGRESS_TYPE=gui`).
- **Call chain:**
  1. Trusted sender qube runs `qubes-core-agent-linux/qubes-rpc/qvm-copy-to-vm.gnome:36-38` (`PROGRESS_TYPE=gui /usr/lib/qubes/qrexec-client-vm --filter-escape-chars-stderr -- @default "$service" /usr/lib/qubes/qfile-agent "$@"`).
  2. `qubes-core-agent-linux/qubes-rpc/qfile-agent.c:80` registers `qfile_gui_fatal` via `register_error_handler(qfile_gui_fatal)`.
  3. During transfer (`qfile-agent.c:63`, `notify_progress` -> `wait_for_result`) or at transfer end (`qfile-agent.c:120`, `notify_end_and_wait_for_result` -> `wait_for_result`), `qubes-linux-utils/qrexec-lib/pack.c:65-133` reads peer-controlled `hdr.error_code`, `hdr_ext.last_namelen`, and `last_filename` (up to `MAX_PATH_LENGTH` bytes) from `stdin` (fd 0, connected to the untrusted receiver qube).
  4. `qubes-linux-utils/qrexec-lib/pack.c:55-63` (`sanitize_remote_filename`) replaces only bytes `< ' '` (`0x20`), `> '~'` (`0x7e`), or `'"'` with `'_'`.
  5. `pack.c:105, 111, 114, 121, 131` invokes `call_error_handler(..., last_filename)` -> `gui-fatal.c:63` (`qfile_gui_fatal`) -> `gui-fatal.c:16-52` (`produce_message`) -> `gui-fatal.c:45-46` (`zenity`/`kdialog`).
- **Attacker control, vulnerable code, and failure mode:**
  The untrusted receiver qube controls `hdr.error_code` and `last_filename`, including `<`, `>`, `&`, `'`, `=`, `:`, `/` (note that `sanitize_remote_filename` strips `"` but leaves single quotes `'` intact, and both Pango XML and HTML accept single-quoted attributes).
  ```c
  // qubes-core-agent-linux/qubes-rpc/gui-fatal.c:31-50
      if (progress_type && !strcmp(progress_type, "gui"))
      {
          switch (fork())
          {
          case -1:
              exit(1); // what else
          case 0:
              if (geteuid() == 0) {
                  if (setuid(getuid()) != 0) {
                      perror("setuid failed, not calling zenity/kdialog");
                      exit(1);
                  }
              }
              fix_display();
              execlp("/usr/bin/zenity", "zenity", "--error", "--text", dialog_msg, NULL);
              execlp("/usr/bin/kdialog", "kdialog", "--sorry", dialog_msg, NULL);
              exit(1);
          default:;
          }
      }
  ```
  - **Zenity (line 45, default Xfce/GNOME templates):** `--error --text dialog_msg` omits `--no-markup`, so GTK/Pango parses attacker-controlled markup inside `dialog_msg`. An untrusted receiver can inject styled/oversized spoofed warning text (`<span size='xx-large' foreground='red'>...</span>`) or clickable hyperlinks (`<a href='file:///...'>...</a>` / `<a href='https://...'>...</a>`, handled by `GtkLabel` via `gtk_show_uri` in the trusted sender qube), or break/blank the dialog text with malformed `<`/`&` characters.
  - **KDialog (line 46, KDE templates or when zenity is not installed):** `kdialog --sorry dialog_msg` passes `dialog_msg` unescaped to `KMessageBox`/`QMessageBox`, which auto-detects Qt RichText HTML (`Qt::mightBeRichText`) and renders attacker-controlled HTML formatting, clickable `<a href='...'>` links, and `<img ...>` tags inside the trusted sender qube's dialog.
  - **Minor sibling defect (lines 41, 47):** In the forked child, error exits call `exit(1)` rather than `_exit(1)`, risking duplicate flushing of inherited stdio buffers if both `execlp()` calls fail.
- **Preconditions and unverified assumptions:**
  - Requires the user to initiate a GUI file copy/move (`qvm-copy-to-vm.gnome` / `.kde` via file manager) from a trusted qube to a compromised receiver qube under Qubes OS defaults.
  - Clickable link activation (`<a href='...'>`) requires the user to click the link rendered in the dialog; visual UI spoofing and dialog text suppression occur automatically when the error dialog pops up.
  - Impact is bounded to UI spoofing and user-clicked URI opening inside the sender qube (not silent arbitrary command execution like dom0 QSB-118); exact URI handler behavior in GTK4 zenity 4.x vs GTK3 zenity 3.x and Qt5/Qt6 kdialog should be confirmed during live verification.
- **Decisive verification observation:**
  - From a sender qube running `qvm-copy-to-vm.gnome` (`PROGRESS_TYPE=gui`), copy a file to a peer that responds on stdout with `result_header.error_code = EEXIST` and `last_filename` containing `<span foreground='red'><b>SPOOF</b></span> <a href='https://example.invalid'>link</a>`. Observe that `zenity` (without `--no-markup`) renders styled red bold text and a clickable hyperlink instead of literal markup characters, and when `/usr/bin/zenity` is absent, `kdialog --sorry` renders Qt RichText HTML instead of literal text.
- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/`:
    - Distinct from `QSB-118` (2026), which fixed `system()` shell command injection in dom0 `qfile-dom0-agent.c` and explicitly noted `gui-fatal.c` was unaffected by shell injection without addressing dialog markup injection.
    - **Partially reported** in tracker `ADV:12-LOW` / `patches/qubes-core-agent-linux.patch` (commit 9, **not yet merged upstream** in `r43`/`r44`), which added `--no-markup` to `zenity` at line 45.
    - **New (not in `history.tsv` or `ref/tracker`):** `kdialog --sorry` Qt RichText HTML injection at line 46 (unpatched even in `patches/qubes-core-agent-linux.patch`), plus the single-quoted `<a href='...'>` URI-injection angle surviving `sanitize_remote_filename`'s `"` filter.
- **r43 comparison:**
  - `r43` `qubes-core-agent-linux/qubes-rpc/gui-fatal.c` is **byte-for-byte identical** to `r44`; both `r43` and `r44` contain the exact same vulnerable code.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-agent-linux/qubes-rpc/gui-fatal.c:produce_message` and `qubesidx.py query --tree r44 "zenity kdialog error dialog text message untrusted filename"` + repo-wide `rg "zenity|kdialog"` -> checked:
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:212-233` (`incompatible_protocol_error_message`): passes only dom0-validated `domain_name` and integer protocol versions (no untrusted string).
    - `qubes-gui-daemon/gui-daemon/xside.c:124-151, 154-205, 4465-4489` (`show_message`, `ask_whether_verify_failed`, protocol mismatch): passes only dom0-validated `g->vmname`, internal assertion strings, and integer versions (no untrusted guest string).
    - `qubes-app-linux-split-gpg/qubes.Gpg.service:36` and `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:631-638`: pass only dom0-validated `QREXEC_REMOTE_DOMAIN`/`client_domain`, integer timers, and allowlisted command names (no untrusted filename).
    - `qubes-core-agent-linux/qubes-rpc/qubes.SelectFile` and `qubes.SelectDirectory`: static `--title="Qubes"` only.
  - None of the checked cross-repo variants passes an untrusted peer-controlled filename string to `zenity`/`kdialog`.
- **Confidence:** `high` — complete cross-boundary dataflow verified from peer stdin (`pack.c:wait_for_result`) through `sanitize_remote_filename` to `gui-fatal.c:45-46`.
