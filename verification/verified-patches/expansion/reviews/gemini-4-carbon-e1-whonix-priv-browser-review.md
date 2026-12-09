# Independent Hostile QA & Regression Review — Expansion Lane E1 (Whonix 18 & Kicksecure Privilege-Split, Setup & Browser Stack)

- **Reviewer:** `gemini/gemini-4-carbon` (independent verifier session)
- **Date:** 2026-12-09
- **Reviewed Target (Read-Only):** `/srv/qubes-lab/runs/expansion-20261209/lane-e1-whonix-priv-browser/` (`SUMMARY.md`, `coverage.md`, `patches/*.patch`, `tests/**`, `logs/**`)
- **Isolated Verification Workspace:** `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-e1/` (`replacement-patches/*.patch`, `poc/adversarial-verify.log`)

---

## Executive Summary & Per-Patch Verdict Matrix

All 7 reported issues in `lane-e1-whonix-priv-browser` are **genuine, reproducible intra-VM defects** against live upstream `origin/HEAD`, and **all 7 are properly placed in `02-outside-threat-model-worth-fixing` (`0` QSB)** because none crosses a Xen hypervisor or Qubes inter-VM boundary. None of the 7 findings is refuted or withdrawn.

However, hostile independent syscall tracing (`strace`), Qubes `bind-dirs` upgrade persistence checks, C constructor-order testing, and boundary fuzzing uncovered **concrete technical regressions, TOCTOU windows, or incomplete guards in all 7 patches**, requiring minimal surgical updates (`NEEDS-CHANGE` on all 7, with exact drop-in replacement diffs verified via `git am --whitespace=error`, all 7 original `lane-e1` container/sanitizer suites, and 7 new adversarial regression tests in `poc/adversarial-verify.log`):

| # | Patch (`Base SHA`) | Threat-Model & Claim Audit | Verdict | Defect Found in `lane-e1` Patch & Verified Minimal Fix |
|---:|---|---|---|---|
| 1 | `tor-control-panel.patch` (`1c65cc0f0bb1`) | Valid `MEDIUM` intra-VM (`02` Non-QSB); **default-installed** in `sys-whonix` via `whonix-gateway-general-gui-all` `3:27.3-1` (`Depends: anon-connection-wizard, onioncircuits, tor-control-panel`) | **`NEEDS-CHANGE`** | **Custom-bridge UI regression:** `unicode-show` exits `1` on trailing ASCII spaces (`U+0020`). Once `tcp-write-torrc` enforces `exit 1` on `unicode-show`, valid ASCII custom bridges pasted with a trailing space (or space-only blank line) in `tor_control_panel.py` fail with `"Tor configuration contains potentially malicious Unicode!"`. Strip leading/trailing whitespace on bridge lines in `tor_control_panel.py`, `tcpl_bridge_lines_add_prefix()`, and `tcpl_write_torrc()`. |
| 2 | `setup-wizard-dist.patch` (`4aaa572d68a2`) | Valid `MEDIUM` intra-VM (`02` Non-QSB); default in `sys-whonix` & `anon-whonix`; kernel `S_ISVTX` + `fs.protected_symlinks=1` interaction confirmed | **`NEEDS-CHANGE`** | **Qubes AppVM `bind-dirs` upgrade gap:** `setup-dist` ships `40_setup-dist.conf` (`binds+=( '/var/cache/setup-dist' )`). Existing `sys-whonix` / `anon-whonix` AppVMs already persisted `/rw/bind-dirs/var/cache/setup-dist/status-files` as `0777`, so patching only `postinst` (which runs in the TemplateVM) leaves existing AppVMs at `0777` after reboot. Add `usr/lib/tmpfiles.d/setup-wizard-dist.conf` (`d /var/cache/setup-dist/status-files 1777 root root -`, executed after `qubes-bind-dirs.service`) and explicit `chown --no-dereference root:root` + `chmod 1777` in `postinst`. |
| 3 | `tb-starter.patch` (`407b1334d558`) | Valid `LOW-MEDIUM` intra-VM (`02` Non-QSB); default in `anon-whonix` | **`NEEDS-CHANGE`** | **1. `libmount` TOCTOU (`strace`-proven):** `/usr/bin/mount` calls `readlink("/proc/<pid>/fd/<fd>") -> "/home/user/.tb"` in userspace and passes the raw path string `"/home/user/.tb"` (not the pinned fd) to `open_tree(AT_FDCWD, "/home/user/.tb", ...)` without `AT_SYMLINK_NOFOLLOW`, reopening a TOCTOU race under user-owned `/home/user` and clearing `MOUNT_ATTR_RDONLY`. Replace `/usr/bin/mount` with `ctypes` `open_tree` + `mount_setattr` + `move_mount` using `AT_EMPTY_PATH` / `MOVE_MOUNT_T_EMPTY_PATH` and `/proc/self/fdinfo` `mnt_id` comparison.<br>**2. Stacked-mount `check_noexec_do()` bug:** `findmnt ... | head -n1` inspects the oldest overmounted mount instead of the active topmost mount (`tail -n1`), aborting Tor Browser (`exit 5`) when an `exec` mount sits above a `noexec` mount. |
| 4 | `tb-updater.patch` (`8616b1fbbd6e`) | Valid `LOW-MEDIUM` intra-VM sandbox boundary (`02` Non-QSB); default in `anon-whonix` | **`NEEDS-CHANGE`** | **1. Root arbitrary `umount` via `wl_sock` symlink:** Patch guarded `setfacl` with `[ ! -L "${wl_sock}" ]` but missed `mountpoint -- "${wl_sock}" && ! umount -- "${wl_sock}"` in `cleanup()` and Wayland setup; planting `/run/user/<tb-updater>/wayland-0 -> /victim/mnt` makes root unmount arbitrary non-busy mountpoints. Fix with `mountpoint --nofollow` + `umount2(wl_sock, UMOUNT_NOFOLLOW)` (`UMOUNT_NOFOLLOW=8`).<br>**2. Pre-upgrade `tb-updater`-owned `resume-stash` migration & recursive `chown`:** Migrate `resume-stash` to `0755 root:root` via `tmpfiles.d` and at `sandbox_update_torbrowser()` startup before `setpriv-tb-updater` runs, remove non-directory entries at `tb_updater_stash`, and drop `--recursive` from root's `chown` on `tb_updater_stash`. |
| 5 | `open-link-confirmation.patch` (`064fb33cfbbf`) | Valid `LOW-MEDIUM` intra-VM UI confirmation bypass (`02` Non-QSB); default in `sys-whonix` & `anon-whonix` *(minor commit-msg note: on Kicksecure pre-fix, `>=128` leading newlines — not spaces — skipped confirmation)* | **`NEEDS-CHANGE`** | **Multi-argument / fragment `<` markup-eating URL spoof:** Passing `'https://www.whonix.org#<x' 'https://evil.example/hidden'` (47 chars `<= 128`) causes `sanitize-string`'s `HTMLParser` (`strip_markup`) to eat everything from `<x` onward, displaying only `https://www.whonix.org#` with zero warning while forwarding both URLs to the browser on confirmation. Neutralize `<` and `>` to `_` in `input_object_for_display` before `sanitize-string`. |
| 6 | `bindp.patch` (`138e5d848a08`) | Valid `LOW` intra-VM memory-safety / sanitizer fix (`02` Non-QSB); default in `sys-whonix` & `anon-whonix`; narrowed `BIND_PORT`-only `connect()` Linux note verified accurate | **`NEEDS-CHANGE`** | **`DT_NEEDED` early-constructor bypass & unsynchronized init:** In glibc (`elf/dl-init.c`), `DT_NEEDED` library constructors run *before* `LD_PRELOAD` `bindp_init()`. Calling `bind()`/`connect()` from a `DT_NEEDED` constructor ran `resolve_symbols()` (also unsynchronized across threads) without parsing `BIND_ADDR`/`BIND_PORT`, silently binding `0.0.0.0` instead of `BIND_ADDR=127.0.0.1`. Consolidate symbol resolution and env parsing under `pthread_once(&bindp_once, bindp_init_once)` (preserving `errno`) called from `bindp_init()`, `bind()`, and `connect()`. |
| 7 | `msgcollector.patch` (`1bce9db1eaca`) | Valid `LOW` intra-VM defense-in-depth (`02` Non-QSB); default in `sys-whonix` & `anon-whonix`; all callers across all 204 repos and `SafeTextBrowser` verified | **`NEEDS-CHANGE`** | **Missed `${progressbaridx}` validation in `collector()` `--progressbartitlex`:** Line 579 wrote `> "${msgcollector_run_dir}/${identifier}_${progressbaridx}_progressbartitlex"` before lines 663/694 validated `progressbaridx`, allowing `--identifier a --progressbaridx 'sub/../../escaped' --progressbartitlex 'TRAVERSED'` to write outside `msgcollector_run_dir` (when `a_sub` exists) or trigger the `ERR` crash banner. Add `msgcollector_check "${progressbaridx}"` inside the `--progressbartitlex` block. |

---

## Detailed Per-Patch Technical Findings, Verification Evidence & Exact Replacement Diffs

---

### 1. `tor-control-panel.patch` — Verdict: `NEEDS-CHANGE`

#### A. Claim, Default-Install & Upstream Interaction Verification
1. **Default Installation in Qubes-Whonix 18 (`whonix-installed-pkgs.tsv`):**
   - Confirmed **installed by default in `sys-whonix`** (not opt-in). In `/srv/qubes-lab/runs/expansion-20261209/whonix-installed-pkgs.tsv`, `whonix-gateway-general-gui-all` (`anon-meta-packages` `3:27.3-1`) is installed under `SYS-WHONIX`, and `/srv/qubes-lab/repos/anon-meta-packages/debian/control` declares hard `Depends: anon-connection-wizard, onioncircuits, tor-control-panel, ${misc:Depends}` (and `anon-connection-wizard` `debian/control` also declares `Depends: tor-control-panel (>= 1:8.4-1)`).
   - `tor-control-panel` does not appear as its own line in `whonix-installed-pkgs.tsv` solely because that TSV was filtered by `Maintainer` (`Patrick Schleizer` / `Qubes`), whereas `tor-control-panel/debian/control` has `Maintainer: troubadour <trobador@riseup.net>`.
2. **`unicode-show` CLI Contract (`/srv/qubes-lab/repos/helper-scripts`):**
   - Verified against `/srv/qubes-lab/repos/helper-scripts/usr/lib/python3/dist-packages/unicode_show/unicode_show.py` (lines 285–315) and `man/unicode-show.1.ronn` (*"This tool takes no options. Any arguments are treated as file paths."*). Invoking `unicode-show -- "${torrc_temp_file_path}"` attempted to open a literal file named `'--'` and always failed with exit status `2`. Removing `--` and adding `exit 1` in `tcp-write-torrc` is required and verified.
3. **Pluggable Transport Round-Trip Matrix (`tcpl_write_torrc()` + `tcpl_parse_torrc()`):**
   - Upstream `tor-control-panel` `1:8.9-1` (`1c65cc0f0bb1`) defines `tcpl_bridge_type_list = ["None", "obfs4", "snowflake", "meek_lite", "Custom bridges"]` and `tcpl_bridge_transport_dict = {"obfs4": "exec /usr/bin/obfs4proxy", "snowflake": "exec /usr/bin/snowflake-client", "meek_lite": "exec /usr/bin/obfs4proxy"}` (matching `bridges_default`; `webtunnel` and untransported vanilla bridges are already rejected by upstream `tor_control_panel.py` line 1305 and `tcpl_write_torrc()` line 666 `assert bridge_type in tcpl_bridge_transport_dict`).
   - Tested all 7 `obfs4`, 2 `snowflake`, and 1 `meek_lite` default bridge lines, mixed custom multi-transport configurations, `UseBridges 0`, and `HTTP / HTTPS`, `SOCKS4`, and `SOCKS5` (including IPv6 `[2001:db8::1]:1080` and colon-containing HTTP proxy passwords) end-to-end through `leaprun tcp-write-torrc` + `tcpl_parse_torrc()`.

#### B. Regression Found in `lane-e1` Patch
- In `helper-scripts`'s `unicode_show.py` (lines 220–231), **any trailing ASCII space (`0x20`) or tab (`0x09`) before `
`** causes `unicode-show` to report `[U+0020]` and exit `1`.
- In `tor_control_panel.py` (lines 1142–1149), custom bridges pasted into `self.custom_bridges_text_edit` are split via `.toPlainText().split("\n")` and filtered only with `[x for x in bridge_line_list if x != ""]` — **without `.strip()`**, and neither `tcpl_bridge_lines_add_prefix()` nor `tcpl_write_torrc()` strips trailing spaces before writing to `/run/tor-control-panel/tcp-write-torrc.fifo`.
- Pre-fix, `tcp-write-torrc` omitted `exit 1` after `unicode-show`, so custom bridge lines copy-pasted from BridgeDB or email with a trailing space worked. Post-fix (`lane-e1`), `tcpl_write_torrc()` fails with:
  ```text
  lane-e1: FAIL -> Torrc file write failed: ... /usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Tor configuration contains potentially malicious Unicode!
  replacement: PASS (round-trip ok= True )
  ```

#### C. Exact Minimal Replacement Diff (`tor-control-panel` against `1c65cc0f0bb1`)
```diff
diff --git a/usr/lib/python3/dist-packages/tor_control_panel/tor_control_panel.py b/usr/lib/python3/dist-packages/tor_control_panel/tor_control_panel.py
index d19f502..9df3fba 100755
--- a/usr/lib/python3/dist-packages/tor_control_panel/tor_control_panel.py
+++ b/usr/lib/python3/dist-packages/tor_control_panel/tor_control_panel.py
@@ -1142,8 +1142,11 @@ is clicked or when a new log or file is selected.</i>"""
             bridge_line_list = (
                 self.custom_bridges_text_edit.toPlainText().split("\n")
             )
-            ## Remove blank lines.
-            bridge_line_list = [x for x in bridge_line_list if x != ""]
+            ## Strip leading/trailing whitespace and remove blank lines so
+            ## copy-pasted custom bridges do not fail unicode-show trailing-space checks.
+            bridge_line_list = [
+                x.strip() for x in bridge_line_list if x.strip() != ""
+            ]
             sync_config_ui_result, sync_config_ui_msg = (
                 self.sync_config_ui_to_tor_conf_info(bridge_line_list)
             )
diff --git a/usr/lib/python3/dist-packages/tor_control_panel/tor_control_panel_lib.py b/usr/lib/python3/dist-packages/tor_control_panel/tor_control_panel_lib.py
index 9ab9728..9a299b7 100755
--- a/usr/lib/python3/dist-packages/tor_control_panel/tor_control_panel_lib.py
+++ b/usr/lib/python3/dist-packages/tor_control_panel/tor_control_panel_lib.py
@@ -359,16 +359,13 @@ def tcpl_make_tor_conf_info_sane(
 
     out_tor_conf_info: TcplTorConfInfo = copy.deepcopy(tor_conf_info)
 
-    ## If bridges aren't enabled, ignore them.
-    if not out_tor_conf_info.bridges_enabled:
-        out_tor_conf_info.bridge_type_set.clear()
-        out_tor_conf_info.bridge_line_list.clear()
-
     ## Trim leading and trailing whitespace from the bridge line list.
     for idx, bridge_line in enumerate(out_tor_conf_info.bridge_line_list):
         out_tor_conf_info.bridge_line_list[idx] = bridge_line.strip()
 
-    ## Don't allow unrecognized proxy or bridge types.
+    ## Validate bridge types and bridge lines BEFORE clearing disabled bridge
+    ## state, because tcp-validate-torrc relies on tcpl_parse_torrc to reject
+    ## malformed raw torrc files even when UseBridges is 0 or omitted.
     for bridge_type in out_tor_conf_info.bridge_type_set:
         if bridge_type not in tcpl_bridge_type_list[1:-1]:
             return f"Unrecognized bridge type '{bridge_type}' found!"
@@ -401,6 +398,11 @@ def tcpl_make_tor_conf_info_sane(
                 + f"'{bridge_bit_list[1]}' found!"
             )
 
+    ## If bridges aren't enabled, ignore them after validation succeeds.
+    if not out_tor_conf_info.bridges_enabled:
+        out_tor_conf_info.bridge_type_set.clear()
+        out_tor_conf_info.bridge_line_list.clear()
+
     ## Don't allow a SOCKS5 username without a password, or vice-versa. Also
     ## disallow overly long SOCKS5 credentials.
     if proxy_auth_type == "SOCKS5":
@@ -471,11 +473,15 @@ def tcpl_parse_torrc(
     comment_re: re.Pattern[str] = re.compile(r"\s*#")
     torrc_contents: str = torrc_file.read_text(encoding="utf-8")
     for torrc_line in torrc_contents.split("\n"):
+        if any(ord(ch) < 0x20 or ord(ch) == 0x7F for ch in torrc_line):
+            return "Control characters are not permitted in torrc!"
         if comment_re.match(torrc_line):
             continue
         torrc_line = torrc_line.strip()
         if torrc_line == "":
             continue
+        if torrc_line.endswith("\\"):
+            return "Line continuations are not permitted in torrc!"
         ## Not all torrc options can be safely split this way, some of them use
         ## quoted values. However, all the options we care about can be safely
         ## split this way.
@@ -513,12 +519,26 @@ def tcpl_parse_torrc(
                             + f"'{torrc_bit_list[1]}'!"
                         )
             case "ClientTransportPlugin":
-                if not len(torrc_bit_list) > 1:
+                if not len(torrc_bit_list) > 2:
                     return "Insufficient arguments for ClientTransportPlugin!"
-                tor_conf_info.bridge_type_set.add(torrc_bit_list[1])
+                bridge_type: str = torrc_bit_list[1]
+                transport_spec: str = " ".join(torrc_bit_list[2:])
+                if (
+                    bridge_type not in tcpl_bridge_transport_dict
+                    or transport_spec != tcpl_bridge_transport_dict[bridge_type]
+                ):
+                    return (
+                        "Unexpected ClientTransportPlugin configuration "
+                        + f"'{torrc_line}'!"
+                    )
+                tor_conf_info.bridge_type_set.add(bridge_type)
             case "Bridge":
-                if not len(torrc_bit_list) > 1:
+                if not len(torrc_bit_list) > 2:
                     return "Insufficient arguments for Bridge line!"
+                if torrc_bit_list[1] not in tcpl_bridge_transport_dict:
+                    return (
+                        f"Unrecognized bridge type '{torrc_bit_list[1]}' found!"
+                    )
                 tor_conf_info.bridge_line_list.append(torrc_line)
             case "HTTPSProxy" | "Socks4Proxy" | "Socks5Proxy":
                 if not len(torrc_bit_list) == 2:
@@ -641,6 +661,9 @@ UseBridges {"1" if len(tor_conf_info.bridge_line_list) > 0 else "0"}
     client_transport_block: str = ""
     bridge_block: str = ""
     for bridge_line in tor_conf_info.bridge_line_list:
+        bridge_line = bridge_line.strip()
+        if bridge_line == "":
+            continue
         bridge_bit_list: list[str] = bridge_line.split(" ", maxsplit=2)
         bridge_type: str = bridge_bit_list[1]
         assert bridge_type in tcpl_bridge_transport_dict
@@ -772,6 +795,7 @@ def tcpl_bridge_lines_add_prefix(bridge_line_list: list[str]) -> list[str]:
 
     out_line_list: list[str] = []
     for bridge_line in bridge_line_list:
+        bridge_line = bridge_line.strip()
         if bridge_line.startswith("Bridge ") and bridge_line != "":
             raise ValueError(
                 f"Bridge line '{bridge_line}' already starts with a 'Bridge' "
diff --git a/usr/libexec/tor-control-panel/tcp-write-torrc b/usr/libexec/tor-control-panel/tcp-write-torrc
index e0f87c3..e54223d 100755
--- a/usr/libexec/tor-control-panel/tcp-write-torrc
+++ b/usr/libexec/tor-control-panel/tcp-write-torrc
@@ -46,11 +46,13 @@ if ! [ -s "${torrc_temp_file_path}" ]; then
   printf '%s\n' "$0: ERROR: No Tor configuration provided by client!" >&2
   exit 1
 fi
-if ! unicode-show -- "${torrc_temp_file_path}" >/dev/null 2>&1 ; then
+if ! unicode-show "${torrc_temp_file_path}" >/dev/null 2>&1 ; then
   printf '%s\n' "$0: ERROR: Tor configuration contains potentially malicious Unicode!" >&2
+  exit 1
 fi
 if ! validate_output="$(/usr/libexec/tor-control-panel/tcp-validate-torrc "${torrc_temp_file_path}" 2>&1)" ; then
-  printf '%s\n' "$0: ERROR: ${validate_output}"
+  printf '%s\n' "$0: ERROR: ${validate_output}" >&2
+  exit 1
 fi
 
 mv -- "${torrc_temp_file_path}" "${torrc_file_path}"
```

---

### 2. `setup-wizard-dist.patch` — Verdict: `NEEDS-CHANGE`

#### A. Kernel `S_ISVTX` + `fs.protected_symlinks=1` & `fs.protected_regular=2` Verification
- In Linux `fs/namei.c` (`may_follow_link()`), `fs.protected_symlinks=1` (`security-misc` `990-security-misc.conf:323`) blocks symlink traversal only when `(parent->i_mode & (S_ISVTX|S_IWOTH)) == (S_ISVTX|S_IWOTH)` and `parent->i_uid != link->i_uid` and `current_fsuid != link->i_uid`. Because `/var/cache/setup-dist/status-files` was `0777` (missing `S_ISVTX`), root running `leaprun setup-dist-done` (`touch /var/cache/setup-dist/status-files/setup-dist.done`) followed `user`-planted symlinks to create arbitrary empty root-owned files (such as `/etc/systemd/system/<unit>.service`, masking systemd units) and `user` could unlink root-owned `.done` files.
- With mode `1777` (`root:root`), `may_follow_link()` returns `-EACCES` on `user` symlinks, `check_sticky()` blocks `user` from deleting root-owned files, and `setup_wizard_dist.py` (`if not os.path.exists(file_path): file_path.touch(exist_ok=True)`) still works under `security-misc`'s `fs.protected_regular=2`.

#### B. Qubes AppVM `bind-dirs` Upgrade Gap Found in `lane-e1` Patch
- `/srv/qubes-lab/repos/setup-dist/usr/lib/qubes-bind-dirs.d/40_setup-dist.conf` configures `binds+=( '/var/cache/setup-dist' )`.
- Every existing Qubes `sys-whonix`, `anon-whonix`, or `whonix-workstation-18-dvm` AppVM that booted prior to a TemplateVM upgrade already copied `/var/cache/setup-dist/status-files` onto its persistent `/rw/bind-dirs/var/cache/setup-dist/status-files` volume with mode `0777`.
- Because `debian/setup-wizard-dist.postinst` runs only in the TemplateVM during package upgrades, `qubes-bind-dirs.service` bind-mounts the AppVM's old `0777` directory over `/var/cache/setup-dist` on reboot, **leaving existing Qubes AppVMs vulnerable (`0777`)**.
- In `/srv/qubes-lab/repos/qubes-core-agent-linux/vm-systemd/qubes-bind-dirs.service`, `qubes-bind-dirs.service` runs `Before=qubes-gui-agent.service systemd-tmpfiles-setup.service`. Shipping `usr/lib/tmpfiles.d/setup-wizard-dist.conf` (`d /var/cache/setup-dist/status-files 1777 root root -`, automatically installed via `debian/setup-wizard-dist.install`'s `usr/*` wildcard) upgrades persistent AppVM `bind-dirs` from `0777` to `1777` (`root:root`) on every boot while preserving existing `.done` files, and `chown --no-dereference root:root` + `chmod 1777` in `postinst` cleanly normalizes existing directories during in-place upgrades:
  ```text
  lane-e1: mode after systemd-tmpfiles boot pass = 777 (drwxrwxrwx root:root)
  replacement: mode after systemd-tmpfiles boot pass = 1777 (drwxrwxrwt root:root)
  ```

#### C. Exact Minimal Replacement Diff (`setup-wizard-dist` against `4aaa572d68a2`)
```diff
diff --git a/debian/setup-wizard-dist.postinst b/debian/setup-wizard-dist.postinst
index adcb384..a6c8d2d 100755
--- a/debian/setup-wizard-dist.postinst
+++ b/debian/setup-wizard-dist.postinst
@@ -20,8 +20,11 @@ case "$1" in
       true "INFO: Configuring $DPKG_MAINTSCRIPT_PACKAGE..."
 
       mkdir --parents "/var/cache/setup-dist/status-files"
-      chmod g+w "/var/cache/setup-dist/status-files"
-      chmod o+w "/var/cache/setup-dist/status-files"
+      chown --no-dereference root:root "/var/cache/setup-dist/status-files"
+      ## Sticky bit (1777): without it, any account can plant symlinks in this
+      ## world-writable folder that root (setup-dist-done, repository-dist)
+      ## follows, or delete root-owned status files.
+      chmod 1777 "/var/cache/setup-dist/status-files"
 
       true "INFO: End configuring $DPKG_MAINTSCRIPT_PACKAGE."
 
diff --git a/usr/lib/tmpfiles.d/setup-wizard-dist.conf b/usr/lib/tmpfiles.d/setup-wizard-dist.conf
new file mode 100644
index 0000000..d7e58d0
--- /dev/null
+++ b/usr/lib/tmpfiles.d/setup-wizard-dist.conf
@@ -0,0 +1,3 @@
+## Ensure persistent Qubes bind-dirs (/rw/bind-dirs/var/cache/setup-dist/status-files)
+## also upgrade from 0777 to 1777 root:root on boot after qubes-bind-dirs.service.
+d /var/cache/setup-dist/status-files 1777 root root -
```

---

### 3. `tb-starter.patch` — Verdict: `NEEDS-CHANGE`

#### A. Critical Defect 1: `/usr/bin/mount` (`libmount`) `canonicalize_path()` TOCTOU & `MOUNT_ATTR_RDONLY` Clearing
- `lane-e1`'s `remount-exec` traversed `/home/user/.tb` component-by-component with `O_DIRECTORY | O_NOFOLLOW` to obtain `dir_fd`, then invoked `/usr/bin/mount --bind -- /proc/self/fd/<dir_fd> /proc/self/fd/<dir_fd>` and `/usr/bin/mount -o remount,bind,nosuid,nodev,exec -- /proc/self/fd/<dir_fd>`.
- Live `strace` of `lane-e1`'s `remount-exec` confirms that `util-linux` `libmount` resolves `/proc/<pid>/fd/<dir_fd>` in userspace via `readlink()` back to `"/home/user/.tb"`, discards the pinned descriptor, and passes the mutable pathname `"/home/user/.tb"` to `open_tree(AT_FDCWD, "/home/user/.tb", ...)` **without `AT_SYMLINK_NOFOLLOW`** while also clearing `MOUNT_ATTR_RDONLY` on remount:
  ```text
  [pid 1811365] readlink("/proc/55/fd/4", "/home/user/.tb", 1023) = 14
  [pid 1811365] open_tree(AT_FDCWD, "/home/user/.tb", OPEN_TREE_CLONE|OPEN_TREE_CLOEXEC) = 3
  [pid 1811365] move_mount(3, "", AT_FDCWD, "/home/user/.tb", MOVE_MOUNT_F_EMPTY_PATH) = 0
  [pid 1811366] readlink("/proc/56/fd/4", "/home/user/.tb", 1023) = 14
  [pid 1811366] open_tree(AT_FDCWD, "/home/user/.tb", OPEN_TREE_CLOEXEC) = 3
  [pid 1811366] mount_setattr(3, "", AT_EMPTY_PATH, {attr_set=MOUNT_ATTR_NOSUID|MOUNT_ATTR_NODEV, attr_clr=MOUNT_ATTR_RDONLY|MOUNT_ATTR_NOEXEC|MOUNT_ATTR__ATIME, ...}, 32) = 0
  ```
- Because `/home/user` is owned by `user`, `user` can atomically swap `/home/user/.tb` for a symlink between `open_dir_nofollow()` (or `readlink()`) and `open_tree()`, tricking root into remounting arbitrary `noexec` (or `ro`) mountpoints as `exec` and `rw`. In addition, `is_mountpoint_in_mountinfo(target_path)` compared pathname strings rather than pinned descriptor mount IDs.
- **Fix:** Keep both `parent_fd` and `dir_fd` open, compare their `mnt_id` values from `/proc/self/fdinfo/<fd>`, and call glibc's `open_tree(dir_fd, b"", AT_EMPTY_PATH | OPEN_TREE_CLONE | OPEN_TREE_CLOEXEC)`, `mount_setattr(..., attr_set=MOUNT_ATTR_NOSUID|MOUNT_ATTR_NODEV, attr_clr=MOUNT_ATTR_NOEXEC)`, and `move_mount(tree_fd, b"", dir_fd, b"", MOVE_MOUNT_F_EMPTY_PATH | MOVE_MOUNT_T_EMPTY_PATH)` directly via `ctypes`. Live `strace` of the replacement `remount-exec` confirms zero pathname syscalls and preservation of `MOUNT_ATTR_RDONLY`:
  ```text
  [pid 1811471] open_tree(4, "", OPEN_TREE_CLONE|OPEN_TREE_CLOEXEC|AT_EMPTY_PATH) = 5
  [pid 1811471] mount_setattr(5, "", AT_EMPTY_PATH, {attr_set=MOUNT_ATTR_NOSUID|MOUNT_ATTR_NODEV, attr_clr=MOUNT_ATTR_NOEXEC, ...}, 32) = 0
  [pid 1811471] move_mount(5, "", 4, "", MOVE_MOUNT_F_EMPTY_PATH|MOVE_MOUNT_T_EMPTY_PATH) = 0
  ```

#### B. Critical Defect 2: `check_noexec_do()` `findmnt | head -n1` Fails on Stacked Mounts
- Tested `check_noexec_do()` on `noexec`, `exec`, and stacked (`exec` mounted over an earlier `noexec` bind mount at `/home/user/.tb`) filesystems.
- `findmnt --noheadings --output OPTIONS --target "${tb_home_folder}"` lists stacked mounts at the same mountpoint in kernel creation order (oldest/overmounted first, active topmost last). Using `head -n1` reads the hidden underlying `noexec` mount even when the active topmost mount is `exec` (so `remount-exec`'s `os.statvfs()` sees `ST_NOEXEC == 0` and does nothing, after which `check_noexec()` sees `check_noexec_do() == 1` and aborts Tor Browser with `exit 5`). Using `tail -n1` inspects the active topmost mount across all three cases:
  ```text
  lane-e1:     check_noexec_do: before_noexec=1 (expect 1) after_exec=0 (expect 0) stacked_exec=1 (expect 0)
  replacement: check_noexec_do: before_noexec=1 (expect 1) after_exec=0 (expect 0) stacked_exec=0 (expect 0)
  ```

#### C. Exact Minimal Replacement Diff (`tb-starter` against `407b1334d558`)
```diff
diff --git a/usr/bin/torbrowser b/usr/bin/torbrowser
index 17b6541..6e8a768 100755
--- a/usr/bin/torbrowser
+++ b/usr/bin/torbrowser
@@ -351,16 +351,18 @@ remount_exec() {
 check_noexec_do() {
    ## example tb_home_folder:
    ## /home/user/.tb
-   tb_home_folder_mount="$(mount | grep -- "${tb_home_folder}")" || true
-   if [ ! "${tb_home_folder_mount}" = "" ]; then
-      if printf '%s\n' "${tb_home_folder}" | grep --invert-match -- "noexec" >/dev/null 2>/dev/null ; then
-         ## 'noexec' not found inside 'mount' line for tb_home_folder.
-         ## I.e. not mounted noexec.
-         true "INFO: noexec detected: no"
-         return 1
-      fi
-   fi
-   true "INFO: noexec detected: yes"
+   ## Returns 0 when tb_home_folder is executable (noexec NOT active),
+   ## or 1 when noexec is active on tb_home_folder or its backing mount.
+   tb_home_folder_mount="$(findmnt --noheadings --output OPTIONS --target "${tb_home_folder}" 2>/dev/null | tail -n1)" || true
+   if [ -n "${tb_home_folder_mount}" ]; then
+      case ",${tb_home_folder_mount}," in
+         *,noexec,*)
+            true "INFO: noexec detected: yes"
+            return 1
+            ;;
+      esac
+   fi
+   true "INFO: noexec detected: no"
    return 0
 }
 
diff --git a/usr/libexec/tb-starter/remount-exec b/usr/libexec/tb-starter/remount-exec
index 9cf2e96..6a5d6d2 100755
--- a/usr/libexec/tb-starter/remount-exec
+++ b/usr/libexec/tb-starter/remount-exec
@@ -3,10 +3,6 @@
 ## Copyright (C) 2019 - 2025 ENCRYPTED SUPPORT LLC <adrelanos@whonix.org>
 ## See the file COPYING for copying conditions.
 
-## test:
-## sudo tb_home_folder=/home/user/.tb bash -x /usr/libexec/tb-starter/remount-exec
-
-#set -x
 set -o errexit
 set -o nounset
 set -o pipefail
@@ -19,46 +15,208 @@ if [ "$(id -u)" != "0" ]; then
    exit 112
 fi
 
-## Old code, used with sudo
-
-## example tb_home_folder:
-## /home/user/.tb
-
-#if [ "$tb_home_folder" = "" ]; then
-#   echo "$0: ERROR tb_home_folder is empty" >&2
-#   exit 1
-#fi
-
-## Validate tb_home_folder
-#if [[ "${tb_home_folder}" =~ ^/home ]] \
-#   || [[ "${tb_home_folder}" =~ ^/var/cache/tb-binary ]]; then
-#   ## Check if already correct mount options.
-#   if mount | grep "$tb_home_folder" | grep -q noexec ; then
-#      ## noexec mount option found. Therefore remount.
-#      mount --bind -o nosuid,nodev "$tb_home_folder" "$tb_home_folder"
-#   fi
-#fi
-
-## results in:
-# mount | grep /home/user/.tb
-# /dev/xvdb on /home/user/.tb type ext4 (rw,nosuid,nodev,relatime,discard)
-# /dev/xvdb on /rw/home/user/.tb type ext4 (rw,nosuid,nodev,relatime,discard)
-
-## New code, used with privleap
-##
-## NOTE: Re-detecting and hardcoding tb_home_folder because tb-starter cannot
-## communicate with remount-exec when running through privleap. This is not
-## expected to be a problem for now.
-
-tb_home_folder_list=( '/home/user/.tb' )
-if [ -f '/run/qubes/this-is-templatevm' ]; then
-   tb_home_folder_list+=( '/var/cache/tb-binary/.tb' )
-fi
+python3 -Bsu - << 'PY'
+import ctypes
+import ctypes.util
+import errno
+import os
+import pwd
+import sys
+from pathlib import Path
+
+AT_EMPTY_PATH = 0x1000
+OPEN_TREE_CLONE = 1
+OPEN_TREE_CLOEXEC = os.O_CLOEXEC
+MOVE_MOUNT_F_EMPTY_PATH = 0x00000004
+MOVE_MOUNT_T_EMPTY_PATH = 0x00000040
+MOUNT_ATTR_NOSUID = 0x00000002
+MOUNT_ATTR_NODEV = 0x00000004
+MOUNT_ATTR_NOEXEC = 0x00000008
+
+
+class MountAttr(ctypes.Structure):
+    _fields_ = [
+        ("attr_set", ctypes.c_uint64),
+        ("attr_clr", ctypes.c_uint64),
+        ("propagation", ctypes.c_uint64),
+        ("userns_fd", ctypes.c_uint64),
+    ]
+
+
+libc_name = ctypes.util.find_library("c") or "libc.so.6"
+libc = ctypes.CDLL(libc_name, use_errno=True)
+libc.open_tree.argtypes = [ctypes.c_int, ctypes.c_char_p, ctypes.c_uint]
+libc.open_tree.restype = ctypes.c_int
+libc.mount_setattr.argtypes = [
+    ctypes.c_int,
+    ctypes.c_char_p,
+    ctypes.c_uint,
+    ctypes.POINTER(MountAttr),
+    ctypes.c_size_t,
+]
+libc.mount_setattr.restype = ctypes.c_int
+libc.move_mount.argtypes = [
+    ctypes.c_int,
+    ctypes.c_char_p,
+    ctypes.c_int,
+    ctypes.c_char_p,
+    ctypes.c_uint,
+]
+libc.move_mount.restype = ctypes.c_int
+
+
+def open_target_fds(
+    path_str: str, allowed_uids: set[int]
+) -> tuple[int, int] | None:
+    parts = [p for p in path_str.split("/") if p]
+    if not parts:
+        return None
+    cur_fd = os.open("/", os.O_RDONLY | os.O_DIRECTORY)
+    parent_fd = -1
+    try:
+        for idx, part in enumerate(parts):
+            try:
+                next_fd = os.open(
+                    part,
+                    os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW,
+                    dir_fd=cur_fd,
+                )
+            except FileNotFoundError:
+                os.close(cur_fd)
+                cur_fd = -1
+                return None
+            except OSError as exc:
+                if exc.errno in (errno.ELOOP, errno.ENOTDIR):
+                    os.close(cur_fd)
+                    cur_fd = -1
+                    print(
+                        f"remount-exec: ERROR: refusing symlink or non-directory component '{part}' in '{path_str}'!",
+                        file=sys.stderr,
+                    )
+                    sys.exit(1)
+                raise
+            st = os.fstat(next_fd)
+            expected = {0} if idx < 1 else allowed_uids
+            if st.st_uid not in expected:
+                os.close(next_fd)
+                os.close(cur_fd)
+                cur_fd = -1
+                print(
+                    f"remount-exec: ERROR: unexpected owner UID {st.st_uid} on '{path_str}' component '{part}'!",
+                    file=sys.stderr,
+                )
+                sys.exit(1)
+            if idx == len(parts) - 1:
+                parent_fd = cur_fd
+                cur_fd = next_fd
+            else:
+                os.close(cur_fd)
+                cur_fd = next_fd
+        return (parent_fd, cur_fd)
+    except BaseException:
+        if parent_fd >= 0:
+            try:
+                os.close(parent_fd)
+            except OSError:
+                pass
+        if cur_fd >= 0:
+            try:
+                os.close(cur_fd)
+            except OSError:
+                pass
+        raise
+
+
+def get_mnt_id(fd: int) -> int:
+    with open(f"/proc/self/fdinfo/{fd}", "r", encoding="utf-8") as fdi:
+        for line in fdi:
+            if line.startswith("mnt_id:"):
+                return int(line.split()[1])
+    raise RuntimeError(f"mnt_id missing in /proc/self/fdinfo/{fd}")
+
+
+def remount_fd_exec(parent_fd: int, dir_fd: int) -> None:
+    ## Operate strictly on pinned open file descriptors via AT_EMPTY_PATH so
+    ## util-linux libmount never canonicalizes /proc/self/fd/<fd> back to a
+    ## user-modifiable pathname under /home/user (eliminating TOCTOU), and
+    ## clear ONLY MOUNT_ATTR_NOEXEC without clearing MOUNT_ATTR_RDONLY.
+    attr = MountAttr(
+        attr_set=MOUNT_ATTR_NOSUID | MOUNT_ATTR_NODEV,
+        attr_clr=MOUNT_ATTR_NOEXEC,
+        propagation=0,
+        userns_fd=0,
+    )
+    if get_mnt_id(dir_fd) != get_mnt_id(parent_fd):
+        if (
+            libc.mount_setattr(
+                dir_fd,
+                b"",
+                AT_EMPTY_PATH,
+                ctypes.byref(attr),
+                ctypes.sizeof(attr),
+            )
+            != 0
+        ):
+            err = ctypes.get_errno()
+            raise OSError(err, os.strerror(err))
+        return
+
+    tree_fd = libc.open_tree(
+        dir_fd, b"", AT_EMPTY_PATH | OPEN_TREE_CLONE | OPEN_TREE_CLOEXEC
+    )
+    if tree_fd < 0:
+        err = ctypes.get_errno()
+        raise OSError(err, os.strerror(err))
+    try:
+        if (
+            libc.mount_setattr(
+                tree_fd,
+                b"",
+                AT_EMPTY_PATH,
+                ctypes.byref(attr),
+                ctypes.sizeof(attr),
+            )
+            != 0
+        ):
+            err = ctypes.get_errno()
+            raise OSError(err, os.strerror(err))
+        if (
+            libc.move_mount(
+                tree_fd,
+                b"",
+                dir_fd,
+                b"",
+                MOVE_MOUNT_F_EMPTY_PATH | MOVE_MOUNT_T_EMPTY_PATH,
+            )
+            != 0
+        ):
+            err = ctypes.get_errno()
+            raise OSError(err, os.strerror(err))
+    finally:
+        os.close(tree_fd)
+
+
+targets: list[tuple[str, set[int]]] = []
+try:
+    user_uid = pwd.getpwnam("user").pw_uid
+    targets.append(("/home/user/.tb", {0, user_uid}))
+except KeyError:
+    pass
+
+if Path("/run/qubes/this-is-templatevm").is_file():
+    targets.append(("/var/cache/tb-binary/.tb", {0}))
 
-for tb_home_folder in "${tb_home_folder_list[@]}"; do
-   ## Check if already correct mount options.
-   if mount | grep "${tb_home_folder}" | grep noexec >/dev/null ; then
-      ## noexec mount option found. Therefore remount.
-      mount --bind -o nosuid,nodev "${tb_home_folder}" "${tb_home_folder}"
-   fi
-done
+for target_path, allowed_uids in targets:
+    fds = open_target_fds(target_path, allowed_uids)
+    if fds is None:
+        continue
+    parent_fd, dir_fd = fds
+    try:
+        vfs = os.statvfs(dir_fd)
+        if (vfs.f_flag & os.ST_NOEXEC) == 0:
+            continue
+        remount_fd_exec(parent_fd, dir_fd)
+    finally:
+        os.close(dir_fd)
+        os.close(parent_fd)
+PY
```

---

### 4. `tb-updater.patch` — Verdict: `NEEDS-CHANGE`

#### A. Upstream Test Suite & Core Claim Verification
- Upstream `usr/share/tb-updater/unit_test` (all 6 `RecommendedTBBVersions` `version-validator` cases) passes (`exit=0`), and the pre-fix root `chmod 0700` symlink-following bug via `/var/lib/tb-updater/resume-stash/tb` is genuine.

#### B. Three Sandbox-Boundary & Upgrade Defects Found in `lane-e1` Patch
1. **Arbitrary Root `umount` via `${wl_sock}` Symlink in `tb-updater`-Owned `/run/user/<tb-updater-uid>`:**
   - `lane-e1` added `[ ! -L "${wl_sock}" ]` before `setfacl --remove` on line 293 of `sandbox-update-torbrowser`, but left line 298 (`if mountpoint -- "${wl_sock}" >/dev/null 2>&1 && ! umount -- "${wl_sock}"`) and lines 549–551 (`if [ -f "${wl_sock}" ] || [ -S "${wl_sock}" ]; then if mountpoint -- "${wl_sock}" ... && ! umount -- "${wl_sock}"`) unguarded.
   - Because `/run/user/<tb-updater-uid>` is chowned to `tb-updater:tb-updater` (line 468), and both `mountpoint` (without `--nofollow`) and `umount` (even with `--no-canonicalize`) follow final-component symlinks, planting `/run/user/<tb-updater-uid>/wayland-0 -> /victim/mount` inside the sandbox causes root's `cleanup()` to unmount `/victim/mount`.
   - **Fix:** Check `[ ! -L "${wl_sock}" ] && mountpoint --nofollow -- "${wl_sock}"` and unmount via `umount2(wl_sock, UMOUNT_NOFOLLOW)` (`UMOUNT_NOFOLLOW = 8`), which atomically rejects symlinks in the kernel (`EINVAL`) while unmounting real bind-mounted Wayland sockets.
2. **Pre-Upgrade `tb-updater`-Owned `/var/lib/tb-updater/resume-stash` Migration:**
   - On systems upgraded from pre-fix `tb-updater` after a prior interrupted download, `/var/lib/tb-updater/resume-stash` already exists owned by `tb-updater:tb-updater` (`0700`). Because `lane-e1` neither added `resume-stash` to `usr/lib/tmpfiles.d/tb-updater.conf` nor called `ensure_stash_dir()` at the beginning of `sandbox_update_torbrowser()`, `/var/lib/tb-updater/resume-stash` remained owned by `tb-updater` throughout the first post-upgrade execution of `update-torbrowser`. Furthermore, if `tb-updater` had created a regular file or FIFO (not `-L`) at `/var/lib/tb-updater/resume-stash/tb`, `if [ -L "${tb_updater_stash}" ]` did not remove it and `mkdir --parents` failed with `EEXIST`.
3. **Unnecessary Root `chown --recursive` Inside `tb-updater`-Writable `${tb_updater_stash}`:**
   - In `error_handler()`, `stash_tarball_to_stash()` runs *before* `cleanup()` kills `tb-updater` processes, and root never creates files inside `${tb_updater_stash}` (all stash moves run under `setpriv-tb-updater`). Non-recursive `chown --no-dereference -- tb-updater:tb-updater "${tb_updater_stash}"` avoids traversing untrusted directory contents as root:
   ```text
   lane-e1:     stash_root_during_run=700:tb-updater victim_still_mounted=no
   replacement: stash_root_during_run=755:root victim_still_mounted=yes
   ```

#### C. Exact Minimal Replacement Diff (`tb-updater` against `8616b1fbbd6e`)
```diff
diff --git a/usr/lib/tmpfiles.d/tb-updater.conf b/usr/lib/tmpfiles.d/tb-updater.conf
index 3e49ce5..002ebf0 100644
--- a/usr/lib/tmpfiles.d/tb-updater.conf
+++ b/usr/lib/tmpfiles.d/tb-updater.conf
@@ -3,3 +3,4 @@
 
 d /var/lib/tb-updater/work 0700 tb-updater tb-updater -
 R /var/lib/tb-updater/work/*
+d /var/lib/tb-updater/resume-stash 0755 root root -
diff --git a/usr/libexec/tb-updater/sandbox-update-torbrowser b/usr/libexec/tb-updater/sandbox-update-torbrowser
index 59dae64..4f482bc 100755
--- a/usr/libexec/tb-updater/sandbox-update-torbrowser
+++ b/usr/libexec/tb-updater/sandbox-update-torbrowser
@@ -69,6 +69,18 @@ tb_browser_name="${tb_browser_name:-tor-browser}"
 tb_global_binary_dir="${tb_global_binary_dir:-/var/cache/tb-binary}"
 root_browser_dir="${tb_global_binary_dir}"
 
+for tb_path_component in \
+  "${tb_install_folder}" \
+  "${tb_install_folder_dot}" \
+  "${tb_browser_name}"; do
+  case "${tb_path_component}" in
+    */*|''|.|..)
+      log error "Refusing unsafe browser path component '${tb_path_component}'!"
+      exit 1
+      ;;
+  esac
+done
+
 ## Resume-stash: holds the partial tarball + detached signature across
 ## failed runs so '--resume' can pick up where curl left off without
 ## leaving the rest of tb_updater_home populated with possibly-stale
@@ -126,14 +138,39 @@ cleanup_dir_as_tb_updater() {
   shopt -u nullglob
 }
 
+umount_nofollow() {
+  python3 -Bsu -c '
+import ctypes, ctypes.util, os, sys
+libc = ctypes.CDLL(ctypes.util.find_library("c") or "libc.so.6", use_errno=True)
+libc.umount2.argtypes = [ctypes.c_char_p, ctypes.c_int]
+libc.umount2.restype = ctypes.c_int
+UMOUNT_NOFOLLOW = 8
+sys.exit(0 if libc.umount2(os.fsencode(sys.argv[1]), UMOUNT_NOFOLLOW) == 0 else 1)
+' "${1}"
+}
+
 ensure_stash_dir() {
-  ## Always re-apply ownership and mode, not just on create: an
-  ## earlier run that crashed between mkdir and chown would leave
-  ## a root-owned directory on disk, and the next stash/restore/purge
-  ## (which runs under setpriv-tb-updater) would then fail.
+  ## Keep tb_updater_stash_root owned by root:root (0755) so account
+  ## 'tb-updater' cannot replace tb_updater_stash with a symlink that root
+  ## follows during chmod/mkdir. Only the per-browser leaf directory itself is
+  ## chowned (non-recursively) to tb-updater:tb-updater.
+  if [ -L "${tb_updater_stash_root}" ]; then
+    log error "Refusing unexpected symlink at '${tb_updater_stash_root}'!"
+    return 1
+  fi
+  mkdir --parents -- "${tb_updater_stash_root}"
+  chown --no-dereference -- root:root "${tb_updater_stash_root}"
+  chmod 0755 -- "${tb_updater_stash_root}"
+  if [ -L "${tb_updater_stash}" ]     || { [ -e "${tb_updater_stash}" ] && [ ! -d "${tb_updater_stash}" ]; }; then
+    safe-rm --force -- "${tb_updater_stash}"
+  fi
   mkdir --parents -- "${tb_updater_stash}"
-  chown --recursive -- tb-updater:tb-updater "${tb_updater_stash_root}"
-  chmod 0700 -- "${tb_updater_stash_root}" "${tb_updater_stash}"
+  if [ -L "${tb_updater_stash}" ] || [ ! -d "${tb_updater_stash}" ]; then
+    log error "Refusing non-directory stash path '${tb_updater_stash}'!"
+    return 1
+  fi
+  chown --no-dereference -- tb-updater:tb-updater "${tb_updater_stash}"
+  chmod 0700 -- "${tb_updater_stash}"
 }
 
 stash_tarball_to_stash() {
@@ -264,12 +301,12 @@ frozen 0"
     fi
   fi
 
-  if [ -S "${wl_sock}" ] \
+  if [ ! -L "${wl_sock}" ] && [ -S "${wl_sock}" ] \
     && ! setfacl --remove u:tb-updater -- "${wl_sock}"; then
     log warn "Cannot remove ACL on '${wl_sock}' to revoke account 'tb-updater' access!"
   fi
 
-  if mountpoint -- "${wl_sock}" >/dev/null 2>&1 && ! umount -- "${wl_sock}"; then
+  if [ ! -L "${wl_sock}" ] && mountpoint --nofollow -- "${wl_sock}" >/dev/null 2>&1 && ! umount_nofollow "${wl_sock}"; then
     log warn "Cannot unmount '${wl_sock}'!"
   fi
 
@@ -431,6 +468,9 @@ sandbox_update_torbrowser() {
   ## tb_updater_home, so the prior run's stashed partial (written
   ## by error_handler) survives and is either restored or purged
   ## below based on '--resume'.
+  ## Migrate any pre-existing tb-updater-owned resume-stash root to root:root
+  ## 0755 before cleanup or setpriv-tb-updater runs.
+  ensure_stash_dir
   cleanup
   if [ "${resume_enabled}" = 'true' ]; then
     restore_tarball_from_stash
@@ -520,9 +560,9 @@ sandbox_update_torbrowser() {
       break
     fi
 
-    if [ -f "${wl_sock}" ] || [ -S "${wl_sock}" ]; then
-      if mountpoint -- "${wl_sock}" >/dev/null 2>&1 \
-        && ! umount -- "${wl_sock}"; then
+    if [ ! -L "${wl_sock}" ] && { [ -f "${wl_sock}" ] || [ -S "${wl_sock}" ]; }; then
+      if mountpoint --nofollow -- "${wl_sock}" >/dev/null 2>&1 \
+        && ! umount_nofollow "${wl_sock}"; then
         log warn "'${wl_sock}' is a bind mount, but cannot be unmounted! GUI will be disabled."
         break
       fi
@@ -547,7 +587,7 @@ sandbox_update_torbrowser() {
 
     if ! setfacl --modify u:tb-updater:rw -- "${wl_sock}"; then
       log warn "Cannot set ACL on '${wl_sock}' to permit account 'tb-updater' access! GUI will be disabled."
-      umount -- "${wl_sock}" \
+      umount_nofollow "${wl_sock}" \
         || log warn "Cannot clean up bind-mount of Wayland socket from '${orig_wl_sock}' to '${wl_sock}'!"
       break
     fi
@@ -613,7 +653,11 @@ sandbox_update_torbrowser() {
     /usr/libexec/tb-updater/setpriv-tb-updater "${updater_cmd}" "${@}"
   fi
 
-  if [ -d "${tb_updater_home}/${tb_install_folder_dot}/${tb_browser_name}" ] \
+  if [ ! -L "${tb_updater_home}/${tb_install_folder_dot}" ] \
+    && [ ! -L "${tb_updater_home}/${tb_install_folder_dot}/${tb_browser_name}" ] \
+    && [ -d "${tb_updater_home}/${tb_install_folder_dot}/${tb_browser_name}" ] \
+    && [ ! -L "${tb_updater_home}/.cache" ] \
+    && [ ! -L "${tb_updater_home}/.cache/${tb_install_folder}" ] \
     && [ -d "${tb_updater_home}/.cache/${tb_install_folder}" ]; then
     log notice "Found browser installation in '${tb_updater_home}', moving to '${root_browser_dir}'."
     mkdir --parents -- "${root_browser_dir}" || exit_code=1
@@ -635,7 +679,7 @@ sandbox_update_torbrowser() {
     ## and all executables can be executed by the owning user. Do not open up
     ## write permissions to any user other than the owner, and make sure the
     ## system-wide location is owned by root to prevent tampering.
-    chown --recursive -- root:root "${root_browser_dir}" || exit_code=1
+    chown --recursive --no-dereference -- root:root "${root_browser_dir}" || exit_code=1
     chmod --recursive og+rX -- "${root_browser_dir}" || exit_code=1
     chmod --recursive u+rwX -- "${root_browser_dir}" || exit_code=1
 
```

---

### 5. `open-link-confirmation.patch` — Verdict: `NEEDS-CHANGE`

#### A. Claim Accuracy Note
- Pre-fix bypass confirmed. Minor precision note on `lane-e1`'s commit message: on Kicksecure pre-fix, `>=128` leading **newlines** (or a single space followed by `>=127` newlines) triggered `skip_open_link_confirmation="1"` because bash command substitution `$(...)` stripped trailing newlines from `sanitize-string`'s 128-character output leaving `""` or `" "` (whereas 130 spaces produced 128 spaces, hiding the target URL from the prompt without skipping the dialog). Stripping leading `[[:space:]]` and checking `has_nonempty_arg` fixes both.

#### B. Multi-Argument / Fragment `<` Markup-Eating URL Spoof Found in `lane-e1` Patch
- `open-link-confirmation` passes raw command-line arguments (`$*`) to `/usr/bin/sanitize-string -- 128`, which runs Python's `HTMLParser` (`strip_markup`) before truncating to 128 output characters.
- If an attacker places an unclosed `<tag` or `<!--` *after* a benign URL prefix — e.g. `open-link-confirmation 'https://www.whonix.org#<x' 'https://evil.example/hidden'` (47 characters total, `<= 128`) — `HTMLParser` strips `<x https://evil.example/hidden` as an unclosed HTML tag, leaving non-empty `input_object_stripped_and_trimmed="https://www.whonix.org#"`. Because the preview is non-empty and total length is `<= 128`, **neither the empty-preview placeholder nor `extra_long_link` triggers; the dialog shows only `https://www.whonix.org#`, and clicking Yes opens `https://evil.example/hidden` in a second browser tab**.
- **Fix:** Replace `<` and `>` with `_` (`input_object_for_display="${input_object_for_display//[<>]/_}"`) before invoking `/usr/bin/sanitize-string`, preventing `HTMLParser` from swallowing trailing arguments while preserving `sanitize-string`'s control-character, ANSI, bidi, and entity sanitization:
  ```text
  lane-e1:     FAIL (second URL hidden by HTMLParser!)
  replacement: PASS (second URL visible in dialog)
  ```

#### C. Exact Minimal Replacement Diff (`open-link-confirmation` against `064fb33cfbbf`)
```diff
diff --git a/usr/libexec/open-link-confirmation/open-link-confirmation b/usr/libexec/open-link-confirmation/open-link-confirmation
index f7fb3b0..a884e2d 100755
--- a/usr/libexec/open-link-confirmation/open-link-confirmation
+++ b/usr/libexec/open-link-confirmation/open-link-confirmation
@@ -28,6 +28,7 @@ default_if_empty EDITOR ""
 default_if_empty OPEN_LINK_CONFIRMATION_COUNTER ""
 default_if_empty OPEN_LINK_CONFIRMATION_MAXIMUM ""
 default_if_empty extra_long_link ""
+default_if_empty has_nonempty_arg "0"
 default_if_empty in_sysmaint_mode ""
 default_if_empty input_object_original ""
 default_if_empty input_object_stripped_and_trimmed ""
@@ -137,6 +138,15 @@ preparation() {
    ## Used by tb-starter.
    export OPEN_LINK_CONFIRMATION="true"
 
+   has_nonempty_arg="0"
+   local arg_item
+   for arg_item in "$@"; do
+      if [ -n "${arg_item}" ]; then
+         has_nonempty_arg="1"
+         break
+      fi
+   done
+
    if [ "$#" = "0" ]; then
       ## Zero arguments.
       is_file="0"
@@ -146,10 +156,20 @@ preparation() {
 
    trim="128"
 
-   input_object_string_length="${#input_object_original}"
-
-   ## Trim input_object_original to 128 characters and sanitize.
-   input_object_stripped_and_trimmed="$(/usr/bin/sanitize-string -- "${trim}" "${input_object_original}")"
+   local input_object_for_display
+   input_object_for_display="${input_object_original#"${input_object_original%%[![:space:]]*}"}"
+   ## Neutralize '<' and '>' before sanitize-string runs HTMLParser so an
+   ## unclosed '<tag' or '<!--' after a benign prefix cannot strip trailing
+   ## URLs or arguments from the confirmation dialog.
+   input_object_for_display="${input_object_for_display//[<>]/_}"
+   input_object_string_length="${#input_object_for_display}"
+
+   ## Trim input_object_for_display to 128 characters and sanitize.
+   input_object_stripped_and_trimmed="$(/usr/bin/sanitize-string -- "${trim}" "${input_object_for_display}")"
+   if [ "${has_nonempty_arg}" = "1" ] \
+      && [ -z "${input_object_stripped_and_trimmed//[[:space:]]/}" ]; then
+      input_object_stripped_and_trimmed="[non-printable or markup-stripped argument (${#input_object_original} chars)]"
+   fi
 
    if [ "${input_object_string_length}" -gt "${trim}" ]; then
       extra_long_link="<p><b>Note</b>: The address is too long, so only the first <u>${trim}</u> characters are shown.</p>"
@@ -379,7 +399,7 @@ workstation() {
       careful_text="<p>Be careful if <b>${open_in_tool_bin_name}</b> is already running as your activities might get linked.</p>"
    fi
 
-   if [ "${input_object_stripped_and_trimmed}" = "" ] || [ "${input_object_stripped_and_trimmed}" = " " ]; then
+   if [ "${has_nonempty_arg}" = "0" ]; then
       if test -e /usr/share/kicksecure/marker ; then
          skip_open_link_confirmation="1"
          return 0
```

---

### 6. `bindp.patch` — Verdict: `NEEDS-CHANGE`

#### A. Compiler, Sanitizer, Address-Family & `errno` Audit
- Compiled and tested under both **GCC** (`-Wall -Wextra -Werror` + all upstream `Makefile` hardening flags + `-fsanitize=address,undefined`) and **Clang** (`clang -g -shared -fPIC -O2 -Wall -Wextra -Werror -Wpedantic -Wcast-qual -Wcast-align -Wconversion -Wshadow -Wstrict-prototypes -fsanitize=address,undefined`): zero warnings, zero ASan/UBSan errors.
- Verified `.rodata` `const struct sockaddr_in` (no `SIGSEGV`, no mutation), `NULL` / `sl=0` / `sl=1` / `sl=4` (`AF_INET` short buffer) / unaligned `offset+1` `sockaddr_in` / `struct sockaddr_storage` (`sl=128`), `AF_INET` vs `AF_INET6` vs `AF_UNIX` socket option isolation, and `errno` preservation across `bind()` and `connect()` (including pre-bound `connect()` where internal `real_bind()` fails with `EINVAL`).
- Confirmed `SUMMARY.md`'s narrowed note on `BIND_PORT`-only `connect()` (`AF_UNSPEC` accepted by Linux `inet_bind_sk()` when `s_addr == INADDR_ANY`) is technically accurate.

#### B. `DT_NEEDED` Early-Constructor Bypass & Thread-Safety Defect Found in `lane-e1` Patch
- In glibc (`elf/dl-init.c`), `DT_NEEDED` shared-library constructors run **before** `LD_PRELOAD` constructors (`bindp_init()`), while `LD_PRELOAD` symbol interposition (`bind()` / `connect()`) is already active.
- When a `DT_NEEDED` constructor calls `bind()` or `connect()`, `lane-e1`'s `bind()` called `resolve_symbols()` (which checked `if (real_bind == NULL)` without thread synchronization) without running `bindp_init()`, leaving `bind_addr_saddr == 0` and `bind_port_saddr == 0` and **silently bypassing `BIND_ADDR=127.0.0.1` (`0.0.0.0` bound instead)**:
  ```text
  lane-e1:     DT_NEEDED early_ctor bound to: 0.0.0.0
  replacement: DT_NEEDED early_ctor bound to: 127.0.0.1
  ```
- **Fix:** Consolidate symbol resolution and environment parsing into `bindp_init_once()` guarded by `pthread_once(&bindp_once, bindp_init_once)` (part of `libc.so.6` in glibc >= 2.34, saving and restoring `errno`), invoked from `bindp_init()`, `bind()`, and `connect()`.

#### C. Exact Minimal Replacement Diff (`bindp` against `138e5d848a08`)
```diff
diff --git a/usr/src/bindp/Makefile b/usr/src/bindp/Makefile
index 390e17a..cdec272 100644
--- a/usr/src/bindp/Makefile
+++ b/usr/src/bindp/Makefile
@@ -2,7 +2,7 @@ TARGET=libindp.so
 
 TARGETARCH := $(shell gcc -dumpmachine)
 
-CFLAGS := -nostartfiles -shared -O2 -Wall -Wextra -Wformat -Wformat=2 -Wconversion -Wimplicit-fallthrough -Werror=format-security -Werror=implicit -Werror=int-conversion -Werror=incompatible-pointer-types -Wformat-overflow -Wformat-signedness -Wformat-truncation -Wnull-dereference -Winit-self -Wmissing-include-dirs -Wshift-negative-value -Wshift-overflow -Wswitch-default -Wuninitialized -Walloca -Warray-bounds -Wfloat-equal -Wshadow -Wpointer-arith -Wundef -Wunused-macros -Wbad-function-cast -Wcast-qual -Wcast-align -Wwrite-strings -Wdate-time -Wstrict-prototypes -Wold-style-definition -Wredundant-decls -Winvalid-utf8 -Wvla -Wdisabled-optimization -Wstack-protector -Wdeclaration-after-statement -Wtrampolines -Wbidi-chars=any,ucn -Wformat-overflow=2 -Wformat-truncation=2 -Wshift-overflow=2 -Wtrivial-auto-var-init -Wstringop-overflow=3 -Wstrict-flex-arrays -Walloc-zero -Warray-bounds=2 -Wattribute-alias=2 -Wduplicated-branches -Wduplicated-cond -Wcast-align=strict -Wjump-misses-init -Wlogical-op -U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=3 -fstack-clash-protection -fstack-protector-all -fno-delete-null-pointer-checks -fno-strict-overflow -fno-strict-aliasing -fstrict-flex-arrays=3 -ftrivial-auto-var-init=pattern -fPIC
+CFLAGS := -shared -O2 -Wall -Wextra -Werror -Wformat -Wformat=2 -Wconversion -Wimplicit-fallthrough -Werror=format-security -Werror=implicit -Werror=int-conversion -Werror=incompatible-pointer-types -Wformat-overflow -Wformat-signedness -Wformat-truncation -Wnull-dereference -Winit-self -Wmissing-include-dirs -Wshift-negative-value -Wshift-overflow -Wswitch-default -Wuninitialized -Walloca -Warray-bounds -Wfloat-equal -Wshadow -Wpointer-arith -Wundef -Wunused-macros -Wbad-function-cast -Wcast-qual -Wcast-align -Wwrite-strings -Wdate-time -Wstrict-prototypes -Wold-style-definition -Wredundant-decls -Winvalid-utf8 -Wvla -Wdisabled-optimization -Wstack-protector -Wdeclaration-after-statement -Wtrampolines -Wbidi-chars=any,ucn -Wformat-overflow=2 -Wformat-truncation=2 -Wshift-overflow=2 -Wtrivial-auto-var-init -Wstringop-overflow=3 -Wstrict-flex-arrays -Walloc-zero -Warray-bounds=2 -Wattribute-alias=2 -Wduplicated-branches -Wduplicated-cond -Wcast-align=strict -Wjump-misses-init -Wlogical-op -U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=3 -fstack-clash-protection -fstack-protector-all -fno-delete-null-pointer-checks -fno-strict-overflow -fno-strict-aliasing -fstrict-flex-arrays=3 -ftrivial-auto-var-init=pattern -fPIC
 
 LDFLAGS := -Wl,-z,nodlopen -Wl,-z,noexecstack -Wl,-z,relro -Wl,-z,now -Wl,-z,separate-code -Wl,--as-needed -Wl,--no-copy-dt-needed-entries -ldl
 
diff --git a/usr/src/bindp/bindp.c b/usr/src/bindp/bindp.c
index bca8d7d..9b27010 100644
--- a/usr/src/bindp/bindp.c
+++ b/usr/src/bindp/bindp.c
@@ -18,60 +18,39 @@
    variable BIND_ADDR.
 
    Compile on Linux with:
-   gcc -nostartfiles -fpic -shared bindp.c -o libindp.so -ldl -D_GNU_SOURCE
+   gcc -fpic -shared bindp.c -o libindp.so -ldl -D_GNU_SOURCE
    or just use make be easy:
    make
-
-   Example in bash to make inetd only listen to the localhost
-   lo interface, thus disabling remote connections and only
-   enable to/from localhost:
-
-   BIND_ADDR="127.0.0.1" BIND_PORT="49888" LD_PRELOAD=./libindp.so curl http://192.168.190.128
-
-   OR:
-   BIND_ADDR="127.0.0.1" LD_PRELOAD=./libindp.so curl http://192.168.190.128
-
-   Example in bash to use your virtual IP as your outgoing
-   sourceaddress for ircII:
-
-   BIND_ADDR="your-virt-ip" LD_PRELOAD=./bind.so ircII
-
-   Note that you have to set up your servers virtual IP first.
-
-   Add SO_REUSEPORT support within Centos7 or Linux OS with kernel >= 3.9, for the applications with multi-process support just listen one port now
-   REUSE_ADDR=1 REUSE_PORT=1 LD_PRELOAD=./libindp.so python server.py &
-   REUSE_ADDR=1 REUSE_PORT=1 LD_PRELOAD=./libindp.so java -server -jar your.jar &
-
-   email: nieyong@staff.weibo.com
-   web:   http://www.blogjava.net/yongboy
 */
 #define _GNU_SOURCE
 
 #include <stdio.h>
 #include <stdlib.h>
+#include <stddef.h>
 #include <stdint.h>
 #include <string.h>
 #include <sys/types.h>
 #include <sys/socket.h>
 #include <netinet/in.h>
 #include <dlfcn.h>
+#include <pthread.h>
 #include <errno.h>
 #include <arpa/inet.h>
 
 int debug_enabled = 0;
 
-int (*real_bind)(int, const struct sockaddr *, socklen_t);
-int (*real_connect)(int, const struct sockaddr *, socklen_t);
+static int (*real_bind)(int, const struct sockaddr *, socklen_t) = NULL;
+static int (*real_connect)(int, const struct sockaddr *, socklen_t) = NULL;
 
-in_addr_t bind_addr_saddr = 0;
-struct sockaddr_in local_sockaddr_in[] = { 0 };
+static in_addr_t bind_addr_saddr = 0;
+static struct sockaddr_in local_sockaddr_in;
 
-in_port_t bind_port_saddr = 0;
-int32_t reuse_port = 0;
-int32_t reuse_addr = 0;
-int32_t ip_transparent = 0;
+static in_port_t bind_port_saddr = 0;
+static int32_t reuse_port = 0;
+static int32_t reuse_addr = 0;
+static int32_t ip_transparent = 0;
 
-int32_t parse_int_flag(const char *flag_str, const char *flag_name) {
+static int32_t parse_int_flag(const char *flag_str, const char *flag_name) {
     if (strcmp(flag_str, "0") == 0) {
         return 0;
     } else if (strcmp(flag_str, "1") == 0) {
@@ -83,133 +62,181 @@ int32_t parse_int_flag(const char *flag_str, const char *flag_name) {
     }
 }
 
-void _init (void) {
+static pthread_once_t bindp_once = PTHREAD_ONCE_INIT;
+
+static void bindp_init_once(void) {
+    int saved_errno = errno;
     const char *err = NULL;
-    char *bind_addr_env = NULL;
-    char *bind_port_env = NULL;
-    char *reuse_addr_env = NULL;
-    char *reuse_port_env = NULL;
-    char *ip_transparent_env = NULL;
-
-    real_bind = dlsym (RTLD_NEXT, "bind");
-    if ((err = dlerror ()) != NULL) {
-        fprintf (stderr, "dlsym (bind): %s\n", err);
+    const char *bind_addr_env = NULL;
+    const char *bind_port_env = NULL;
+    const char *reuse_addr_env = NULL;
+    const char *reuse_port_env = NULL;
+    const char *ip_transparent_env = NULL;
+
+    dlerror();
+    real_bind = (int (*)(int, const struct sockaddr *, socklen_t))dlsym(RTLD_NEXT, "bind");
+    if ((err = dlerror()) != NULL) {
+        fprintf(stderr, "dlsym (bind): %s\n", err);
     }
 
-    real_connect = dlsym (RTLD_NEXT, "connect");
-    if ((err = dlerror ()) != NULL) {
-        fprintf (stderr, "dlsym (connect): %s\n", err);
+    dlerror();
+    real_connect = (int (*)(int, const struct sockaddr *, socklen_t))dlsym(RTLD_NEXT, "connect");
+    if ((err = dlerror()) != NULL) {
+        fprintf(stderr, "dlsym (connect): %s\n", err);
     }
 
-    if ((bind_addr_env = getenv ("BIND_ADDR"))) {
-        struct in_addr temp_in_addr = { 0 };
-        int inet_aton_rslt = inet_aton (bind_addr_env, &temp_in_addr);
-        local_sockaddr_in->sin_family = AF_INET;
-        local_sockaddr_in->sin_port = htons (0);
+    memset(&local_sockaddr_in, 0, sizeof(local_sockaddr_in));
+    local_sockaddr_in.sin_family = AF_INET;
+    local_sockaddr_in.sin_addr.s_addr = htonl(INADDR_ANY);
+    local_sockaddr_in.sin_port = htons(0);
+
+    if ((bind_addr_env = getenv("BIND_ADDR")) != NULL) {
+        struct in_addr temp_in_addr;
+        int inet_aton_rslt = 0;
+
+        memset(&temp_in_addr, 0, sizeof(temp_in_addr));
+        inet_aton_rslt = inet_aton(bind_addr_env, &temp_in_addr);
         if (inet_aton_rslt == 1) {
             bind_addr_saddr = temp_in_addr.s_addr;
-            local_sockaddr_in->sin_addr.s_addr = bind_addr_saddr;
+            local_sockaddr_in.sin_addr.s_addr = bind_addr_saddr;
         } else {
-            fprintf (stderr, "invalid value '%s' for variable 'BIND_ADDR'\n",
+            fprintf(stderr, "invalid value '%s' for variable 'BIND_ADDR'\n",
                 bind_addr_env);
-            local_sockaddr_in->sin_addr.s_addr = htons (0);
+            local_sockaddr_in.sin_addr.s_addr = htonl(INADDR_ANY);
         }
     }
 
-    if ((bind_port_env = getenv ("BIND_PORT"))) {
+    if ((bind_port_env = getenv("BIND_PORT")) != NULL) {
+        char *endptr = NULL;
         long temp = 0;
 
         errno = 0;
-        temp = strtol(bind_port_env, NULL, 10);
-        if (errno == 0 && temp >= 0 && temp <= 65535) {
+        temp = strtol(bind_port_env, &endptr, 10);
+        if (bind_port_env[0] != '\0' && endptr != bind_port_env &&
+            *endptr == '\0' && errno == 0 && temp >= 0 && temp <= 65535) {
             bind_port_saddr = (in_port_t)temp;
-            local_sockaddr_in->sin_port = htons (bind_port_saddr);
+            local_sockaddr_in.sin_port = htons(bind_port_saddr);
         } else {
-            fprintf (stderr, "invalid value '%ld' for variable 'BIND_PORT'\n",
-                temp);
-            local_sockaddr_in->sin_port = htons (0);
+            fprintf(stderr, "invalid value '%s' for variable 'BIND_PORT'\n",
+                bind_port_env);
+            local_sockaddr_in.sin_port = htons(0);
         }
     }
 
-    if ((reuse_addr_env = getenv ("REUSE_ADDR"))) {
-        reuse_addr = parse_int_flag (reuse_addr_env, "REUSE_ADDR");
+    if ((reuse_addr_env = getenv("REUSE_ADDR")) != NULL) {
+        reuse_addr = parse_int_flag(reuse_addr_env, "REUSE_ADDR");
     }
 
-    if ((reuse_port_env = getenv ("REUSE_PORT"))) {
-        reuse_port = parse_int_flag (reuse_port_env, "REUSE_PORT");
+    if ((reuse_port_env = getenv("REUSE_PORT")) != NULL) {
+        reuse_port = parse_int_flag(reuse_port_env, "REUSE_PORT");
     }
 
-    if ((ip_transparent_env = getenv ("IP_TRANSPARENT"))) {
-        ip_transparent = parse_int_flag (ip_transparent_env, "IP_TRANSPARENT");
+    if ((ip_transparent_env = getenv("IP_TRANSPARENT")) != NULL) {
+        ip_transparent = parse_int_flag(ip_transparent_env, "IP_TRANSPARENT");
     }
+
+    errno = saved_errno;
+}
+
+static void bindp_ensure_init(void) {
+    (void)pthread_once(&bindp_once, bindp_init_once);
+}
+
+static void __attribute__((constructor)) bindp_init(void) {
+    bindp_ensure_init();
 }
 
-unsigned short get_address_family(const struct sockaddr *sk) {
-    /*
-        As defined in linux/socket.h ,__kernel_sa_family_t is 2 bytes wide.
-        We read the first two bytes of sk without using cast to protocol families
-    */
-    unsigned short _pf = *((const unsigned short*) sk);
-    return _pf;
+static sa_family_t get_address_family(const struct sockaddr *sk, socklen_t sl) {
+    sa_family_t pf = AF_UNSPEC;
+
+    if (sk == NULL || sl < (socklen_t)sizeof(sa_family_t)) {
+        return AF_UNSPEC;
+    }
+    memcpy(&pf, (const char *)sk + offsetof(struct sockaddr, sa_family), sizeof(pf));
+    return pf;
 }
 
+static void apply_inet_sockopts(int fd) {
+    int saved_errno = errno;
+
+    if (reuse_addr) {
+        (void)setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &reuse_addr,
+            (socklen_t)sizeof(reuse_addr));
+    }
 
-int bind (int fd, const struct sockaddr *sk, socklen_t sl) {
-    unsigned short _pf = get_address_family(sk);
-    switch (_pf) {
+#ifdef SO_REUSEPORT
+    if (reuse_port) {
+        (void)setsockopt(fd, SOL_SOCKET, SO_REUSEPORT, &reuse_port,
+            (socklen_t)sizeof(reuse_port));
+    }
+#endif
+
+    if (ip_transparent) {
+        (void)setsockopt(fd, SOL_IP, IP_TRANSPARENT, &ip_transparent,
+            (socklen_t)sizeof(ip_transparent));
+    }
+
+    errno = saved_errno;
+}
+
+int bind(int fd, const struct sockaddr *sk, socklen_t sl) {
+    sa_family_t pf = AF_UNSPEC;
+
+    bindp_ensure_init();
+    if (real_bind == NULL) {
+        errno = ENOSYS;
+        return -1;
+    }
+
+    pf = get_address_family(sk, sl);
+    switch (pf) {
         case AF_INET:
         {
-            static struct sockaddr_in *lsk_in;
-
-            /*
-             * We intentionally discard the const qualifier as we do indeed
-             * change the pointed-to memory of sk later on.
-             *
-             * TODO: Modifying a const pointer is a horrible idea. Is there
-             * some reason we can't copy sk to a non-const struct, modify it,
-             * and pass that to real_bind?
-             *
-             * We also don't have to worry about alignment here because sk
-             * actually contains a sockaddr_in when the address family is
-             * AF_INET.
-             */
-#pragma GCC diagnostic push
-#pragma GCC diagnostic ignored "-Wcast-qual"
-#pragma GCC diagnostic ignored "-Wcast-align"
-            lsk_in = (struct sockaddr_in *)sk;
-#pragma GCC diagnostic pop
+            struct sockaddr_in local_sk;
+
+            if (sl < (socklen_t)sizeof(struct sockaddr_in)) {
+                return real_bind(fd, sk, sl);
+            }
+
+            memcpy(&local_sk, sk, sizeof(local_sk));
 
             if (debug_enabled) {
-                char original_ip [INET_ADDRSTRLEN];
+                char original_ip[INET_ADDRSTRLEN];
                 int original_port = 0;
-                char *l_bind_addr = NULL;
-                char *l_bind_port = NULL;
-
-                inet_ntop(AF_INET,&(lsk_in->sin_addr),original_ip,INET_ADDRSTRLEN);
-                original_port = ntohs(lsk_in->sin_port);
-                l_bind_addr = getenv ("BIND_ADDR");
-                l_bind_port = getenv ("BIND_PORT");
+                const char *l_bind_addr = NULL;
+                const char *l_bind_port = NULL;
+
+                (void)inet_ntop(AF_INET, &local_sk.sin_addr, original_ip,
+                    INET_ADDRSTRLEN);
+                original_port = (int)ntohs(local_sk.sin_port);
+                l_bind_addr = getenv("BIND_ADDR");
+                l_bind_port = getenv("BIND_PORT");
                 printf("[-] LIB received AF_INET bind request\n");
                 if (l_bind_addr && l_bind_port) {
-                    printf("[-] Changing %s:%d to %s:%s\n" , original_ip,original_port,l_bind_addr,l_bind_port);
+                    printf("[-] Changing %s:%d to %s:%s\n",
+                        original_ip, original_port, l_bind_addr, l_bind_port);
                 } else if (l_bind_addr) {
-                    printf("[-] Changing %s to %s\n" , original_ip,l_bind_addr);
+                    printf("[-] Changing %s to %s\n", original_ip, l_bind_addr);
                     printf("[-] AF_INET: Leaving port unchanged\n");
                 } else if (l_bind_port) {
-                    printf("[-] Changing %d to %s\n" ,original_port,l_bind_port);
+                    printf("[-] Changing %d to %s\n", original_port, l_bind_port);
                     printf("[-] AF_INET: Leaving ip unchanged\n");
                 } else {
                     printf("[!] AF_INET: Leaving request unchanged\n");
                 }
             }
 
-            if (bind_addr_saddr)
-                lsk_in->sin_addr.s_addr = bind_addr_saddr;
+            if (bind_addr_saddr) {
+                local_sk.sin_addr.s_addr = bind_addr_saddr;
+            }
 
-            if (bind_port_saddr)
-                lsk_in->sin_port = htons (bind_port_saddr);
+            if (bind_port_saddr) {
+                local_sk.sin_port = htons(bind_port_saddr);
+            }
 
-            break;
+            apply_inet_sockopts(fd);
+            return real_bind(fd, (const struct sockaddr *)&local_sk,
+                (socklen_t)sizeof(local_sk));
         }
 
         case AF_UNIX:
@@ -219,10 +246,6 @@ int bind (int fd, const struct sockaddr *sk, socklen_t sl) {
             }
             break;
 
-        /*
-            Other families handling
-        */
-
         default:
             if (debug_enabled) {
                 printf("[!] LIB received unmanaged address family\n");
@@ -230,57 +253,36 @@ int bind (int fd, const struct sockaddr *sk, socklen_t sl) {
             break;
     }
 
-    /*
-        FIXME: Be careful when using setsockopt
-        Is it valid to use these options for AF_UNIX?
-        Must be checked
-    */
-
-    if (reuse_addr) {
-        setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &reuse_addr, sizeof(reuse_addr));
-    }
+    return real_bind(fd, sk, sl);
+}
 
-#ifdef SO_REUSEPORT
-    if (reuse_port) {
-        setsockopt(fd, SOL_SOCKET, SO_REUSEPORT, &reuse_port, sizeof(reuse_port));
-    }
-#endif
+int connect(int fd, const struct sockaddr *sk, socklen_t sl) {
+    sa_family_t pf = AF_UNSPEC;
 
-    if (ip_transparent) {
-        setsockopt(fd, SOL_IP, IP_TRANSPARENT, &ip_transparent, sizeof(ip_transparent));
+    bindp_ensure_init();
+    if (real_connect == NULL) {
+        errno = ENOSYS;
+        return -1;
     }
 
-    return real_bind (fd, sk, sl);
-}
-
-int connect (int fd, const struct sockaddr *sk, socklen_t sl) {
-    unsigned short _pf = get_address_family(sk);
-    if (_pf == AF_INET) {
-        /*
-            the default behavior of connect function is that when you
-            don't specify BIND_PORT environmental variable it sets port 0 for
-            the local socket. OS network stack will choose a random number
-            for the port in this case and also in the case of duplicate port
-            numbers for client sockets
-        */
+    pf = get_address_family(sk, sl);
+    if (pf == AF_INET && sl >= (socklen_t)sizeof(struct sockaddr_in)) {
         if (debug_enabled) {
             printf("[-] connect(): AF_INET connect() call, binding to local address\n");
         }
 
-        if (bind_addr_saddr || bind_port_saddr) {
-            bind (fd, (struct sockaddr *)local_sockaddr_in, sizeof (struct sockaddr));
+        if ((bind_addr_saddr || bind_port_saddr) && real_bind != NULL) {
+            int saved_errno = errno;
+            apply_inet_sockopts(fd);
+            (void)real_bind(fd, (const struct sockaddr *)&local_sockaddr_in,
+                (socklen_t)sizeof(local_sockaddr_in));
+            errno = saved_errno;
         }
-        return real_connect (fd, sk, sl);
-
-    } else {
-        if (debug_enabled) {
-            printf("[-] connect(): ignoring to change local address for non AF_INET socket\n");
-        }
-        return real_connect (fd, sk, sl);
+        return real_connect(fd, sk, sl);
     }
-}
 
-int main(__attribute__((unused)) int argc,
-    __attribute__((unused)) char **argv) {
-    return 0;
+    if (debug_enabled) {
+        printf("[-] connect(): ignoring to change local address for non AF_INET socket\n");
+    }
+    return real_connect(fd, sk, sl);
 }
```

---

### 7. `msgcollector.patch` — Verdict: `NEEDS-CHANGE`

#### A. 204-Repository Caller Audit & `SafeTextBrowser` Verification
- Audited every `--identifier`, `IDENTIFIER=`, `progressbaridx`, `--forget`, `--forgetwaitcli`, and `--status` caller across all **204 repositories** in `/srv/qubes-lab/repos/`:
  - All `IDENTIFIER` values (`torbrowser`, `mullvadbrowser`, `i2pbrowser`, `torbrowser-downloader`, `mullvadbrowser-downloader`, `i2pbrowser-downloader`, `systemcheck`, `test`) and all `progressbaridx` values (`/proc/sys/kernel/random/uuid`) match `check_is_alpha_numeric` (`^[0-9a-zA-Z_-]+$`) and pass `unicode-show`. Zero caller regressions.
- Verified `SafeTextBrowser` in `usr/libexec/msgcollector/tb_updater_gui.py`: `QtWidgets` is imported on line 31 (`from PyQt5 import QtCore, QtGui, QtWidgets`), `SafeTextBrowser.loadResource(self, resource_type, url)` matches `generic_gui_message.py` and `msgdispatcher_dispatch_x.py` verbatim, and `one-time-popup.py` uses plain `QtWidgets.QLabel` rather than `QTextBrowser`.

#### B. Missed Unvalidated `${progressbaridx}` Path in `collector()` (`--progressbartitlex`)
- In `usr/libexec/msgcollector/msgcollector` (lines 576–580), `collector()` writes:
  ```bash
  printf '%s\n' "${progressbartitlex}" > "${msgcollector_run_dir}/${identifier}_${progressbaridx}_progressbartitlex"
  ```
  **before** lines 663/694 validate `${progressbaridx}` (and even when neither `--progressx` nor `--progressbarx` is passed). Passing `--identifier a --progressbaridx 'sub/../../escaped' --progressbartitlex 'TRAVERSED'` writes outside `msgcollector_run_dir` whenever `a_sub` exists (and triggers the unhandled `ERR` trap banner on `../escaped` instead of `die 4`):
  ```text
  lane-e1:     FAIL (created /tmp/msgc_adv/escaped_progressbartitlex outside msgcollector_run_dir!)
  replacement: PASS (rejected invalid progressbaridx in --progressbartitlex; no outside write)
  ```
- **Fix:** Add `if ! msgcollector_check "${progressbaridx}"; then die 4 "Variable 'progressbaridx' is empty or invalid."; fi` at the start of the `if [ -n "${progressbartitlex}" ]; then` block.

#### C. Exact Minimal Replacement Diff (`msgcollector` against `1bce9db1eaca`)
```diff
diff --git a/usr/libexec/msgcollector/msgcollector b/usr/libexec/msgcollector/msgcollector
index bf6c01a..d5d912b 100755
--- a/usr/libexec/msgcollector/msgcollector
+++ b/usr/libexec/msgcollector/msgcollector
@@ -574,6 +574,9 @@ collector() {
 
    ## {{ --progressbartitlex
    if [ -n "${progressbartitlex}" ]; then
+      if ! msgcollector_check "${progressbaridx}"; then
+         die 4 "Variable 'progressbaridx' is empty or invalid."
+      fi
       ## variable $progressbartitlex exists
       progressbartitlex="$(sanitize-string -- nolimit "${progressbartitlex}")"
       printf '%s\n' "${progressbartitlex}" > "${msgcollector_run_dir}/${identifier}_${progressbaridx}_progressbartitlex"
@@ -787,6 +790,9 @@ return_status() {
 
    ## {{ --progressbarxrunning
    if [ "${progressbarxrunning}" = "1" ]; then
+      if ! msgcollector_check "${progressbaridx}"; then
+         die 4 "Variable progressbaridx is empty or invalid."
+      fi
       if [ -f "${msgcollector_run_dir}/${identifier}_${progressbaridx}_yadprogresspid" ]; then
          ## || true to prevent race condition
          yad_progress_pid="$(cat -- "${msgcollector_run_dir}/${identifier}_${progressbaridx}_yadprogresspid")" || true
@@ -810,6 +816,9 @@ return_status() {
 
    ## {{ --progressbarxprogresstxtexisting
    if [ "${progressbarxprogresstxtexisting}" = "1" ]; then
+      if ! msgcollector_check "${progressbaridx}"; then
+         die 4 "Variable progressbaridx is empty or invalid."
+      fi
       if [ -f "${msgcollector_run_dir}/${identifier}_${progressbaridx}_progresstxt" ]; then
          exit 0
       else
@@ -859,6 +868,14 @@ return_status_file() {
 forget() {
    trap "error_handler" ERR
 
+   if ! msgcollector_check "${identifier}"; then
+      printf '%s\n' "${BASH_SOURCE[0]} ERROR: variable 'identifier' is empty or invalid."
+      exit 1
+   fi
+   if [ -n "${progressbaridx}" ] && ! msgcollector_check "${progressbaridx}"; then
+      die 4 "Variable 'progressbaridx' is empty or invalid."
+   fi
+
    ## & disown to prevent long waiting.
    ## Setting progress to 100, so any eventually still open progress bars get closed.
    ## Deactivated.
@@ -871,11 +888,8 @@ forget() {
       "${msgcollector_run_dir}/${identifier}_titlex"
       "${msgcollector_run_dir}/${identifier}_passivepopupqueuextitle"
       "${msgcollector_run_dir}/${identifier}_passivepopupqueuextype"
-      "${msgcollector_run_dir}/${identifier}_${progressbaridx}_progressbartitlex"
       "${msgcollector_run_dir}/${identifier}_typecli"
       "${msgcollector_run_dir}/${identifier}_typex"
-      "${msgcollector_run_dir}/${identifier}_${progressbaridx}_progressbarx_done"
-      "${msgcollector_run_dir}/${identifier}_${progressbaridx}_progressbarx"
       "${msgcollector_run_dir}/${identifier}_passivepopupqueuex_done"
       "${msgcollector_run_dir}/${identifier}_passivepopupqueuex"
       "${msgcollector_run_dir}/${identifier}_messagex_done"
@@ -887,6 +901,13 @@ forget() {
       "${msgcollector_run_dir}/${identifier}_forceactive"
       "${msgcollector_run_dir}/${identifier}_parenttty"
    )
+   if [ -n "${progressbaridx}" ]; then
+      file_list+=(
+         "${msgcollector_run_dir}/${identifier}_${progressbaridx}_progressbartitlex"
+         "${msgcollector_run_dir}/${identifier}_${progressbaridx}_progressbarx_done"
+         "${msgcollector_run_dir}/${identifier}_${progressbaridx}_progressbarx"
+      )
+   fi
 
    ## Better not deleting
    ## "${msgcollector_run_dir}/${identifier}_${progressbaridx}_parentpid"
@@ -907,6 +928,11 @@ forget() {
 forgetwaitcli() {
    trap "error_handler" ERR
 
+   if ! msgcollector_check "${identifier}"; then
+      printf '%s\n' "${BASH_SOURCE[0]} ERROR: variable 'identifier' is empty or invalid."
+      exit 1
+   fi
+
    local file_list=(
       "${msgcollector_run_dir}/${identifier}_waitmessagecli_done"
       "${msgcollector_run_dir}/${identifier}_waitmessagecli"
diff --git a/usr/libexec/msgcollector/tb_updater_gui.py b/usr/libexec/msgcollector/tb_updater_gui.py
index 8412ed2..b2602f1 100755
--- a/usr/libexec/msgcollector/tb_updater_gui.py
+++ b/usr/libexec/msgcollector/tb_updater_gui.py
@@ -33,6 +33,20 @@ from guimessages.check_display import exit_if_no_gui
 from sanitize_string.sanitize_string_lib import sanitize_string
 
 
+class SafeTextBrowser(QtWidgets.QTextBrowser):
+    """
+    Defense-in-depth QTextBrowser that refuses to load ANY resource.
+
+    Messages are rendered via setText()/setHtml() from caller-constructed
+    HTML. Refusing every resource load guarantees a message can never trigger
+    a network or filesystem fetch (e.g. '<img src="http://...">'), matching
+    generic_gui_message.py and msgdispatcher_dispatch_x.py.
+    """
+
+    def loadResource(self, resource_type, url):
+        return None
+
+
 def signal_handler(sig, frame):
     sys.exit(128 + sig)
 
@@ -53,7 +67,7 @@ class GuiMessage(QtWidgets.QDialog):
         self.i_label = QtWidgets.QLabel(self)
         self.label = QtWidgets.QLabel(self)
         self.version_group = QtWidgets.QGroupBox(self)
-        self.text = QtWidgets.QTextBrowser(self)
+        self.text = SafeTextBrowser(self)
         self.button_box = QtWidgets.QDialogButtonBox(self)
 
         self.setup_ui()
```

---

## Round-2 Addendum (lane-e1-round2, 2026-12-09)

- **Reviewer:** `gemini/gemini-4-carbon` (independent Round-2 re-verification)
- **Reviewed Target (Read-Only):** `/srv/qubes-lab/runs/expansion-20261209/lane-e1-round2/` (`SUMMARY.md`, `SHA256SUMS.txt`, `patches/SHA256SUMS.txt`, `patches/*.patch`)
- **Overall Round-2 Verdict:** **`7 / 7 PASS`**

### Independent Verification Performed
1. **Digest & Tree Integrity:** Verified both `patches/SHA256SUMS.txt` (`7/7 OK`) and top-level `SHA256SUMS.txt` (`49/49 OK`), and applied all 7 patches via `git am --whitespace=error` onto fresh `git clone --no-hardlinks` checkouts of `/srv/qubes-lab/repos/<repo>` at `origin/HEAD` inside `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-e1/r2-verify/`.
2. **Claim & Scope Calibration (`SUMMARY.md`):** Confirmed all 7 entries are placed in `02-outside-threat-model-worth-fixing` (`0` QSB), evidence tiers are accurately labeled as Debian 13 container / sanitizer tests rather than live Qubes VM traces, `tor-control-panel` makes no unverified Tor command-execution claim and scopes the defect to `1:8.9-1`, and `bindp` and `msgcollector` carry explicit `no security impact demonstrated` scope notes.
3. **Per-Patch Combined Hunk & Live Regression Verification (`7 / 7 PASS`):**

| # | Patch File (`Base SHA`) | SHA-256 (`patches/SHA256SUMS.txt`) | Combined Round-2 Verification Summary | Verdict |
|---:|---|---|---|---|
| 1 | `tor-control-panel.patch` (`1c65cc0f0bb1`) | `ef26fde3dd04a9baa9c7c5bb7e5b7479a5f8f45fd45da1af662ba79c642a998f` | `unicode-show` invoked without `--`, `exit 1` enforced on both validation gates, `open(..., newline="")` rejects bare `<CR>` while permitting `	`, `ClientTransportPlugin`/`Bridge` checked against `tcpl_bridge_transport_dict` before clearing disabled bridge state, and trailing-space custom bridges round-trip cleanly via `leaprun tcp-write-torrc` (`UseBridges` guards `any(b.strip() != "" ...)`). | **`PASS`** |
| 2 | `setup-wizard-dist.patch` (`4aaa572d68a2`) | `367dc56d7049639dfd8738c1374635004fa62b9588f7edd77972dbe4e73e58b5` | `postinst` sets `root:root` + `1777` and `usr/lib/tmpfiles.d/setup-wizard-dist.conf` (`d /var/cache/setup-dist/status-files 1777 root root -`) upgrades persistent Qubes AppVM `bind-dirs` on boot; `dpkg-buildpackage`, `dpkg -i`, `systemd-tmpfiles`, and `privleapd` `leaprun setup-dist-done` suite pass (`exit=0`). | **`PASS`** |
| 3 | `tb-starter.patch` (`407b1334d558`) | `7b16d8e89434c52dfce686e9fd509f1e7d8416e7f352e50fa50378b0e42798bd` | `remount-exec` uses `O_DIRECTORY|O_NOFOLLOW` + owner checks + `ctypes` `open_tree`/`mount_setattr`/`move_mount` (`AT_EMPTY_PATH`), preserves `MOUNT_ATTR_RDONLY`, records `0/20` unintended mounts in 20-trial concurrent `renameat2(RENAME_EXCHANGE)` race, and `check_noexec_do()` uses `findmnt ... | tail -n1` (`exit=0`). | **`PASS`** |
| 4 | `tb-updater.patch` (`8616b1fbbd6e`) | `16f369bda85947e54a4d842832f12e3f299c82a93587282d0aa492d0b8ad939e` | Minimal `+43/-12` diff drops unneeded wrapper/copy hunks while enforcing `0755 root:root` `resume-stash` via `tmpfiles.d` and startup `ensure_stash_dir`, non-recursive leaf `chown --no-dereference` / `chmod 0700`, and `wl_sock` `mountpoint --nofollow` + `umount2(..., UMOUNT_NOFOLLOW)`; passes all 4 upstream `tb-updater-tests-sandbox-resume` scenarios and all 6 `unit_test` cases (`exit=0`). | **`PASS`** |
| 5 | `open-link-confirmation.patch` (`064fb33cfbbf`) | `8e787f8d0b2dc062903f1c9460ae74b1a021c703d75253ac1e6780cce97d52e1` | `has_nonempty_arg` prevents 128+ leading newlines from skipping Kicksecure confirmation, trims leading display whitespace, and replaces `<`/`>` with `_` before `sanitize-string` so `HTMLParser` never hides trailing URLs or arguments (`exit=0`). | **`PASS`** |
| 6 | `bindp.patch` (`138e5d848a08`) | `d96bd9adc80dd4e22760267334d7eb19ade8ee34a2913b7d8e741d9bf136d147` | Minimal diff preserves all 47 upstream header lines, drops only `-nostartfiles` in `Makefile`, exports only `bind`/`connect`/`debug_enabled`, initializes via `pthread_once` (`DT_NEEDED` early constructor binds `127.0.0.1`), keeps `REUSE_ADDR`/`REUSE_PORT` active on `AF_INET6` (verified dual `[::1]` bind) while skipping `setsockopt` on `AF_UNIX` and preserving `errno`, and compiles warning-free under GCC & Clang `-Wall -Wextra -Werror -Wpedantic -fsanitize=address,undefined` and `Makefile` `-Werror` (`exit=0`). | **`PASS`** |
| 7 | `msgcollector.patch` (`1bce9db1eaca`) | `f5dbeceb0e67867ed21ecfe5e44b5725dc72561f4195fed8d6ae3814774da7c7` | Minimal single-file `+29/-3` diff enforces `msgcollector_check` across all 5 unvalidated `--identifier` / `--progressbaridx` paths (`forget`, `forgetwaitcli`, `--progressbartitlex`, `--progressbarxrunning`, `--progressbarxprogresstxtexisting`) and drops the ineffective PyQt5 `SafeTextBrowser` hunk (`exit=0`). | **`PASS`** |

---

## Round-3 Addendum (lane-e1-round3, 2026-12-09)

- **Reviewer:** `gemini/gemini-4-carbon` (independent Round-3 re-verification)
- **Reviewed Target (Read-Only):** `/srv/qubes-lab/runs/expansion-20261209/lane-e1-round3/patches/` (`SHA256SUMS.txt`, `*.patch`)
- **Overall Round-3 Verdict:** **`7 / 7 PASS`**

### Verification Summary
1. **Digest & Diff Audit:** `lane-e1-round3/patches/SHA256SUMS.txt` verified (`7/7 OK`). Confirmed via `cmp -s` that `tor-control-panel.patch` (`ef26fde3dd04...`), `setup-wizard-dist.patch` (`367dc56d7049...`), `open-link-confirmation.patch` (`8e787f8d0b2d...`), `bindp.patch` (`d96bd9adc80d...`), and `msgcollector.patch` (`f5dbeceb0e67...`) are byte-identical to `lane-e1-round2/patches/`, and confirmed via `diff -u` that `tb-starter.patch` (`13ce83a7693cc501581bd800eb2b429855239af1a7e47ed8ab1dd81a12879f6f`) and `tb-updater.patch` (`24e5c8d69cfbee794079d0fc26228bbdc9c861729b540bfd450ea46eea7093ac`) change only `python3 -Bsu` to `python3 -I -Bu` (isolated mode, omitting caller `cwd` `""` from `sys.path[0]`).
2. **Clean Application (`git am --whitespace=error`):** All 7 patches applied cleanly onto fresh `git clone --no-hardlinks` checkouts of `origin/HEAD` in `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-e1/r3-verify/`.
3. **Live Poisoned-`cwd` & Full Suite Execution (`exit=0`):**
   - Executed both `remount-exec` (`tb-starter`) and `umount_nofollow` (`tb-updater`) from a poisoned working directory containing a trap `ctypes.py`: both ignored `cwd` and succeeded cleanly under `python3 -I -Bu`.
   - Re-ran the full `tb-starter` container suite (`strace` `AT_EMPTY_PATH`, `MOUNT_ATTR_RDONLY` preservation, stacked-mount `check_noexec_do()`, and 20-trial concurrent `renameat2(RENAME_EXCHANGE)` race `0/20` unintended) and the full `tb-updater` container suite (pre-upgrade `resume-stash` migration, `wl_sock` symlink `umount` guard, all 4 upstream `tb-updater-tests-sandbox-resume` scenarios, and all 6 upstream `unit_test` cases): both passed (`TEST PASS`, `exit=0`).
