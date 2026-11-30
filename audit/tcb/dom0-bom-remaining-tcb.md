# Qubes OS 4.3.2 Dom0 TCB Security Audit: Final 7 Qubes-Owned `dom0` BOM Packages

> **Second review pass (30 November 2026):** first-pass notes. In the [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md), none of the DOM0-BOM and DOM0-REM items is inside the Qubes threat model, and DOM0-BOM-08 is retracted.

**Audit Date:** 2026-11-30  
**Auditor:** Senior Qubes OS Security Researcher (`google/gemini-4-carbon`)  
**Target Environment:** Remote AWS Lab `<redacted-ip>` (`/srv/qubes-lab/tcb/dom0-bom-repos/` + live Qubes OS 4.3.2 `dom0` verification)  

### Audited Repositories & Live `dom0` Package Versions
1. `qubes-rpm-oxide/` — commit `7d453a2` (`0.2.9`), live `dom0`: `qubes-rpm-oxide-0.2.9-1.fc41.x86_64` (5,303 LOC)
2. `qubes-fwupd/` — commit `78180e9` (`2.0.16-3`), live `dom0`: `fwupd-qubes-dom0-2.0.16-3.fc41.noarch` (1,580 patch LOC + 1,191 installed Python LOC)
3. `qubes-desktop-linux-common/` — commit `992d022` (`4.4.0`), live `dom0`: `qubes-desktop-linux-common-4.3.1-1.fc41.noarch` (8,953 LOC)
4. `qubes-notification-proxy/` + `qubes-notification-dom0/` — commit `b8c3dd9` (`1.2.0`), live `dom0`: `qubes-notification-daemon-1.1.2-1.fc41.x86_64` (3,568 Rust LOC + live RPC/policy config)
5. `qubes-desktop-linux-menu/` — commit `621a773` (`1.2.11`), live `dom0`: `qubes-desktop-linux-menu-1.2.11-1.fc41.noarch` (8,475 LOC)
6. `qubes-manager/` — commit `d7d1016` (`4.4.0`), live `dom0`: `qubes-manager-4.3.25-1.fc41.noarch` (21,852 LOC)
7. `qubes-core-admin-addon-whonix/` — commit `cc2b368` (`4.4.0`), live `dom0`: `qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch` (646 LOC)

---

## 1. Executive Summary

We performed a complete, line-by-line source-code security audit of all **7 remaining Qubes-owned `dom0`-boundary TCB repositories** (**51,568 total source/config/patch lines**, including every Rust, C FFI, Python, shell, Qt `.ui`, Glade, RPM spec, and qrexec policy file), cross-checked directly against the live Qubes OS 4.3.2 `dom0` filesystem and `/etc/qubes/policy.d/90-default.policy`.

### Summary Counts
- **Total Verified Findings:** **9**
  - **Tier 1 — In-Qubes-Threat-Model Security Bugs (Untrusted AppVM / UpdateVM / Backup -> `dom0`, or Silent Clearnet Tor-Bypass Leak):** **5 findings** (**2 HIGH**, **3 MEDIUM**)
  - **Tier 2 — Defense-in-Depth, Hardening, & Specification Correctness Bugs (Non-QSB, Worth Fixing Upstream):** **4 findings** (**2 MEDIUM**, **2 LOW**)
- **Subsystems Audited & Verified Clean Against Primary `dom0` Compromise Classes:** **4 major subsystems** (`qubes-rpm-oxide` cryptographic RPM canonicalization, `qubes-desktop-linux-common` `.desktop`/icon sanitization, `qubes-desktop-linux-menu` GTK3/Pango menu rendering, and `qubes-notification-proxy` markup/image/badge isolation) documented in Section 4 with exact `file:line` citations.

### Ranked Findings Table (Most Critical First)

| ID | Severity | Threat-Model Tier | Package (Runs In) | Exact `file:line` Citation | Default Qubes 4.3.2 Reachability & Plain-English Impact |
|---|---|---|---|---|---|
| **DOM0-BOM-01** | **HIGH** | **Tier 1 (In Threat Model)** | `qubes-core-admin-addon-whonix` (`dom0` `qubesd`) | `qubeswhonix/__init__.py:277-287` (vs `203-220`, `221-255`, `55`, `88`); `80-whonix.policy:35-48` | **Default Qubes 4.3.2.** Switching an existing AppVM's template to `whonix-workstation-18` (via Qube Manager, Template Switcher, Qube Settings, or `qvm-prefs`) adds `@tag:anon-vm` **without** calling `set_ws_netvm()` or `set_ws_dispvm()`, leaving the Whonix-Workstation silently attached to clearnet `sys-firewall` and clearnet `default-dvm` with zero warning. |
| **DOM0-BOM-02** | **HIGH** | **Tier 1 (In Threat Model)** | `qubes-notification-proxy` (`dom0` GUI session) | `src/bin/notification-proxy-server.rs:35-38, 130-176`; `src/lib.rs:57, 370, 641-657`; `90-default.policy:68` | **Default Qubes 4.3.2 (`@anyvm -> dom0 allow`).** Any untrusted AppVM can pipeline `16 MiB` frames to `qubes.Notifications`; the server spawns unbounded `tokio::task::spawn_local` tasks with no concurrency semaphore, no `bincode` size limit, and no cap on `untrusted_actions` count, exhausting `dom0` session RAM, `dbus-daemon`, and `xfce4-notifyd`. |
| **DOM0-BOM-03** | **MEDIUM** | **Tier 1 (In Threat Model)** | `qubes-manager` (`dom0` `qvm-template-gui`) | `qubesmanager/qvm_template_gui.py:174, 214, 623-625, 725, 802-806`; `qubesadmin/tools/qvm_template.py:626-631, 686-688` | **Default Qubes 4.3.2.** Untrusted `UpdateVM` `description` and `stderr` from `qubes.TemplateSearch` are unvalidated and concatenated into `<b>...</b>` Qt Rich-Text HTML in `QLabel`, `QTextEdit.setHtml()`, and `QMessageBox`, enabling `dom0` UI spoofing and `libQt6Svg`/`QImageReader` local-file/pixmap memory abuse via `<img src=...>`. |
| **DOM0-BOM-04** | **MEDIUM** | **Tier 1 (In Threat Model)** | `qubes-fwupd` (`dom0` `qubes-fwupdmgr`) | `qubes_fwupdmgr.py:570, 576`; `qubes_fwupd_update.py:98-101`; `qubes_fwupd_heads.py:55-72, 127` | **Default package (`update-heads --whonix` CLI).** `heads_update()` passes `whonix=whonix` for metadata download (line 570) but omits `whonix=whonix` when downloading the firmware `.cab` (line 576), reverting to clearnet `sys-firewall` and leaking the user's real IP and ThinkPad/Heads model; also skips `fwupdmgr refresh` anti-rollback and `jcat-tool verify`. |
| **DOM0-BOM-05** | **MEDIUM** | **Tier 1 (In Threat Model)** | `qubes-manager` (`dom0` `qubes-backup-restore`) | `qubesmanager/restore.py:80-82, 210, 235, 267-268, 285-290`; `ui/restoredlg.ui:226, 260` | **Default Qubes 4.3.2 (including `verify_only` mode).** Untrusted backup archive `tar` errors, log messages, and exceptions are wrapped unescaped inside `<b><font color="red">...</font></b>` and rendered as Qt Rich-Text HTML in `dom0` `QTextEdit` and `QMessageBox`. |
| **DOM0-BOM-06** | **MEDIUM** | **Tier 2 (Hardening)** | `qubes-fwupd` (`dom0` `fwupd_receive_updates.py`) | `0011-qubes-replace-PGP-with-PKCS-7-verification.patch:103-170`; `fwupd_receive_updates.py:45, 70-137, 214-223` | **Non-QSB / Hardening.** `_p7b_verification()` streams unbounded metadata/`.p7b` files from `UpdateVM`, reads whole files into `dom0` RAM via `f.read()`, verifies with OpenSSL `cms -verify -inform PEM` (which ignores trailing bytes after `-----END ...-----`), and imports the uncanonicalized file into `libjcat`/`libgnutls`. |
| **DOM0-BOM-07** | **MEDIUM** | **Tier 2 (Hardening)** | `qubes-desktop-linux-common` (`dom0` `qubes.SyncAppMenus`) | `qubesappmenus/qubes.SyncAppMenus.policy:6`; `qubesappmenus/receive.py:58-59, 321-358` | **Non-QSB / Resource Hardening.** `qubes.SyncAppMenus` is `@anyvm dom0 allow` with `appmenus_line_count = 100000`, allowing a compromised AppVM to trigger tens of thousands of sequential `qubes.GetImageRGBA` + `gm convert` processes and up to `2048x2048` PNG writes in `dom0`. |
| **DOM0-BOM-08** | **LOW** | **Tier 2 (Hardening)** | `qubes-manager` (`dom0` `utils.py` / `mount_for_backup.sh`) | `qubesmanager/utils.py:458-485`; `backup_utils.py:105`; `mount_for_backup.sh:8, 20-29` | **Non-QSB / Hardening.** `get_path_from_vm()` relies on `assert '../' not in untrusted_path` (disabled under `python -O`, misses trailing `/..`, and raises `AssertionError` instead of `ValueError`). Dead script `mount_for_backup.sh` uses unquoted `$1`/`$2` with `sudo`. |
| **DOM0-BOM-09** | **LOW** | **Tier 2 (Correctness)** | `qubes-rpm-oxide` & `qubes-notification-proxy` | `openpgp-parser/src/signature.rs:261-270, 372-383`; `rpm-writer/src/lib.rs:249`; `rpm-crypto/src/transaction.rs:92`; `src/maps.rs:61-65, 101` | **Non-QSB / Correctness.** (a) `SUBPACKET_SIG_EXPIRATION_TIME` (relative seconds in RFC 4880 §5.2.3.10) is compared against Unix epoch, falsely rejecting expiring signatures (not a bypass); (b) v3 future timestamp unchecked; (c) `RPMSIGTAG_RSAHEADER` hardcoded for EdDSA/DSA; (d) `Maps` `assert_eq!` panics per-VM proxy on duplicate `replaces_id`. |

---

## 2. Detailed Tier 1 Findings (In Qubes OS 4.3.2 Threat Model)

### DOM0-BOM-01 [HIGH]: `qubes-core-admin-addon-whonix` Template-Switch & Feature-Set Handlers Omit NetVM/DispVM and Tag Enforcement, Causing Silent Clearnet Leaks

- **Exact Locations:**
  - `/srv/qubes-lab/tcb/dom0-bom-repos/qubes-core-admin-addon-whonix/qubeswhonix/__init__.py:51-58, 82-90, 203-255, 277-287` (verified identical in live `dom0` `/usr/lib/python3.13/site-packages/qubeswhonix/__init__.py:277-283`)
  - `/srv/qubes-lab/tcb/dom0-bom-repos/qubes-core-admin-addon-whonix/qubes-rpc-policy/80-whonix.policy:32-48`
  - Cross-checked GUI callers in `qubes-manager`: `qubesmanager/qube_manager.py:987-1007` (vs `1022-1037`), `qubesmanager/template_manager.py:247-288`, `qubesmanager/settings.py:317-320, 708-709, 879-903`.
- **Plain-English Impact:** When a Qubes user switches an existing AppVM's template (for example from `fedora-41` or `debian-12`) to `whonix-workstation-18` using Qube Manager, Qubes Template Switcher, Qube Settings, or `qvm-prefs`, `dom0` tags the qube as an anonymous Whonix qube (`anon-vm`) **without** switching its `netvm` to `sys-whonix` or its `default_dispvm` to `whonix-workstation-18-dvm`, and without displaying any warning. The Whonix-Workstation qube remains wired directly to clearnet `sys-firewall` and clearnet `default-dvm`.
- **Root Cause & Code Trace:**
  1. When a brand-new qube is created on `whonix-workstation-18`, `on_domain_add()` (`qubeswhonix/__init__.py:203-220`) runs all three steps:
     ```python
     self.apply_tags_and_features(vm)
     ...
     if vm.features.check_with_template("whonix-ws", None):
         self.set_ws_netvm(app, vm)
         self.set_ws_dispvm(app, vm)
     ```
  2. By contrast, when an existing AppVM's `template` property is changed to `whonix-workstation-18`, `on_property_set_template()` (`qubeswhonix/__init__.py:277-287`) **only** updates tags and omits `set_ws_netvm()` and `set_ws_dispvm()`:
     ```python
     @qubes.ext.handler(
         "property-set:template",
         "property-reset:active_template",
     )
     def on_property_set_template(
         self, vm, event, name, newvalue=None, oldvalue=None
     ):
         """Add tags to AppVMs that become based upon Whonix."""
         self.apply_tags_and_features(vm)
     ```
  3. None of the `dom0` GUI tools catch this either:
     - `qube_manager.py:1026` and `settings.py:880` only warn on `netvm` changes when `"anon-vm" in vm.tags`, never on `template` changes (`qube_manager.py:987-1007`, `template_manager.py:247-288`, `settings.py:708-709`).
     - Worse, because `apply_tags_and_features()` **did** add `@tag:anon-vm`, `80-whonix.policy:35, 40, 45` (`qubes.OpenInVM / OpenURL / StartApp * @tag:anon-vm @dispvm ask default_target=@dispvm`) treats the qube's `@dispvm` as safe for anonymous use even though `vm.default_dispvm` is still the clearnet `default-dvm`! And inside the qube itself, any process bypassing Tor SOCKS (or a compromised Whonix-Workstation, which Whonix is specifically designed to contain via `sys-whonix`) has direct NAT clearnet access out through `sys-firewall`.
  4. **Three additional fail-open defects in the same file:**
     - **Symmetric omission in `on_whonix_ws_feature_set` / `on_whonix_gw_feature_set` (`lines 221-255`):** Setting `whonix-ws` or `whonix-gw` directly on a StandaloneVM/AppVM calls `set_ws_netvm()`/`set_ws_dispvm()` **without** calling `self.apply_tags_and_features(vm)`, leaving `@tag:anon-vm` absent — and `80-whonix.policy` clearnet-VM isolation rules (`@tag:anon-vm @anyvm deny`) completely inactive — until `qubesd` restarts.
     - **Broken template inheritance check (`lines 55, 88`):** `app.domains[feature].features.get("whonix-gw", None)` and `.features.get("whonix-ws", None)` fail on normal Gateway/DVM AppVMs that inherit `whonix-gw`/`whonix-ws` from their template (contrast line 44 which correctly uses `.features.check_with_template(...)`).
     - **Unprotected `property-reset:netvm`:** Resetting `netvm` to default (`qvm-prefs anon-whonix netvm --default`) silently attaches `anon-whonix` to global `default_netvm` (`sys-firewall`) because no `property-reset:netvm` handler re-runs `set_ws_netvm()`.
- **Default Qubes OS 4.3.2 Reachability:** Installed and active in `dom0` (`qubes-core-admin-addon-whonix`) on every default Qubes OS 4.3.2 installation with Whonix.
- **Minimal Fix Recommendation:**
  - In `on_property_set_template()` (`qubeswhonix/__init__.py:281-287`), after `self.apply_tags_and_features(vm)`, check `if vm.features.check_with_template("whonix-gw", None): self.set_gw_dispvm(vm.app, vm)` and `if vm.features.check_with_template("whonix-ws", None): self.set_ws_netvm(vm.app, vm); self.set_ws_dispvm(vm.app, vm)`.
  - Call `self.apply_tags_and_features(vm)` inside `on_whonix_ws_feature_set()` and `on_whonix_gw_feature_set()` (including when `not value`, so tags are cleaned up).
  - Replace `.features.get(...)` at lines 55 and 88 with `.features.check_with_template(..., None)`, and handle `property-reset:netvm` / `property-reset:default_dispvm` for `whonix-ws` qubes.

---

### DOM0-BOM-02 [HIGH]: `qubes-notification-proxy` (`qubes.Notifications`) Unbounded Task Spawning, Memory Allocation, and D-Bus/GTK Action Flooding in `dom0`

- **Exact Locations:**
  - `/srv/qubes-lab/tcb/dom0-bom-repos/qubes-notification-proxy/src/bin/notification-proxy-server.rs:35-38, 130-176`
  - `/srv/qubes-lab/tcb/dom0-bom-repos/qubes-notification-proxy/src/lib.rs:57, 369-371, 538, 641-657, 722-740`
  - `/srv/qubes-lab/tcb/dom0-bom-repos/qubes-notification-proxy/src/maps.rs:34-87`
  - Live `dom0` policy verified at `/etc/qubes/policy.d/90-default.policy:68`: `qubes.Notifications * @anyvm @default allow target=dom0`
  - Live `dom0` RPC config at `/etc/qubes/rpc-config/qubes.Notifications:1`: `wait-for-session=1`
- **Plain-English Impact:** Every untrusted AppVM in default Qubes OS 4.3.2 is permitted to connect to `qubes.Notifications` in `dom0` without user interaction. Because `notification-proxy-server` reads up to 16 MiB per message in a non-blocking loop and spawns unbounded background tasks while `xfce4-notifyd` renders notifications over D-Bus, a single compromised AppVM can exhaust `dom0` desktop session RAM (triggering the `dom0` OOM killer) or freeze `dom0`'s `dbus-daemon` and `xfce4-notifyd` X11 GUI.
- **Root Cause & Code Trace:**
  1. **Unbounded `spawn_local` backpressure bypass (`notification-proxy-server.rs:130-176`):**
     ```rust
     loop {
         let size = match stdin.read_u32_le().await { ... };
         if size > MAX_MESSAGE_SIZE { // 0x1_000_000 = 16 MiB
             panic!("Message too large ({} bytes)", size)
         }
         let mut bytes = vec![0; size as _];
         stdin.read_exact(&mut bytes[..]).await ...;
         let message: notification_emitter::Message = options.deserialize(&bytes)...;
         tokio::task::spawn_local(async move {
             let out = emitter.send_notification(message.notification).await;
             ...
         });
     }
     ```
     `stdin` reads at Xen vchan memory speed (hundreds of MiB/s), whereas `emitter.send_notification()` awaits a session D-Bus round-trip to `xfce4-notifyd` (which renders Pango/GTK widgets on screen). With no `tokio::sync::Semaphore` or bounded channel, an untrusted VM pipelining frames queues hundreds of live `Notification` structs simultaneously in `dom0` RAM and floods `dom0`'s session `dbus-daemon`.
  2. **Unbounded `actions` array & string allocation amplification (`src/lib.rs:370, 538, 641-657, 722-740`):**
     - `bincode::DefaultOptions::new()` (`notification-proxy-server.rs:35-38`) is configured without `.with_limit(MAX_MESSAGE_SIZE as u64)`. A single 16 MiB frame of empty strings in `actions: Vec<String>` allocates ~50 MiB of `String` headers on the heap.
     - `send_notification()` (`src/lib.rs:641-657`) checks only `untrusted_actions.len() & 1 != 0`, imposing **zero upper bound** on the number of action buttons. A single notification can pass hundreds of thousands of action pairs straight into `org.freedesktop.Notifications.Notify`, forcing `xfce4-notifyd` in `dom0` to instantiate hundreds of thousands of `GtkButton` widgets.
     - `sanitize_str()` (`src/lib.rs:370`) pre-allocates `String::with_capacity(arg.len())` (up to 16 MiB) before truncating at `MAX_LINES = 500`, and entity-escaping 500,000 `<`/`"` characters in `body` (`lines 725-739`) expands a single body to 3 MiB.
     - `Maps` (`src/maps.rs:34-87`) has no maximum entry cap on `guest_to_host_map` / `host_to_guest_map`.
- **Default Qubes OS 4.3.2 Reachability:** Directly reachable from `@anyvm` with zero user interaction via `/etc/qubes/policy.d/90-default.policy:68`.
- **Minimal Fix Recommendation:**
  - Bound concurrent in-flight `send_notification` tasks in `notification-proxy-server.rs` with a small `tokio::sync::Semaphore` (e.g., 8–16 permits acquired *before* reading the next frame from `stdin`) and add a token-bucket rate limit per VM.
  - Lower `MAX_MESSAGE_SIZE` from `16 MiB` to ~`2 MiB` (since `fit_app_image` already shrinks guest images to at most `512x512x4 = 1 MiB` on the client), add `.with_limit(MAX_MESSAGE_SIZE as u64)` to `bincode` options, cap `untrusted_actions.len()` to e.g. `<= 20` (10 actions), cap `sanitize_str` pre-allocation to `arg.len().min(65536)`, and cap active entries in `Maps`.

---

### DOM0-BOM-03 [MEDIUM]: `qubes-manager` (`qvm-template-gui`) Renders Unsanitized `UpdateVM` Repository Descriptions & Errors as Qt Rich-Text HTML in `dom0`

- **Exact Locations:**
  - `/srv/qubes-lab/tcb/dom0-bom-repos/qubes-manager/qubesmanager/qvm_template_gui.py:163, 173-216, 622-625, 725, 801-806` (verified identical in live `dom0` `qubes-manager-4.3.25`)
  - `/srv/qubes-lab/tcb/dom0-bom-repos/qubes-manager/ui/qvmtemplate.ui:58` (`<widget class="QLabel" name="template_info">`, default `Qt::AutoText`)
  - Upstream data source verified at `/srv/qubes-lab/repos/qubes-core-admin-client/qubesadmin/tools/qvm_template.py:624-631, 660-688`.
- **Plain-English Impact:** Opening Qubes Template Manager (`qubes-template-manager`) in `dom0` queries the untrusted `UpdateVM` (`sys-firewall` or `sys-whonix`) via `qubes.TemplateSearch`. Because `description` and `stderr` are not HTML-escaped before being concatenated with `<b>...</b>` tags and passed to `QLabel.setText()`, `QTextEdit.setHtml()`, and `QMessageBox.warning()`, a compromised `UpdateVM` (or untrusted community repo metadata, before any RPM GPG signature check occurs) can inject arbitrary Qt Rich-Text HTML into the trusted `[dom0]` GUI window — spoofing `dom0` UI state and forcing `dom0`'s `libQt6Svg`/`QImageReader` C++ parsers to load local `dom0` files or allocate multi-gigabyte pixmaps (`<img src="..." width="..." height="...">`).
- **Root Cause & Code Trace:**
  1. In `qrexec_repoquery()` (`qvm_template.py:660-688`), `name`, `epoch`, `version`, `release`, `reponame`, `buildtime`, and `licence` are strictly regex-validated, **whereas `url`, `summary`, `description`, and `stderr` (`lines 626-630`) have no character regex at all** (only ASCII `0x00..0x7F` without `|` is enforced, allowing `<`, `>`, `"`, `'`, `&`, `:`, `/`).
  2. In `Template.description` (`qvm_template_gui.py:173-215`), the string starts with `<b>Template name:</b> ` (guaranteeing `Qt::mightBeRichText() == true` on `self.template_info: QLabel` at line 725) and appends raw `self._description` at line 214:
     ```python
     text = tr("<b>Template name:</b> ") + self.template_name + '<br>'
     ...
     text += "<br>"
     text += self._description
     return text
     ```
  3. Similarly, on failed install/upgrade (`qvm_template_gui.py:622-625`), `TemplateInstallProgressDialog` passes raw `status_text` directly to `setHtml()`:
     ```python
     self.textEdit.setHtml(
         status_text.replace("\n", "<br />") +
         "<br /><font color='red'>ERROR PERFORMING OPERATION</font>")
     ```
     And on failed refresh (`lines 802-806`), raw `stderr` is passed to `QMessageBox.warning(..., 'Failed to fetch template list: \n' + stderr)`.
- **Default Qubes OS 4.3.2 Reachability:** Installed in default `dom0` (`/usr/bin/qubes-template-manager` / `/usr/bin/qvm-template-gui`); triggered whenever a user opens Template Manager.
- **Minimal Fix Recommendation:**
  - Escape all untrusted fields with `html.escape(...)` in `Template.description` (`html.escape(self._description)`, etc.) and `TemplateInstallProgressDialog.install()` (`html.escape(status_text).replace("\n", "<br />")`), and set `TextFormat.PlainText` on the `QMessageBox` in `refresh()`. Also restrict `description`/`summary` in `qvm_template.py:qrexec_repoquery()` to safe printable characters.

---

### DOM0-BOM-04 [MEDIUM]: `qubes-fwupd` `update-heads --whonix` Clearnet Tor-Bypass Leak and Missing Metadata Anti-Rollback / `.cab` Signature Check

- **Exact Locations:**
  - Live `dom0` `/usr/share/qubes-fwupd/src/qubes_fwupdmgr.py:80, 554-577`
  - Live `dom0` `/usr/share/qubes-fwupd/src/qubes_fwupd_update.py:90-105`
  - Live `dom0` `/usr/share/qubes-fwupd/src/qubes_fwupd_heads.py:55-138`
- **Plain-English Impact:** A Qubes user running `sudo qubes-fwupdmgr update-heads --whonix` to fetch Heads BIOS updates anonymously over Tor (`sys-whonix`) has their metadata fetched over `sys-whonix`, **but the actual board-specific Heads firmware `.cab` archive is silently downloaded over clearnet** (`qubes-prefs updatevm`, typically `sys-firewall`), exposing the user's real IP address and ThinkPad/Heads firmware model. In addition, `heads_update()` bypasses `fwupdmgr refresh` timestamp anti-rollback and unpacks the `.cab` in `dom0` via `gcab -x` without running `jcat-tool verify`.
- **Root Cause & Code Trace:**
  1. Compare `qubes_fwupdmgr.py:570` and `576` inside `heads_update(self, device=None, whonix=False, metadata_url=None)`:
     ```python
     570: self._download_metadata(whonix=whonix, metadata_url=metadata_url)
     ...
     576: self._download_firmware_updates(self.heads_update_url, self.heads_update_sha)
     ```
     Line 576 omits `whonix=whonix` (unlike `update_firmware` at line 359 and `downgrade_firmware` at line 427). Inside `download_firmware_updates(..., whonix=False)` (`qubes_fwupd_update.py:98-101`), `if not whonix: self._specify_updatevm()` overwrites `self.updatevm = "sys-whonix"` back to the system's clearnet `updatevm`.
  2. Furthermore, `heads_update()` decompresses `self.metadata_file` directly with `xzcat`/`zcat` (`qubes_fwupd_heads.py:59-71`) without passing it through `fwupdmgr refresh` (which enforces LVFS metadata signature timestamp anti-rollback), and extracts `arch_path` into `/boot/updates/<version>/firmware.rom` via `gcab -x` (`qubes_fwupd_heads.py:117-134`) after checking only the XML SHA-256 checksum without verifying the `.cab` archive's internal Jcat/PKCS#7 signatures or validating `self.heads_update_version` against `/` or `..`.
- **Default Qubes OS 4.3.2 Reachability:** `fwupd-qubes-dom0` is installed by default in `dom0`; `update-heads` is an opt-in CLI subcommand marked experimental in `--help`.
- **Minimal Fix Recommendation:**
  - Pass `whonix=whonix` at `qubes_fwupdmgr.py:576`: `self._download_firmware_updates(self.heads_update_url, self.heads_update_sha, whonix=whonix)`.
  - Validate `re.fullmatch(r'[A-Za-z0-9._+-]+', self.heads_update_version)` before `os.path.join(HEADS_UPDATES_DIR, self.heads_update_version)`, require `fwupdmgr refresh` (or monotonic timestamp verification), and verify the `.cab` signature before `gcab -x`.

---

### DOM0-BOM-05 [MEDIUM]: `qubes-manager` (`qubes-backup-restore`) Injects Unescaped Backup Archive Errors & Logs into Qt Rich-Text HTML Sinks in `dom0`

- **Exact Locations:**
  - `/srv/qubes-lab/tcb/dom0-bom-repos/qubes-manager/qubesmanager/restore.py:73-83, 209-210, 233-236, 261-268, 281-291` (verified identical in live `dom0` `qubes-manager-4.3.25`)
  - `/srv/qubes-lab/tcb/dom0-bom-repos/qubes-manager/ui/restoredlg.ui:226, 260`
  - Upstream logger verified at `/srv/qubes-lab/repos/qubes-core-admin-client/qubesadmin/backup/restore.py:535-539, 598-599, 1809-1825`.
- **Plain-English Impact:** When a user inspects or verifies an untrusted backup file in `qubes-backup-restore` (even with **"Verify backup integrity, do not restore"** checked), error messages and `tar` diagnostics containing attacker-controlled archive filenames or XML values are wrapped directly inside `<b><font color="red">...</font></b>` without HTML escaping and rendered in `dom0` `QTextEdit` and `QMessageBox` widgets.
- **Root Cause & Code Trace:**
  - `RestoreThread.run()` (`restore.py:73-82`) formats `str(ex)` unescaped into `'<b><font color="red">{0}</font></b><br />' + '<br />'.join(err_msg)`, which `thread_finished()` (`lines 267-268`) passes both to `QMessageBox.warning()` and `self.commit_text_edit.append()`.
  - `RestoreVMsWindow.update_log()` (`restore.py:285-290`) wraps `log_record.getMessage()` (including `tar2_stderr` member names from `qubesadmin/backup/restore.py:535-539, 598-599`) inside `'<font color="red">{0}</font>'` and calls `self.commit_text_edit.append(output)` (`QTextEdit.append()` parses HTML by default).
  - `confirm_text_edit.setText(self.func_output)` (`restore.py:235`, and `backup.py:427`) uses `setText()` (`Qt::mightBeRichText` auto-detection) instead of `setPlainText()`.
- **Default Qubes OS 4.3.2 Reachability:** Installed by default in `dom0` (`/usr/bin/qubes-backup-restore` and Qube Manager -> Restore).
- **Minimal Fix Recommendation:**
  - Escape `html.escape(str(ex))` in `RestoreThread.run()` and `html.escape(log_record.getMessage())` in `RestoreVMsWindow.update_log()`, and replace `confirm_text_edit.setText(...)` / `backup.py:427 textEdit.setText(...)` with `setPlainText(...)`.

---

## 3. Detailed Tier 2 Findings (Hardening & Specification Correctness — Non-QSB)

### DOM0-BOM-06 [MEDIUM, Tier 2]: `qubes-fwupd` Patch `0011` Removes Signature Size Limits & Canonicalization Before Passing `.p7b` to `libjcat`/`libgnutls`
- **Locations:** `qubes-fwupd/0011-qubes-replace-PGP-with-PKCS-7-verification.patch:103-170`; live `dom0` `/usr/share/qubes-fwupd/src/fwupd_receive_updates.py:44-45, 70-137, 166-168, 214-233`.
- **Details:** The previous `_pgp_parse()` enforced a 4,096-byte signature cap, rejected trailing bytes via `sigparse`, and re-armored canonical output so `UpdateVM` could not exploit parser differentials in `dom0`. Patch `0011` (`_p7b_verification`) streams `untrusted_metadata_file` and `.p7b` from `UpdateVM` with no size cap, reads entire files into `dom0` Python memory with `f.read()` (`lines 45, 125`), verifies with OpenSSL `openssl cms -verify -inform PEM` (which silently ignores arbitrary bytes after `-----END CMS/PKCS7-----`), and imports the raw uncanonicalized `.p7b` into `jcat-tool import` -> `fwupdmgr refresh` (which parses PKCS#7 using **GnuTLS** `libgnutls.so.30` + `libtasn1.so.6`, a completely different ASN.1/PEM stack).
- **Minimal Fix:** Enforce bounded streaming reads (e.g., 64 KiB max for `.p7b`, 64 MiB max for metadata, chunked `hashlib.file_digest`), and canonicalize the verified CMS structure via `openssl cms -cmsout -inform PEM -in <untrusted.p7b> -outform PEM -out <canonical.p7b>` (after `cms -verify` succeeds) before calling `jcat-tool import`.

### DOM0-BOM-07 [MEDIUM, Tier 2]: `qubes-desktop-linux-common` `qubes.SyncAppMenus` (`@anyvm dom0 allow`) Permits 100,000-Line Icon Conversion Churn
- **Locations:** `qubes-desktop-linux-common/qubesappmenus/qubes.SyncAppMenus.policy:6` (and live `dom0` `/etc/qubes/policy.d/90-default.policy:64`); `qubesappmenus/receive.py:58-59, 321-358, 418-422`.
- **Details:** `qubes.SyncAppMenus` is allowed from `@anyvm` (not just TemplateVMs) with `appmenus_line_count = 100000`. A compromised AppVM can send up to 50,000 synthetic desktop entries with `Icon=` keys, causing `qvm-sync-appmenus` in `dom0` to sequentially invoke 50,000 `qubes.GetImageRGBA` qrexec calls and `gm convert`/`PIL` icon writes (up to `2048x2048` each) under `~/.local/share/qubes-appmenus/<vm>/`. (All generated menu entries remain properly prefixed with `<vm>:` and tinted with `vm.label.color`.)
- **Minimal Fix:** Cap total distinct desktop entries in `get_appmenus()` (e.g., `<= 1000` entries) and consider restricting `qubes.SyncAppMenus` policy or per-AppVM overrides if not needed on non-Standalone AppVMs.

### DOM0-BOM-08 [LOW, Tier 2]: `qubes-manager` `get_path_from_vm()` Uses `assert` Instead of Raising `ValueError` + Unused `mount_for_backup.sh`
- **Locations:** `qubes-manager/qubesmanager/utils.py:458-485`; `qubesmanager/backup_utils.py:100-110`; `qubesmanager/mount_for_backup.sh:8, 20-29`; `rpm_spec/qmgr.spec.in:70`.
- **Details:** `get_path_from_vm()` matches `r"[a-zA-Z0-9/:.,_+=() ?-]*"` (which permits `..`) and then executes `assert '../' not in untrusted_path`. Under `python -O` assertions are stripped; without `-O`, `AssertionError` bypasses the `except ValueError:` handler in `backup_utils.py:105`; and trailing `/..` (without trailing slash) bypasses `'../' not in untrusted_path`. Separately, `/usr/libexec/qubes-manager/mount_for_backup.sh` is dead code (zero callers anywhere in Qubes) that passes unquoted `$1`/`$2` to `sudo cryptsetup` and `sudo pmount`.
- **Minimal Fix:** Replace the `assert` statements in `get_path_from_vm()` with `if '..' in pathlib.PurePosixPath(untrusted_path).parts or '\0' in untrusted_path: raise ValueError(...)`, and remove unused `mount_for_backup.sh` from `Makefile` / `qmgr.spec.in`.

### DOM0-BOM-09 [LOW, Tier 2]: `qubes-rpm-oxide` & `qubes-notification-proxy` Specification & State-Tracking Edge Cases
- **Locations & Verified Mechanics:**
  1. `qubes-rpm-oxide/openpgp-parser/src/signature.rs:261-270`: Per RFC 4880 §5.2.3.10, `SUBPACKET_SIG_EXPIRATION_TIME` (subpacket 3) is a **relative duration in seconds after `SUBPACKET_CREATION_TIME`** (with `0` meaning never expires), **not** an absolute Unix timestamp. Comparing `timestamp < time` (`~1.76e9`) falsely rejects any valid non-expired signature whose validity offset is under ~56 years (including `0`). Because `t_offset < t_now` is strictly stronger than `t_create + t_offset < t_now` for all `t_create >= 0` (and `rpm-sequoia` in `rpmKeyringVerifySig` independently checks expiration), this is **not** a signature verification bypass, only a false-rejection bug.
  2. `qubes-rpm-oxide/openpgp-parser/src/signature.rs:372-383`: v3 OpenPGP signatures do not check `creation_time > time` (unlike v4 at line 273).
  3. `qubes-rpm-oxide/rpm-writer/src/lib.rs:249`: `emit_header()` always writes the header signature under `RPMSIGTAG_RSAHEADER` (`268`) even if the input RPM used `RPMSIGTAG_DSA` (`267`, used for EdDSA/DSA), which can cause downstream `rpmkeys -K` rejection on EdDSA-signed packages.
  4. `qubes-rpm-oxide/rpm-crypto/src/transaction.rs:83-96`: `validate_sig()` moves `sig.sig` (`RawSignature`) and `sig.ctx` (`DigestCtx`) by value into `extern "C" fn qubes_rpm_rpmKeyringVerifySig`, suppressing Rust `Drop` (`pgpDigParamsFree` / `rpmDigestFinal`) and leaking a few hundred bytes per call (benign in one-shot `rpmcanon`).
  5. `qubes-notification-proxy/src/maps.rs:60-65, 99-104`: If a guest pipelines two notifications with the same nonzero `replaces_id` (or replaces a notification whose `HostId` expired in `xfce4-notifyd`), `next_id()` overwrites `guest_to_host_map[guest_id]` without removing the old `HostId` from `host_to_guest_map`. When `NotificationClosed` arrives for the old `HostId`, `remove_host_id()` panics at `assert_eq!(self.guest_to_host_map.remove(&g), Some(id.0))`, terminating only that guest's own `qubes.Notifications` proxy instance.

---

## 4. Clean Subsystems & Verified Defensive Controls

1. **`qubes-rpm-oxide` Core RPMv4 Parsing, Digest/Signature Binding, & Atomic Output — CLEAN:**
   - `openpgp-parser/src/lib.rs:7` (`#![forbid(unsafe_code)]`), `buffer.rs:25-430`, `packet.rs:24-127`, `signature.rs:147-458`: Rejects indefinite/partial lengths, unknown subpackets, weak hashes (MD5/SHA-1 by default), non-binary signature types, spurious MPI leading zeros, and trailing bytes (`Reader::read_all`).
   - `rpm-parser/src/header/common.rs:5, 24-193`: `#![forbid(unsafe_code)]`; bounds `index_length <= 65535` and `data_length < 256 MiB` (preventing `16 * (index_length + 1) + data_length` integer overflow); validates immutable region tag/trailer (`62`/`63`), strict ascending tag order (blocking all duplicate-tag attacks), alignment, zeroed padding, and zero trailing header bytes.
   - `rpm-parser/src/verify/mod.rs:47-188` & `validator.rs:107-125`: Verifies OpenPGP header signature against `dom0` `RpmKeyring` (`rpm-libs-4.20.1` + `rpm-sequoia-1.7.0`) over exact `main_header_bytes` before parsing `ImmutableHeader`; requires SHA-256/384/512 `RPMTAG_PAYLOADDIGEST` (or full header+payload PGP signature with `--allow-old-pkgs`) over the entire payload stream to EOF, preventing any header/payload boundary or trailing-data smuggling.
   - `rpm-writer/bin/rpmcanon.rs:94-233`: Streams into an unlinked Linux `O_TMPFILE` in the destination directory and links it via `linkat(..., AT_SYMLINK_FOLLOW)` **only** after `canonicalize_package()` succeeds; `qubes-receive-updates:104-127` additionally runs `rpmkeys -K --define=_pkgverify_level all`.
2. **`qubes-desktop-linux-common` `.desktop` Sanitizers, Icon Tinting, & `qvm-xkill` — CLEAN (modulo Tier 2 rate/count cap):**
   - `qubesappmenus/receive.py:62-122, 161-283`: Rejects `%`, newlines, quotes, and shell metacharacters across all `.desktop` fields via `\A...\Z` regexes; whitelists FreeDesktop categories; hardcodes `Exec=qvm-run -q -a --service -- %VMNAME% qubes.StartApp+<name>` (unless `dom0` feature `appmenus-legacy` is explicitly enabled, where `shlex.quote` + `fields_regexp['Exec']` without `%` prevents injection); `os.path.join(templates_dir, appmenu_name) + '.desktop'` neutralizes `name == ".."` into `"...desktop"` because `'/'` is forbidden.
   - `qubesimgconverter/__init__.py:188-272`: Validates `width`/`height` (`1..=2048` for icons) and exact `width * height * 4` raw RGBA byte length before invoking `gm convert` or `PIL`, and tints every VM icon with `vm.label.color`.
   - `tools/qvm-xkill:5-10`: Checks `_QUBES_VMNAME` X11 property before `xdotool windowkill`, refusing to kill `dom0` windows.
3. **`qubes-desktop-linux-menu` (`dom0` GTK3 App Menu) — CLEAN:**
   - `qubes_menu/utils.py:34-40, 75-86, 112-168`: Uses `Gio.Subprocess.new(command, ...)` (no shell), escapes all Pango markup in `show_error()` and `highlight_words()` with `GLib.markup_escape_text()`, and uses plain-text `Gtk.Label.set_text()` / `set_label()` (`use-markup` is never enabled in `qubes-menu.glade` or `menu_settings.glade`).
   - `qubes_menu/desktop_file_manager.py:111-133`: Validates command structure before substituting child DispVM names. *(Note: minor non-security copy-paste bug at `qubes_menu_settings/menu_settings.py:211`: `if not old_sort_running:` should be `if not old_disable_recent:`.)*
4. **`qubes-notification-proxy` Markup Escaping, Image Unpacking, & Qube Badge Attribution — CLEAN:**
   - `src/lib.rs:195-264, 285-302, 369-406, 632-758`: Prefixes every notification summary with `"{qube_name}: "` and `application_name` with `"Qube: {qube_name}"` from trusted `QREXEC_REMOTE_DOMAIN`; filters all text through `libqubes-pure` `qubes_pure_code_point_safe_for_display()`; escapes `<`, `>`, `&`, `'`, `"` in `body` when `body_markup` is advertised (and `xfce4-notifyd` renders `summary` as plain text via `gtk_label_set_text`); validates `ImageParameters` dimensions/channels/stride without integer overflow; drops `desktop-entry` hints; and composites the trusted qube color icon badge onto every guest-supplied notification image (`src/badge.rs:214-219`).
   - `src/icon.rs:8-76, 148-203`: Rejects `..`, `/`, `\`, and `%`-encoded URIs in theme icon lookups and verifies regular files and `png` dimensions before decoding.
