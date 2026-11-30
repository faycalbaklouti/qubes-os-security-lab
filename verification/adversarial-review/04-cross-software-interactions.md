# Qubes OS 4.3.2 Cross-Software Security & Integration Audit

> **Second review pass (30 November 2026):** this is a first-pass review, kept unchanged as a record. Several of its statements were later refuted or downgraded, for example coverage claims, "no remaining blockers" statements and many severity ratings. The current decision for every claim is in the [second-pass ledger](07-second-pass-hostile-review.md).

**Audit Date:** 2026-11-30  
**Target Environment:** AWS Qubes OS 4.3.2 Lab (`<redacted-ip>`, live `dom0` `/etc/qubes/policy.d/` + upstream source trees across `/srv/qubes-lab/repos/` and `/srv/qubes-lab/tcb/`)  
**Audit Scope:** Whole-system seams across >=2 interacting Qubes OS packages (Networking/Firewall/Whonix/DispVM Preload/Suspend; VM-to-`dom0` Producer-vs-Consumer Sanitization; Qrexec Policy Defaults vs Service Handlers).

---

## Executive Summary & Ranked Findings Table (Most Critical First)

Single-repository code reviews miss bugs where Package A assumes Package B validates an input, cleans up a tag, or enforces a firewall invariant that Package B never implements. Across 50+ Qubes OS 4.3.2 repositories and live `dom0` policy files, we verified **12 cross-software vulnerabilities and integration defects** (plus **1 regression in a local `fix/security-hardening` commit** in `qubes-manager` caught during cross-repo verification).

| Rank & Severity | Plain-English Impact | Interacting Packages (>=2) | Seam | Threat-Model Placement | Local `fix/security-hardening` Status |
|---|---|---|---|---|---|
| **01 — CRITICAL** | Restoring an untrusted backup in `--paranoid-mode` lets the disposable restore VM create hidden (`internal=1`), auto-starting (`autostart=True`), PV-mode (`virt_mode=pv, kernel=''`) qubes that permanently keep `@tag:backup-restore-mgmt` and `@tag:anon-gateway` privileges after restore finishes. | `qubes-core-admin`, `qubes-core-admin-client`, `qubes-core-admin-addon-whonix`, `qubes-desktop-linux-manager` | Seam 3 | **In Qubes Threat Model** (`--paranoid-mode` explicitly targets untrusted backups) | **Unpatched** (`5995681`, `e602ba5`) |
| **02 — HIGH** | Validation handlers for `net.fake-ip`, `net.fake-gateway`, and `net.fake-netmask` in `qubes-core-admin` listen for the wrong event name (`feature-pre-set:*` instead of `domain-feature-pre-set:*`), allowing unvalidated strings (e.g., via `--paranoid-mode` `admin.vm.feature.Set`) to reach `sys-firewall` `nftables` (`firewall.py` and `vif-qubes-nat.sh`), crashing `qubes-firewall` or injecting `nft` rules. | `qubes-core-admin`, `qubes-core-agent-linux` | Seam 1 & 3 | **In Qubes Threat Model** (reachable from `@tag:backup-restore-mgmt` -> `sys-firewall`) | **Unpatched** (`5995681`, `ddad6d0`) |
| **03 — HIGH** | Switching an existing AppVM's template to `whonix-workstation` or resetting its `netvm` leaves it on clearnet `sys-firewall` and clearnet `default-dvm`, while `whonix-workstation-firewall` allows all outgoing TCP/DNS assuming `sys-whonix` is upstream; additionally, `80-whonix.policy` gates `OpenURL`/`OpenInVM` on `@dispvm` with `ask` but leaves `VMShell`/`VMExec` on `@dispvm` as silent `allow`. | `qubes-core-admin-addon-whonix`, `qubes-core-admin`, `whonix-firewall`, `qubes-core-qrexec` | Seam 1 & 3 | **In Qubes Threat Model** (Whonix fail-closed clearnet leak prevention) | Partial (`6bd9d87` fixes template switch, misses `property-reset:netvm` & `VMShell`/`VMExec`) |
| **04 — HIGH** | `qubes-core-admin-addon-whonix` and `qubes-core-admin-addon-kicksecure` mutually bail out when both `kicksecure` and `whonix-ws`/`whonix-gw` features exist (suppressing `@tag:anon-vm` and bypassing `80-whonix.policy` and `qubes.GetDate` blocks), and switching a VM from Whonix to Kicksecure leaves stale `@tag:anon-vm` on a clearnet VM. | `qubes-core-admin-addon-whonix`, `qubes-core-admin-addon-kicksecure`, `qubes-core-admin` (`90-default.policy`) | Seam 1 & 3 | **In Qubes Threat Model** (policy tag integrity across Tor/clearnet boundaries) | **Unpatched** (`6bd9d87`, `a889f19`) |
| **05 — HIGH** | The "Open files in DisposableVM" sandbox (`service.app-dispvm.<app>`) silently fails for every application whose `.desktop` ID exceeds 37 characters (reverse-DNS/Flatpak apps) because `qubes.StartApp` compares `bytes` from `qubesdb.read()` against a Python `str`, opening untrusted files locally inside the parent AppVM. | `qubes-core-admin`, `qubes-core-agent-linux`, `qubes-core-qubesdb` | Seam 2 & 3 | **In Qubes Threat Model** (silent bypass of configured DispVM sandboxing) | **Unpatched** (`5995681`, `ddad6d0`) |
| **06 — HIGH** | Preloaded DisposableVMs (`preload-dispvm`) snapshot firewall rules, features, and qrexec tags at preload creation time, and `is_preload_outdated()` never checks them — so tightening `qvm-firewall`, tags, or features on a `dvm_template` leaves preloaded DispVMs running with old unrestricted `sys-firewall` `nftables` rules and old policy tags. | `qubes-core-admin`, `qubes-core-agent-linux`, `qubes-core-qrexec` | Seam 1 & 3 | **In Qubes Threat Model** (firewall and policy enforcement on DispVMs) | **Unpatched** (`5995681`) |
| **07 — HIGH** | Enabling U2F proxy in Global Config (`usb_devices.py`) grants `sys-usb` `@anyvm` `policy.RegisterArgument` access even when restricted to one qube, never revokes `60-registered-arguments.policy` rules when a qube is removed, omits `ctap.GetInfo`/`ctap.ClientPin` policies dropped by `qubes-ctap-dom0`, has a `+u2f.Register` typo in `deny_all_policy`, and allows `sys-usb` to exhaust `dom0` disk/RAM with 65 KB arguments. | `qubes-desktop-linux-manager`, `qubes-core-qrexec`, `qubes-app-u2f` | Seam 3 | **In Qubes Threat Model** (`sys-usb` is untrusted by design) | **Unpatched** (`0fdf7f8`, `4e82dcd`, `6199b24`) |
| **08 — MEDIUM-HIGH** | Untrusted device names and descriptions from `sys-usb` / storage / PCI backends allow `<`, `>`, `&` in `DeviceSerializer` and `USBDevice`, which are passed unescaped into `Gtk.Label.set_markup()` across `dom0` Devices Tray (`actionable_widgets.py`), Global Config (`device_attachments.py`), and shutdown error dialogs (`domains.py`). | `qubes-app-linux-usb-proxy`, `qubes-core-admin`, `qubes-desktop-linux-manager` | Seam 2 | **In Qubes Threat Model** (`sys-usb` -> `dom0` UI spoofing / blanked labels) | **Incomplete** (`0fdf7f8` missed `actionable_widgets.py` & `device_attachments.py`) |
| **09 — MEDIUM-HIGH** | Untrusted `qubes.TemplateSearch` metadata (`description`, `summary`, `url`) from `UpdateVM`, backup-restore error logs, and file-copy errors cross unescaped into `dom0` `Qt` RichText HTML (`qubes-manager`) and `zenity` Pango markup (`qfile-dom0-agent`, `gui-fatal`). *(Note: local `qubes-manager` commit `a37870d` also introduced a `SyntaxError` at `qvm_template_gui.py:164`.)* | `qubes-core-agent-linux`, `qubes-core-admin-client`, `qubes-manager`, `qubes-core-admin-linux` | Seam 2 | **In Qubes Threat Model** (`UpdateVM` / untrusted backup -> `dom0` UI spoofing) | **Broken/Partial** (`a37870d` has `SyntaxError` & leaves `license` unescaped) |
| **10 — MEDIUM** | `90-default-linux.policy` allows `UpdateVM` to invoke `qubes.ReceiveUpdates` in `dom0` at any time, and `qubes-receive-updates` never acquires `qubes-dom0-update.lock`, letting a compromised `UpdateVM` wipe and replace `/var/lib/qubes/updates/` (`rpmcanon --allow-old-pkgs`) between `qubes-dom0-update` Xen/transaction checks and `dnf` / Salt installation. | `qubes-core-admin-linux`, `qubes-mgmt-salt-dom0-update`, `qubes-desktop-linux-manager` | Seam 3 | **In Qubes Threat Model** (`UpdateVM` is untrusted for package selection/timing) | **Unpatched** (`cd81066`, `7cf56a0`) |
| **11 — MEDIUM** | Qrexec policy compares `+argument` as a literal string while `dom0` `qubes.ConnectTCP` (`qubes-core-admin`) and `qvm-connect-tcp` (`qubes-core-agent-linux`) validate ports with Bash `[[ "$PORT" -ge 1 ]]` arithmetic and pass `$PORT` to `socat`, allowing `+0022` or `++22` to bypass `+22 deny` rules ahead of `* allow`. | `qubes-core-qrexec`, `qubes-core-admin`, `qubes-core-agent-linux` | Seam 3 | **Conditional / In Threat Model** (when custom `ConnectTCP` deny+allow policies exist) | Partial (`5995681` fixed `dom0` `ConnectTCP`, `qvm-connect-tcp` still unpatched) |
| **12 — MEDIUM** | Lifecycle & hotplug desynchronizations: (a) `internal.SuspendPre` clears `preload-dispvm` synchronously without awaiting `dispvm.cleanup()`, racing `SuspendPre`/`SuspendPost`; (b) setting `netvm=None` on a running/preloaded VM skips `update_qdb_netvm_entries()`, leaving stale IP/DNS in QubesDB; (c) `qubes-iptables` checks `ip6tables` instead of `ipv6`, never loading `qubes-ipv6-disabled.nft`; (d) `99-qubes-tor-hook.rules` omits `restart` in `systemctl --no-block qubes-tor.service`. | `qubes-core-admin-linux`, `qubes-core-admin`, `qubes-core-agent-linux`, `qubes-app-linux-tor`, `whonix-firewall` | Seam 1 | **Defense-in-Depth / Operational Lifecycle** | Partial (`6de1b6a` fixed `qubes-iptables`; suspend/QubesDB/Tor udev unpatched) |

---
## Detailed Cross-Software Findings (01–06)

### 01 — CRITICAL: Paranoid Backup Restore (`--paranoid-mode`) Grants Unfiltered Property, Feature, and Privileged Policy-Tag Persistence on Restored Qubes

**Plain-English Impact:** When a user restores an untrusted backup using `qvm-backup-restore --paranoid-mode` (specifically designed to isolate untrusted backups inside a DisposableVM), the disposable restore VM can create hidden, auto-starting PV qubes that permanently keep `backup-restore-mgmt` and Whonix gateway policy tags after the restore finishes.

**Interacting Packages & Exact Upstream Commit SHAs:**
1. `qubes-core-admin` (`525f22363206`, live `/etc/qubes/policy.d/85-admin-backup-restore.policy`)
2. `qubes-core-admin-client` (`5b0fa8514bfe`)
3. `qubes-core-admin-addon-whonix` (`cc2b3689c8e0`, live `/etc/qubes/policy.d/80-whonix.policy`)
4. `qubes-desktop-linux-manager` (`61f1abeab488`)

**Source-Verified Cross-Package `file:line` Chain:**
- `qubes-core-admin:qubes-rpc-policy/85-admin-backup-restore.policy:5-10, 18-23` (live `/etc/qubes/policy.d/85-admin-backup-restore.policy:6-10, 20-25`): Grants `@tag:backup-restore-mgmt` `allow target=dom0` for `admin.vm.Create.{AppVM,StandaloneVM,TemplateVM}` and wildcard `*` arguments on `admin.vm.feature.Set`, `admin.vm.property.Set`, `admin.vm.tag.Set`, and `admin.vm.volume.Import*` targeting `@tag:backup-restore-in-progress`.
- `qubes-core-admin:qubes/ext/admin.py:30-39, 52, 66-108`: `AdminExtension` blocks only `PROHIBITED_FEATURES = ["deferred-netvm-original", "preload-dispvm", "preload-dispvm-completed", "preload-dispvm-in-progress"]`, `PROHIBITED_PROPERTIES = ["active_template"]`, and `PROTECTED_TAG_PREFIXES = ("created-by-", "guivm-", "audiovm-", "relayvm-")`. It does **not** block setting:
  - `tags`: `backup-restore-mgmt`, `backup-restore-storage`, `anon-gateway`, `sdwdate-gui-server`, `whonix-updatevm` (via `qubes/api/admin.py:825-839`).
  - `properties`: `autostart=True`, `virt_mode="pv"`, `kernel=""`, `provides_network=True`, `template_for_dispvms=True` (via `qubes/api/admin.py:343-379`).
  - `features`: `internal="1"`, `preload-dispvm-max="1"`, `tag-created-vm-with="backup-restore-in-progress"` (via `qubes/api/admin.py:1533-1559` and `qubes/ext/admin.py:212-220`).
- `qubes-core-admin:qubes/ext/backup_restore.py:33-40`: `BackupRestoreExtension.on_domain_pre_start` only blocks starting a VM while `"backup-restore-in-progress" in vm.tags`.
- `qubes-core-admin-client:qubesadmin/backup/dispvm.py:163-169, 251-268, 368-380`: `RestoreInDisposableVM.clear_old_tags()` discards `backup-restore-mgmt` and `backup-restore-storage` **only before** starting `disp-backup-restore` (`line 297`). At completion, `finalize_tags()` (`lines 251-268`) removes **only** `'backup-restore-in-progress'` (`line 267`), leaving any `backup-restore-mgmt`, `backup-restore-storage`, or `anon-gateway` tags added by the untrusted restore DispVM permanently attached to the restored VM.
- `qubes-desktop-linux-manager:qui/tray/domains.py` and `qubes-desktop-linux-menu`: Hide qubes with `features["internal"] == "1"` from GUI tray/menus, while `autostart=True` (or `preload-dispvm-max=1` upon `internal.SuspendPost` / `qubes-preload-dispvm.service`) boots the restored qube without user action.

**Triggering Conditions:**
An administrator runs `qvm-backup-restore --paranoid-mode` on an untrusted or compromised backup archive (`qubesadmin/tools/qvm_backup_restore.py:260-265`). If archive parsing compromises `disp-backup-restore`, `disp-backup-restore` uses its legitimate `85-admin-backup-restore.policy` Admin API calls to create a StandaloneVM, import a disk image, assign `internal=1`, `autostart=True`, `virt_mode=pv`, `kernel=''`, and `tag=backup-restore-mgmt` (plus `anon-gateway` matching `qubes-core-admin-addon-whonix:qubes-rpc-policy/80-whonix.policy:6-30`), and exit cleanly so `finalize_tags()` unlocks the VM by removing `backup-restore-in-progress`.

**Qubes Threat-Model Placement:**
**In Qubes OS Threat Model (Critical / QSB-Class).** `qubes-core-admin-client:doc/manpages/qvm-backup-restore.rst:37` explicitly defines `--paranoid-mode` for untrusted backups and assumes `disp-backup-restore` may be compromised during extraction. Still **unpatched** on local `fix/security-hardening` (`5995681` and `e602ba5`).

**Concrete Minimal Fix:**
1. In `qubes-core-admin:qubes/ext/admin.py:52`, add `"backup-restore-"` (and `"anon-gateway"`, `"sdwdate-gui-server"`, `"whonix-updatevm"`) to `PROTECTED_TAG_PREFIXES` for non-`AdminVM` callers, and add `"internal"` and `"tag-created-vm-with"` to `PROHIBITED_FEATURES`.
2. In `qubes-core-admin:qubes-rpc-policy/85-admin-backup-restore.policy:20-21`, replace `admin.vm.property.Set *` with an explicit `+argument` allowlist excluding `autostart`, and deny `virt_mode=pv` / `kernel=""` unless explicitly permitted by `dom0`.
3. In `qubes-core-admin-client:qubesadmin/backup/dispvm.py:251-268` (`finalize_tags`), explicitly discard `self.dispvm_tag` (`backup-restore-mgmt`) and `self.storage_tag` (`backup-restore-storage`) from all domains, force `domain.autostart = False`, and warn if `internal` feature is set on restored VMs.

---

### 02 — HIGH: Dead `feature-pre-set:net.fake-*` Validators in `qubes-core-admin` Allow Unvalidated Strings into `sys-firewall` `nftables` (`qubes-core-agent-linux`)

**Plain-English Impact:** Because `qubes-core-admin` registers its IP-format validators under the wrong event name and wrong argument signature, arbitrary printable ASCII placed in `net.fake-ip` or `net.fake-gateway` (reachable by an untrusted `--paranoid-mode` restore VM) is written into `sys-firewall` QubesDB and interpolated directly into `nft` commands running as `root` in `sys-firewall`.

**Interacting Packages & Exact Upstream Commit SHAs:**
1. `qubes-core-admin` (`525f22363206`)
2. `qubes-core-agent-linux` (`573c5c057134`)

**Source-Verified Cross-Package `file:line` Chain:**
- `qubes-core-admin:qubes/features.py:70-95`: `Features.__setitem__` fires `"domain-feature-pre-set:" + key` and `"domain-feature-set:" + key` with keyword arguments `(feature=key, value=value, oldvalue=oldvalue)`.
- `qubes-core-admin:qubes/vm/mix/net.py:687-734`: Registers `@qubes.events.handler("feature-pre-set:net.fake-ip")`, `("feature-pre-set:net.fake-gateway")`, `("feature-pre-set:net.fake-netmask")`, `("feature-set:net.fake-ip")`, and `("feature-set:ipv6")` — **missing the `"domain-"` prefix** AND declaring `(self, event, name, newvalue, oldvalue=None)` instead of `(self, event, feature, value, oldvalue=None)`. All five handlers are dead code that never execute. (Note also `net.py:674` registers `"property-reset:ipv6"` instead of `"property-reset:ip6"`.)
- `qubes-core-admin:qubes/api/admin.py:1540-1559`: `admin.vm.feature.Set` permits any printable ASCII `\A[ -~]*\Z` (including spaces, `{`, `}`, `;`, `,`, `"`), which `85-admin-backup-restore.policy:18` allows `@tag:backup-restore-mgmt` to set on `@tag:backup-restore-in-progress`.
- `qubes-core-admin:qubes/vm/mix/net.py:177-191, 531-562, 643-644`: Setting `netvm = sys-firewall` on even a **halted** VM (`on_property_set_netvm`, `lines 643-644`) immediately invokes `sys_firewall.reload_connected_ips()`, writing unvalidated `vm.visible_ip` (`net.fake-ip`) to `sys-firewall` QubesDB `/connected-ips` (`line 561`), and on VM start `set_mapped_ip_info_for_vm` (`lines 531-541`) writes `/mapped-ip/<ip>/visible-ip` and `visible-gateway`.
- `qubes-core-agent-linux:qubesagent/firewall.py:84-88, 392-393, 466-500`: `qubes-firewall` in `sys-firewall` watches `/connected-ips`, builds `addr = '{' + ', '.join(ips) + '}'` (`line 477`), and feeds it to `nft -f /dev/stdin` as `root` (`line 431`). Worse, `self.update_connected_ips(4)` at `line 393` is outside `handle_addr`'s `try/except RuleApplyError`, so malformed tokens immediately crash `qubes-firewall` in `sys-firewall`, while crafted comma-free/element-closing `nft` tokens inject arbitrary chains/rules into `table ip qubes-firewall`.
- `qubes-core-agent-linux:network/vif-route-qubes:80-81, 162-165` -> `network/vif-qubes-nat.sh:73-87`: Reads `/mapped-ip/$ip4/visible-ip` into `$appvm_ip` (preserving spaces) and runs `netns nft "... ip saddr $appvm_ip ..."` (`line 73`), allowing full `nftables` syntax injection inside the `$vif-nat` namespace when the VM starts.

**Triggering Conditions:**
Any caller permitted `admin.vm.feature.Set` on a qube (specifically `@tag:backup-restore-mgmt` during `qvm-backup-restore --paranoid-mode`) sets `net.fake-ip` to crafted ASCII and assigns `netvm = sys-firewall`. `reload_connected_ips()` triggers immediately in `sys-firewall` without the restored qube even starting.

**Qubes Threat-Model Placement:**
**In Qubes OS Threat Model (High / QSB-Class)** via `--paranoid-mode` backup restore compromising `sys-firewall` firewall state for all connected VMs; also defense-in-depth at the NetVM QubesDB consumer boundary. Still **unpatched** on local `fix/security-hardening`.

**Concrete Minimal Fix:**
1. In `qubes-core-admin:qubes/vm/mix/net.py:674, 687-735`, change event names to `"domain-feature-pre-set:net.fake-ip"`, `"domain-feature-pre-set:net.fake-gateway"`, `"domain-feature-pre-set:net.fake-netmask"`, `"domain-feature-set:net.fake-ip"`, `"domain-feature-set:ipv6"`, `"domain-feature-delete:ipv6"`, and `"property-reset:ip6"`, and update handler signatures to `(self, event, feature, value=None, oldvalue=None)` (only validating when `value` is non-empty).
2. In `qubes-core-agent-linux:qubesagent/firewall.py:84-89, 392-396` and `network/vif-route-qubes:80-81`, validate every IP read from `/connected-ips*` and `/mapped-ip/*` with `ipaddress.ip_address()` / strict IPv4 regex before passing to `nft`, and catch `RuleApplyError` in `update_connected_ips()`.

---

### 03 — HIGH: Whonix-Workstation Clearnet IP/DNS Leak via Template Switch, `netvm` Reset, and Unprompted `VMShell`/`VMExec` `@dispvm` Rules

**Plain-English Impact:** Switching an existing AppVM's template to `whonix-workstation` or resetting a Whonix-Workstation's `netvm` to default connects it to clearnet `sys-firewall` (and clearnet `default-dvm`), where `whonix-workstation-firewall` allows all outbound TCP and DNS directly onto the clearnet; additionally, `80-whonix.policy` requires `ask` for `OpenURL`/`OpenInVM` on `@dispvm` while `90-default.policy` silently allows `qubes.VMShell`/`VMExec` on `@dispvm`.

**Interacting Packages & Exact Upstream Commit SHAs:**
1. `qubes-core-admin-addon-whonix` (`cc2b3689c8e0`)
2. `qubes-core-admin` (`525f22363206`, `qubes/vm/mix/net.py` and `90-default.policy`)
3. `whonix-firewall` (`989ce72a5d73`)
4. `qubes-core-qrexec` (`662cbf08f743`)

**Source-Verified Cross-Package `file:line` Chain:**
- `qubes-core-admin-addon-whonix:qubeswhonix/__init__.py:203-220` vs `277-287`: `on_domain_add` calls `self.set_ws_netvm(app, vm)` and `self.set_ws_dispvm(app, vm)`, whereas `on_property_set_template` (`lines 281-287`) calls **only** `self.apply_tags_and_features(vm)` (adding `@tag:anon-vm` while leaving `vm.netvm = sys-firewall` and `vm.default_dispvm = default-dvm` from `qubes-core-admin:qubes/vm/mix/net.py:152`).
- `qubes-core-admin:qubes/vm/mix/net.py:148-156, 564-596`: Resetting `netvm` to default (`qvm-prefs <whonix-vm> -D netvm` / `admin.vm.property.Reset +netvm`) resolves `default = lambda self: self.app.default_netvm` (`sys-firewall`), because `qubeswhonix/__init__.py` has no `property-reset:netvm` or `domain-pre-start` guard preventing `@tag:anon-vm` from starting attached to a non-`whonix-gw` NetVM.
- `whonix-firewall:usr/bin/whonix-workstation-firewall:364-372, 422-425`: Because Whonix-Workstation assumes Qubes attaches it exclusively to a Whonix-Gateway (`sys-whonix`), `qubes_dns()` (`lines 160-172`) accepts UDP port 53 to `/qubes-primary-dns` (`10.139.1.1`, DNATed by `sys-firewall` `qubes-setup-dnat-to-ns` to ISP clearnet DNS) and `nft_output()` (`line 424`) emits `add rule inet filter output counter accept` for all outbound TCP!
- `qubes-core-admin-addon-whonix:qubes-rpc-policy/80-whonix.policy:35-48` vs `qubes-core-admin:qubes-rpc-policy/90-default.policy:119, 145, 149` (live `/etc/qubes/policy.d/90-default.policy`): `80-whonix.policy` forces `ask` on `qubes.OpenInVM`, `qubes.OpenURL`, and `qubes.StartApp` from `@tag:anon-vm` to `@dispvm`, but omits `qubes.VMShell`, `qubes.VMExec`, `qubes.VMExecGUI`, `qubes.PdfConvert`, and `qubes.GetImageRGBA`, which fall through to `@anyvm @dispvm allow` in `90-default.policy` / `90-default-pdf-convert.policy:6` — silently spawning `vm.default_dispvm` (which on a template-switched VM is clearnet `default-dvm`, and even on normal `anon-whonix` bypasses the `ask` DispVM spawn restriction).

**Triggering Conditions:**
1) User creates an AppVM on Fedora/Debian and switches its `template` to `whonix-workstation-17`, or resets `netvm` to default on an `anon-whonix` VM, then starts it or invokes `@dispvm`.  
2) Compromised `@tag:anon-vm` calls `qrexec-client-vm @dispvm qubes.VMShell` to silently spawn a DispVM without triggering `80-whonix.policy`'s `ask` prompt.

**Qubes Threat-Model Placement:**
**In Qubes OS Threat Model (High / QSB-Class).** Whonix's core Qubes security guarantee is fail-closed prevention of clearnet IP/DNS leaks even if the Workstation is compromised or misconfigured via normal template/property operations. *(Local branch `6bd9d87` in `qubes-core-admin-addon-whonix` patched `on_property_set_template` and `domain-pre-start`, but `80-whonix.policy` vs `90-default.policy` `VMShell`/`VMExec`/`VMExecGUI` `@dispvm` inconsistency remains.)*

**Concrete Minimal Fix:**
1. In `qubes-core-admin-addon-whonix:qubeswhonix/__init__.py:281-287`, invoke `set_ws_netvm`/`set_ws_dispvm` on `property-set:template` when switching to `whonix-ws`, and add a `domain-pre-start` / `property-reset:netvm` handler refusing to attach a `whonix-ws` qube to a NetVM lacking `whonix-gw` (unless explicitly overridden by a dedicated feature).
2. In `qubes-core-admin-addon-whonix:qubes-rpc-policy/80-whonix.policy:48`, add `@tag:anon-vm @dispvm ask default_target=@dispvm` and `@tag:anon-vm @anyvm deny` rules for `qubes.VMShell`, `qubes.VMExec`, and `qubes.VMExecGUI` (or `@dispvm:@tag:anon-vm` restriction on `@dispvm` services).

---

### 04 — HIGH: Mutual Early-Return Tag Suppression & Stale `@tag:anon-vm` Retention Between `qubes-core-admin-addon-whonix` and `qubes-core-admin-addon-kicksecure`

**Plain-English Impact:** When a template carries both `kicksecure` and `whonix-ws`/`whonix-gw` features (e.g., Kicksecure distribution-morphed to Whonix or advertised via `qubes.FeaturesRequest`), both extensions return early without applying any tags (stripping `@tag:anon-vm` protections); conversely, switching an AppVM from Whonix to Kicksecure skips removing `@tag:anon-vm`, leaving a clearnet Kicksecure VM trusted as `@tag:anon-vm` by `80-whonix.policy`.

**Interacting Packages & Exact Upstream Commit SHAs:**
1. `qubes-core-admin-addon-whonix` (`cc2b3689c8e0`)
2. `qubes-core-admin-addon-kicksecure` (`a889f1999fff`)
3. `qubes-core-admin` (`525f22363206`, `90-default.policy:50-51`)

**Source-Verified Cross-Package `file:line` Chain:**
- `qubes-core-admin-addon-whonix:qubeswhonix/__init__.py:184-202`: `apply_tags_and_features(vm)` begins with `if vm.features.check_with_template("kicksecure", None): return` (`lines 184-185`) **before** `vm.tags.add("anon-vm")` (`line 195`) and **before** `vm.tags.discard("anon-vm")` (`line 200`).
- `qubes-core-admin-addon-kicksecure:qubeskicksecure/__init__.py:35-44, 54-61`: `on_features_request` permanently sets `vm.features["kicksecure"] = True` (`line 61`, never removable by the template), and `apply_tags(vm)` begins with `if vm.features.check_with_template("whonix-gw", None) or vm.features.check_with_template("whonix-ws", None): return` (`lines 35-38`).
- **Direction 1 (Kicksecure + Whonix features both set):** Both extensions hit their early `return` guards! Neither `anon-vm`, `anon-gateway`, `sdwdate-gui-client`, nor `sdwdate-gui-server` is ever applied. Without `@tag:anon-vm`, `90-default.policy:50-51` (`qubes.GetDate * @tag:anon-vm @anyvm deny`) is bypassed (exposing `dom0` clock to `anon-vm`) and `80-whonix.policy:35-48` is bypassed (`90-default.policy:64,68,75` allows unprompted `OpenURL`/`OpenInVM`/`StartApp` in `@dispvm` and `ask` to clearnet VMs).
- **Direction 2 (AppVM switched from `whonix-workstation` to `kicksecure` template):** On `property-set:template`, `qubeswhonix` sees `check_with_template("kicksecure", None) == True` at `line 184` and returns before `vm.tags.discard("anon-vm")` (`line 200`). The clearnet Kicksecure AppVM retains `@tag:anon-vm`, so `80-whonix.policy:36,41,46` (`@tag:anon-vm @tag:anon-vm ask`) permits real Whonix-Workstations to open URLs/files inside this clearnet Kicksecure VM!

**Triggering Conditions:**
Switching an AppVM's template from `whonix-workstation-*` to `kicksecure-*`, or morphing/advertising both `kicksecure` and `whonix-ws`/`whonix-gw` on a TemplateVM via `qubes.FeaturesRequest`.

**Qubes Threat-Model Placement:**
**In Qubes OS Threat Model (High).** Directly breaks `@tag:anon-vm` isolation boundaries enforced by `80-whonix.policy` and `90-default.policy`. Still **unpatched** on local `fix/security-hardening`.

**Concrete Minimal Fix:**
1. In `qubes-core-admin-addon-whonix:qubeswhonix/__init__.py:184-202`, remove the early `if vm.features.check_with_template("kicksecure", None): return`; instead, always add/discard `anon-gateway` and `anon-vm` strictly based on `whonix-gw`/`whonix-ws`, and only guard `vm.tags.discard("sdwdate-gui-client")` with `if not vm.features.check_with_template("kicksecure", None):`.
2. Give `whonix-ws`/`whonix-gw` precedence over `kicksecure` (since Whonix is built on Kicksecure).

---

### 05 — HIGH: Silent Bypass of `service.app-dispvm.*` ("Open in DisposableVM") Sandbox via `bytes`-vs-`str` Mismatch in `qubes.StartApp`

**Plain-English Impact:** Enabling "Always open files in DisposableVM" (`service.app-dispvm.<app>`) for any modern reverse-DNS or Flatpak application whose `.desktop` name is longer than 37 characters silently does nothing, causing untrusted attachments/documents clicked in that app to open directly inside the parent AppVM instead of a DisposableVM.

**Interacting Packages & Exact Upstream Commit SHAs:**
1. `qubes-core-admin` (`525f22363206`)
2. `qubes-core-agent-linux` (`573c5c057134`)
3. `qubes-core-qubesdb` (`0e21ba3`, Python `qubesdb` bindings)

**Source-Verified Cross-Package `file:line` Chain:**
- `qubes-core-admin:qubes/ext/services.py:68-82, 94-103, 136-140, 165-173`: Because QubesDB paths are limited to 63 bytes (`/qubes-service/app-dispvm.` is 26 bytes, leaving 37 chars), `ServicesExtension.update_app_dispvm_entry` writes `vm.untrusted_qdb.write(f"/hash-app-dispvm/{app_hash}", app_name)` (`line 79`) and skips writing `/qubes-service/app-dispvm.<app_name>` whenever `len("app-dispvm." + app_name) > 48` (i.e., `len(app_name) > 37`, `lines 96-103, 169`).
- `qubes-core-qubesdb`: `qubesdb.QubesDB().read(path)` in Python returns `bytes` (e.g., `b"org.libreoffice.LibreOffice.desktop-..."`) or `None`, never `str`.
- `qubes-core-agent-linux:qubes-rpc/qubes.StartApp:19-38`: Computes `arg_hash` from `arg: str` (`sys.argv[1]`) and checks at `line 24`:
  `if qubes_db.read("/hash-app-dispvm/" + arg_hash) == arg:`
  In Python 3, comparing `bytes == str` evaluates to **`False` unconditionally**! Lines `28-31` only fall back to `/qubes-service/app-dispvm.<arg>` when `len(arg) <= 37`. Thus for every app ID `> 37` chars, `force_open_dvm` remains `False`, `XDG_DATA_DIRS = '/usr/share/qubes/xdg-override'` (`line 38`) is never applied, and the app opens files locally in the calling AppVM.

**Triggering Conditions:**
User or administrator sets `qvm-service <vm> app-dispvm.<app-id> on` (or via GUI settings) for any application with `.desktop` basename > 37 characters (common in Flatpak/GNOME/KDE apps, e.g., `com.github.xournalpp.xournalpp.desktop` sub-entries or vendor-prefixed IDs) and launches the app from the Qubes App Menu (`qubes.StartApp+<app-id>`).

**Qubes Threat-Model Placement:**
**In Qubes OS Threat Model (High).** Silently disables an explicit Qubes compartmentation boundary designed to isolate untrusted files opened from networked/mail/chat apps into DisposableVMs. Still **unpatched** on local `fix/security-hardening` (`ddad6d0`).

**Concrete Minimal Fix:**
In `qubes-core-agent-linux:qubes-rpc/qubes.StartApp:24`, compare bytes to bytes:
`if qubes_db.read("/hash-app-dispvm/" + arg_hash) == arg.encode():`

---

### 06 — HIGH: Preloaded DisposableVMs (`preload-dispvm`) Retain Outdated Firewall Rules, Features, and Qrexec Policy Tags After `DVMTemplate` Hardening

**Plain-English Impact:** If a user restricts network firewall rules (`qvm-firewall`), disables IPv6/services (`qvm-features`), or updates qrexec policy tags (`qvm-tags`) on a DisposableVM template (`default-dvm`), already-preloaded DispVMs sitting in memory are NOT refreshed and launch with the old unrestricted `sys-firewall` `nftables` rules and old policy tags.

**Interacting Packages & Exact Upstream Commit SHAs:**
1. `qubes-core-admin` (`525f22363206`)
2. `qubes-core-agent-linux` (`573c5c057134`)
3. `qubes-core-qrexec` (`662cbf08f743`)

**Source-Verified Cross-Package `file:line` Chain:**
- `qubes-core-admin:qubes/vm/dispvm.py:411-422`: During preload creation (`DispVM.__init__`), `disp1234` clones `self.firewall.clone(template.firewall)` (`line 411`), `self.features.update(...)` (`lines 412-420`), and `self.tags.update(template.tags)` (`line 421`). `NetVMMixin.on_pre_spawn` (`qubes/vm/mix/net.py:765-774`) immediately pushes `disp1234`'s cloned firewall rules to `sys-firewall` QubesDB `/qubes-firewall/10.138.x.y/*`, where `qubes-core-agent-linux:qubesagent/firewall.py:398-403` loads them into `table ip qubes-firewall`.
- `qubes-core-admin:qubes/vm/mix/dvmtemplate.py:171-180, 357-372` and `qubes/vm/mix/net.py:758-764`: `DVMTemplateMixin` only calls `refresh_outdated_preload()` on `domain-shutdown`, `property-set:*` / `property-reset:*`, and `domain-feature-set:ephemeral-storage`. It has **no** handlers for `firewall-changed`, `domain-feature-set:*` / `domain-feature-delete:*` (other than `ephemeral-storage`), or `domain-tag-add:*` / `domain-tag-delete:*`. Meanwhile `NetVMMixin.on_firewall_changed` (`net.py:758-764`) only reloads firewall for `self` if `self.is_running()`, never for `self.dispvms`.
- `qubes-core-admin:qubes/vm/dispvm.py:570-608` and `qubes/vm/mix/dvmtemplate.py:757-801`: When a DispVM is requested (`DispVM.from_appvm` -> `request_preload`), `is_preload_outdated()` checks only `private` volume size, `ephemeral-storage`, `vol.is_outdated()`, and `property_dict()` — completely ignoring `self.firewall != appvm.firewall`, `self.features`, and `self.tags`!
- `qubes-core-agent-linux:qubesagent/firewall.py` and `qubes-core-qrexec:qrexec/policy/parser.py:573-582`: Enforce the stale `nftables` rules in `sys-firewall` and stale `@tag:*` qrexec permissions for the unpaused DispVM.

**Triggering Conditions:**
With `preload-dispvm-max >= 1` enabled (supported in Qubes 4.3 via `dom0` or `default-dvm` feature), an admin tightens `qvm-firewall default-dvm` (e.g., to `drop` all traffic before opening a suspicious file in a DispVM) or modifies tags/features on `default-dvm`, then immediately opens the untrusted file via `qvm-open-in-dvm`.

**Qubes Threat-Model Placement:**
**In Qubes OS Threat Model (High).** Breaks `DispVM` transparency invariant (`dispvm.py:181-182`: *"its use must be transparent, indistinguishable from working with normal (non-preloaded) unnamed disposable qubes"*), granting full outbound network or RPC access to an untrusted payload inside a DispVM whose template firewall/tags were explicitly locked down. Still **unpatched** on local `fix/security-hardening`.

**Concrete Minimal Fix:**
1. In `qubes-core-admin:qubes/vm/dispvm.py:570-608` (`is_preload_outdated`), compare `self.firewall.rules != appvm.firewall.rules` (and `policy`), non-internal/non-preload `self.features` against `appvm.features`, and `self.tags` (excluding auto-generated `created-by-*`/`guivm-*`/`audiovm-*`) against `appvm.tags`.
2. In `qubes-core-admin:qubes/vm/mix/dvmtemplate.py`, attach `refresh_outdated_preload()` handlers to `firewall-changed`, `domain-feature-set:*`, `domain-feature-delete:*`, `domain-tag-add:*`, and `domain-tag-delete:*`.

---
## Detailed Cross-Software Findings (07–12)

### 07 — HIGH: U2F/CTAP Policy Generator (`qubes-desktop-linux-manager`) vs `policy.RegisterArgument` (`qubes-core-qrexec`) & `qubes-app-u2f` Mismatches

**Plain-English Impact:** Enabling U2F proxy for a single qube in Qubes Global Config actually lets a compromised `sys-usb` grant `u2f.Authenticate` RPC access to *any* qube on the system, never revokes previously registered key handles when a qube's U2F access is disabled, omits `ctap.GetInfo`/`ctap.ClientPin` policies dropped by `qubes-ctap-dom0`, has a typo in `deny_all_policy`, and allows `sys-usb` to exhaust `dom0` disk space and `qrexec-policy-daemon` RAM using 65 KB registered arguments.

**Interacting Packages & Exact Upstream Commit SHAs:**
1. `qubes-desktop-linux-manager` (`61f1abeab488`)
2. `qubes-core-qrexec` (`662cbf08f743`)
3. `qubes-app-u2f` (`c3e581b080c4`)

**Source-Verified Cross-Package `file:line` Chain:**
- `qubes-app-u2f:rpm_spec/qubes-ctap-dom0.spec.in:20-21, 29-40`: Starting in R4.2/R4.3, `qubes-ctap-dom0` intentionally installs **zero** policy files (`%if 0%{?fedora} < 37`), stating *"the global config tool takes care of it"*, while `qubes-app-u2f:qubes-rpc/{ctap.GetInfo,ctap.ClientPin,u2f.Register,u2f.Authenticate}` and `qubesctap/client/qctap_proxy.py` require policies for all four RPCs.
- `qubes-desktop-linux-manager:qubes_config/global_config/usb_devices.py:250-271, 547-654`:
  1. **Missing CTAP2 policies:** `U2FPolicyHandler` defines only `u2f.Authenticate`, `u2f.Register`, and `policy.RegisterArgument` (`lines 250-252`), completely omitting `ctap.GetInfo` and `ctap.ClientPin` (breaking FIDO2/Passkey/PIN workflows out of the box when configured via Global Config).
  2. **Over-broad `@anyvm` in `policy.RegisterArgument` (`lines 623-640`):** Even when the user selects *"Allow only selected qubes to register new keys"* (`register_some_radio`, e.g., only `work`), `lines 633-639` emit `policy.RegisterArgument +u2f.Authenticate sys-usb @anyvm allow target=dom0` (`target="@anyvm"` instead of `work`). Compromised `sys-usb` (`qubesctap/sys_usb/qctap_make_credential.py:58-75`) can call `qrexec-client-vm <excluded-vm> policy.RegisterArgument+u2f.Authenticate` to append `u2f.Authenticate +<arg> <excluded-vm> sys-usb allow` into `/etc/qubes/policy.d/60-registered-arguments.policy` for VMs never authorized for U2F.
  3. **Non-revocation on per-VM removal & typo on global disable (`lines 267-271, 573-653`):** Removing a VM from `enabled_vms` only unsets `service.qubes-u2f-proxy` (`lines 573-575`) without adding a `deny` rule in `50-config-u2f.policy` or purging `60-registered-arguments.policy`, so a compromised VM retains live `u2f.Authenticate +<kh> <vm> sys-usb allow` access at priority 60! Furthermore, `deny_all_policy` (`line 270`) writes `policy.RegisterArgument +u2f.Register @anyvm @anyvm deny` instead of `+u2f.Authenticate`.
- `qubes-core-qrexec:qubes-rpc-dom0/policy.RegisterArgument:67, 98, 104, 130-148` + `qrexec/policy/utils.py:100-105`: `policy.RegisterArgument` sets `MAX_ARGUMENT_LEN = 65000` (`line 67` — even though `line 121` notes qrexec arguments `> 63` bytes cannot even be invoked!), enforces no per-VM rule count or file size cap on `/etc/qubes/policy.d/60-registered-arguments.policy`, and re-parses the entire `FilePolicy()` under `flock(POLICYPATH, LOCK_EX)` on every call (`lines 84, 132`) while `qrexec-policy-daemon`'s `PolicyCache` (`utils.py:100-105`) reloads every `Rule` into `dom0` memory on every `IN_MODIFY` event — allowing compromised `sys-usb` to fill `dom0` `/` and exhaust `qrexec-policy-daemon` CPU/RAM.

**Triggering Conditions:**
Administrator enables U2F Proxy in Qubes Global Config (`50-config-u2f.policy` created); `sys-usb` is compromised (standard Qubes threat model) or a previously U2F-enabled AppVM is unchecked in Global Config.

**Qubes Threat-Model Placement:**
**In Qubes OS Threat Model (High / QSB-Class).** `sys-usb` is explicitly untrusted in Qubes OS, and `dom0` Global Config revocation must actually revoke qrexec access. Still **unpatched** on local `fix/security-hardening`.

**Concrete Minimal Fix:**
1. In `qubes-core-qrexec:qubes-rpc-dom0/policy.RegisterArgument:67, 98, 130-148`, cap `MAX_ARGUMENT_LEN = 63` (matching `MAX_SERVICE_NAME_LEN`), validate `frontend` with `sanitize_domain_name(frontend, assert_sanitized=True)` and verify `frontend` exists as a non-`dom0` domain, and enforce a bounded maximum rule count / size on `60-registered-arguments.policy`.
2. In `qubes-desktop-linux-manager:qubes_config/global_config/usb_devices.py:267-271, 605-652`, scope `policy.RegisterArgument +u2f.Authenticate` targets strictly to `register_some_handler.selected_vms` (and `enabled_vms`), emit explicit `u2f.Authenticate * @anyvm <sys_usb> deny` for non-enabled VMs at priority 50 (above priority 60) or append `u2f.Authenticate * <disabled_vm> <sys_usb> deny`, fix `+u2f.Register` -> `+u2f.Authenticate` in `deny_all_policy`, and generate `ctap.GetInfo` / `ctap.ClientPin` rules for `enabled_vms`.

---

### 08 — MEDIUM-HIGH: Producer-vs-Consumer Pango Markup Mismatches Between Device Backends (`usb-proxy`, `qubes-core-admin`) and `dom0` GTK UIs (`qubes-desktop-linux-manager`)

**Plain-English Impact:** Malicious USB string descriptors from `sys-usb` (or PCI/device descriptions containing `<`, `>`, `&`) pass `qubes-core-admin`'s `DeviceSerializer` and `qubes-app-linux-usb-proxy`'s `safe_chars` filter and are rendered as raw Pango markup in `dom0` Devices Tray and Global Config labels, spoofing `dom0` UI text/colors/links or blanking security-critical labels on parse errors.

**Interacting Packages & Exact Upstream Commit SHAs:**
1. `qubes-app-linux-usb-proxy` (`e15ab90f9afb`)
2. `qubes-core-admin` (`525f22363206`)
3. `qubes-desktop-linux-manager` (`61f1abeab488`, and incomplete local `HEAD=0fdf7f8`)

**Source-Verified Cross-Package `file:line` Chain:**
- **Producers:**
  - `qubes-app-linux-usb-proxy:qubesusbproxy/core3ext.py:128-130, 270-302`: `USBDevice.safe_chars = string.ascii_letters + string.digits + string.punctuation + " "` permits `<`, `>`, `&`, `"`, `'` from untrusted `sys-usb` QubesDB `/qubes-usb-devices/*/desc`.
  - `qubes-core-admin:qubes/device_protocol.py:74-78, 1018-1057` and `qubes/ext/pci.py:142-147`: `DeviceSerializer.ALLOWED_CHARS_PARAM` explicitly unions `string.punctuation + " "` (`line 77`), and `PCIDevice` / `DeviceInfo.description` (`pci.py:142-147`, `device_protocol.py:1056`) pass raw `/usr/share/hwdata/{pci,usb}.ids` strings (which legitimately contain `&` and `[...]`/`<...>`, e.g., `AT&T`) without XML escaping.
- **Consumers in `dom0` (`qubes-desktop-linux-manager`):**
  - `qui/decorators.py:303-306`: `name_label.set_markup(f"<b>{name} ({dev_list})</b>")`
  - `qui/devices/device_widget.py:841-845`: `notification.set_body(message)` (rendered by `xfce4-notifyd` with `body-markup` enabled)
  - `qui/tools/qubes_device_agent.py:135-139, 162`: Explicitly validates `device_name` with `DeviceSerializer.ALLOWED_CHARS_PARAM` (allowing `<>&"`) and immediately calls `self._device_label.set_markup(device_name)`!
  - **Still unescaped even after local `HEAD=0fdf7f8`:**
    - `qui/devices/actionable_widgets.py:487, 501-503, 553-559`: `self.device_label.set_markup(device.name)` (`line 487`), `parent_label.set_markup("This device is a child of <b>" + str(device.parent) + "</b>")` (`lines 501-503`), and `label_markup = device.name ... self.device_label.set_markup(label_markup)` (`lines 553-559`).
    - `qubes_config/global_config/device_attachments.py:632, 747-753, 869`: Formats unescaped `self.device.long_name` (`device_info.description`) into `"<b>({}) {}</b> "` and calls `self.dev_label.set_markup(...)`.
    - `qui/tray/domains.py:249-262`: `show_shutdown_dialog` interpolates unescaped `str(ex)` into `<tt>{1}</tt>` and passes it to `dialog.set_markup(markup)`.

**Triggering Conditions:**
Plugging a USB device with `<span ...>` / `<a href=...>` / `&` in its USB descriptor into `sys-usb` (or viewing a PCI vendor containing `&`), then opening the Qubes Devices Tray, Ask-to-Attach prompt, or Global Config -> Device Attachments.

**Qubes Threat-Model Placement:**
**In Qubes OS Threat Model (Medium-High).** Compromised `sys-usb` or malicious physical USB peripherals are primary untrusted inputs in Qubes OS; spoofing or blanking `dom0` attachment prompts/tray entries misleads user attachment decisions.

**Concrete Minimal Fix:**
1. Escape at every GTK markup sink in `qubes-desktop-linux-manager`: use `set_text()` in `qui/devices/actionable_widgets.py:487` and `qui/tools/qubes_device_agent.py:162`, and wrap `device.name`, `device.parent`, `self.device.long_name`, `self.device.port_id`, and `str(ex)` with `GLib.markup_escape_text(...)` in `actionable_widgets.py:502,553`, `device_attachments.py:743,748,752`, `decorators.py:306`, `device_widget.py:844`, and `domains.py:254`.
2. Defense-in-depth in `qubes-app-linux-usb-proxy:qubesusbproxy/core3ext.py:128-130`: exclude `<`, `>`, `&`, `"`, `'` from `USBDevice.safe_chars`.

---

### 09 — MEDIUM-HIGH: Untrusted `UpdateVM` (`qubes.TemplateSearch`), Backup Restore, and Filecopy Strings Rendered as Unescaped `dom0` `Qt` RichText HTML & `zenity` Pango Markup

**Plain-English Impact:** Untrusted repository descriptions returned by `UpdateVM` before any GPG check (`qubes.TemplateSearch`), untrusted backup restore errors, and file-copy error strings are concatenated with HTML/Pango tags in `dom0` `qubes-template-manager`, `qubes-backup-restore`, and `zenity`, enabling rich-text UI spoofing in `dom0` *(and local fix `a37870d` in `qubes-manager` contains a `SyntaxError` breaking `qubes-template-manager` startup)*.

**Interacting Packages & Exact Upstream Commit SHAs:**
1. `qubes-core-agent-linux` (`573c5c057134`)
2. `qubes-core-admin-client` (`5b0fa8514bfe`)
3. `qubes-manager` (`d7d1016f4cfc`, plus local regression on `HEAD=a37870d`)
4. `qubes-core-admin-linux` (`27643ac15de4`)

**Source-Verified Cross-Package `file:line` Chain:**
- **Chain A (`UpdateVM` -> `qvm-template` -> `dom0` `qubes-template-manager` Qt RichText):**
  - `qubes-core-agent-linux:qubes-rpc/qubes.TemplateSearch:1-3`: Runs `qvm-template-repo-query query` inside the untrusted `UpdateVM` (`sys-firewall` / `sys-whonix`) over unverified repository metadata.
  - `qubes-core-admin-client:qubesadmin/tools/qvm_template.py:621, 648-685`: Decodes `stdout` as strict ASCII (`line 621`) and regex-validates `name`, `evr`, `reponame`, `buildtime`, and `licence`, **but performs zero character filtering on `url`, `summary`, or `description`** (`lines 649, 683-685`), allowing arbitrary `<img ...>`, `<table ...>`, `<font ...>`, `<h1>`, `<a href=...>`.
  - `qubes-manager:qubesmanager/qvm_template_gui.py:173-215`: Concatenates `<b>Template name:</b> ... <br>` (which forces Qt `AutoText` widgets into `Qt::RichText` HTML mode) directly with unescaped `self.license` (`line 177`) and `self._description` (`line 214`). *(Audit note on local `HEAD=a37870d`: line `164` wrote `html.escape(str(self._description)) = entry['description']`, a fatal Python `SyntaxError: cannot assign to function call`!)*.
- **Chain B (Backup Archive -> `qubesadmin.backup.restore` -> `dom0` `qubes-backup-restore` Qt RichText):**
  - `qubes-core-admin-client:qubesadmin/backup/restore.py`: Emits logger warnings/errors and exceptions incorporating strings from untrusted backup headers/`qubes.xml`.
  - `qubes-manager:qubesmanager/restore.py:80-83, 285-290`: Wraps unescaped `err_msg` and `log_record.getMessage()` inside `<b><font color="red">...</font></b><br />`, forcing Qt HTML parsing in `dom0`.
- **Chain C (`libqubes-rpc-filecopy` -> `zenity` Pango Markup):**
  - `qubes-core-admin-linux:file-copy-vm/qfile-dom0-agent.c:60-65` and `qubes-core-agent-linux:qubes-rpc/gui-fatal.c:45` (and `qubes-core-admin-linux:dom0-updates/qubes-dom0-update:249`): Invoke `zenity --warning/--error --text <msg>` **without `--no-markup`**, causing `zenity` to parse Pango markup in error strings.

**Triggering Conditions:**
User opens `qubes-template-manager` while `UpdateVM` or an upstream mirror returns HTML in package descriptions; user runs `qubes-backup-restore` GUI on a crafted backup; or `qfile-dom0-agent` / `qfile-unpacker` hits an error on a path containing `<`/`&`.

**Qubes Threat-Model Placement:**
**In Qubes OS Threat Model (Medium-High).** `UpdateVM` and backup archives are explicitly untrusted before `dom0` RPM GPG / user verification.

**Concrete Minimal Fix:**
1. In `qubes-manager:qubesmanager/qvm_template_gui.py:163, 174-215`, keep `self._description = entry['description']` at `line 163` (fixing the `a37870d` `SyntaxError`) and wrap `self.template_name`, `self.version_release`, `self.repository_name`, `self.license`, `self.newest_available_version`, `self.newest_version_repo`, and `self._description` in `html.escape(...)`; in `qubesmanager/restore.py:80, 286, 289`, escape `err_msg` and `log_record.getMessage()` with `html.escape(...)`.
2. In `qubes-core-admin-client:qubesadmin/tools/qvm_template.py:683`, strip control chars and reject `<`/`>` or restrict `summary`/`description` to safe display characters.
3. Pass `--no-markup` to `zenity` in `qfile-dom0-agent.c:62` and `gui-fatal.c:45`.

---

### 10 — MEDIUM: Unsynchronized `qubes.ReceiveUpdates` (`90-default-linux.policy`) Races Active `qubes-dom0-update` and Salt `dom0` Upgrades

**Plain-English Impact:** Because `dom0` allows `UpdateVM` to invoke `qubes.ReceiveUpdates` unsolicited at any time and `qubes-receive-updates` never acquires `qubes-dom0-update.lock`, a compromised `UpdateVM` can wipe and swap `/var/lib/qubes/updates/` (including older signed packages via `--allow-old-pkgs` or major Xen upgrades) right after `qubes-dom0-update` finishes its safety checks or user confirmation.

**Interacting Packages & Exact Upstream Commit SHAs:**
1. `qubes-core-admin-linux` (`27643ac15de4`)
2. `qubes-mgmt-salt-dom0-update` (`320420b`)
3. `qubes-desktop-linux-manager` (`61f1abeab488`, `qui/updater`)

**Source-Verified Cross-Package `file:line` Chain:**
- `qubes-core-admin-linux:qubes-rpc-policy/90-default-linux.policy:2` (live `/etc/qubes/policy.d/90-default-linux.policy:2`): `qubes.ReceiveUpdates * @anyvm dom0 allow`.
- `qubes-core-admin-linux:dom0-updates/qubes-receive-updates:62-80, 104-106, 131-138`: Verifies only `source == updatevm.name` (`line 64`), acquires **no lock**, immediately deletes `/var/lib/qubes/updates/rpm` and `/var/lib/qubes/updates/repodata` via `shutil.rmtree` (`lines 69-72`), canonicalizes RPMs with `rpmcanon --allow-old-pkgs` (`lines 104-106`), verifies any Qubes-signed RPM, and regenerates `repodata` (`lines 131-135`).
- `qubes-core-admin-linux:dom0-updates/qubes-dom0-update:207-214, 428-495` + `qubes-mgmt-salt-dom0-update:update/qubes-dom0.sls:15-21`: `qubes-dom0-update` locks `/var/run/qubes/qubes-dom0-update.lock` (`lines 207-210`), waits for initial `qubes-receive-updates` exit (`line 428`), checks `/var/lib/qubes/updates/rpm/xen-libs-*` for running-VM Xen major upgrade hazards (`lines 439-471`), and then runs `dnf upgrade` (`line 493`) or `qubes-vm-update` -> Salt `update/qubes-dom0.sls:20-21` (`pkg.uptodate: refresh: False`, non-interactive `dnf -y`). During this window (or between GUI download and apply), `UpdateVM` can call `qubes.ReceiveUpdates` again, deleting RPMs mid-`dnf` or substituting unrequested/major-Xen signed RPMs after line 440's check has already passed.

**Triggering Conditions:**
Administrator runs `qubes-dom0-update` or Qubes Update GUI while `UpdateVM` (`sys-firewall` / `sys-whonix`) is compromised; `UpdateVM` triggers a second `qubes.ReceiveUpdates` call after `line 428`.

**Qubes Threat-Model Placement:**
**In Qubes OS Threat Model (Medium).** `UpdateVM` is untrusted in Qubes OS; while RPM GPG verification prevents arbitrary unsigned code execution, bypassing the running-VM Xen upgrade guard (`lines 439-471`), substituting unrequested signed packages during non-interactive Salt `pkg.uptodate`, or corrupting `/var/lib/qubes/updates` mid-transaction violates `dom0` update atomicity. Still **unpatched** on local `fix/security-hardening`.

**Concrete Minimal Fix:**
1. Have `qubes-dom0-update` create a short-lived authorization token/flag file under `/var/run/qubes/receive-updates-expected` while holding `qubes-dom0-update.lock` **only** during the download subcommand (`lines 353-428`), and remove it before `line 438`.
2. In `qubes-core-admin-linux:dom0-updates/qubes-receive-updates:62`, acquire its own exclusive `/var/run/qubes/qubes-receive-updates.lock` **and** refuse to run unless `/var/run/qubes/receive-updates-expected` exists.

---

### 11 — MEDIUM: `qubes.ConnectTCP` Qrexec Policy Literal `+argument` Matching vs Bash Arithmetic / `socat` Port Normalization

**Plain-English Impact:** While VM-side `qubes.ConnectTCP` (`libqrexec/exec.c`) strictly rejects leading zeros and non-digits, `dom0`'s `/etc/qubes-rpc/qubes.ConnectTCP` (`qubes-core-admin`) and `qvm-connect-tcp` (`qubes-core-agent-linux`) validate ports using Bash `[[ "$PORT" -ge 1 ]]` arithmetic and pass `$PORT` directly to `socat`, allowing `+0022` or `++22` to bypass `+22 deny` policy rules.

**Interacting Packages & Exact Upstream Commit SHAs:**
1. `qubes-core-qrexec` (`662cbf08f743`)
2. `qubes-core-admin` (`525f22363206`, live `dom0` `/etc/qubes-rpc/qubes.ConnectTCP`)
3. `qubes-core-agent-linux` (`573c5c057134`)

**Source-Verified Cross-Package `file:line` Chain:**
- `qubes-core-qrexec:qrexec/policy/parser.py:1600`: `Rule.is_match_but_target` compares `self.argument == request.argument` as an exact string (`"+22" != "+0022"` and `"+22" != "++22"`).
- `qubes-core-admin:qubes-rpc/qubes.ConnectTCP:2-6` (live `dom0` `/etc/qubes-rpc/qubes.ConnectTCP:2-6`): Checks `if [[ "$PORT" -ge 1 ]] && [[ "$PORT" -le 65535 ]]; then socat STDIO TCP:localhost:"$PORT"`. In Bash `[[ -ge ]]`, `"0022"` is evaluated as octal `18` (`1 <= 18 <= 65535`), `"++22"` (`$PORT="+22"`) as `22`, and env var names like `"UID"`/`"RANDOM"` are dereferenced as integers — while `socat` parses `0022` and `+22` as decimal port **22**! (Contrast with VM-side `qubes-core-qrexec:libqrexec/exec.c:704-720`, which rejects `*port < '1' || *port > '9'`.)
- `qubes-core-agent-linux:network/qvm-connect-tcp:6, 16-18, 39`: Uses the same `[[ "$1" -ge 1 ]]` check (`line 17`) and interpolates unvalidated `$DOMAIN` into a nested command string `EXEC:"qrexec-client-vm \'$DOMAIN\' qubes.ConnectTCP+$PORT"` (`line 39`).

**Triggering Conditions:**
Administrator configures a `qubes.ConnectTCP` policy denying specific ports (`+22 ... deny`) before a broader `* ... target=dom0 allow` rule, or passes untrusted input to `qvm-connect-tcp`.

**Qubes Threat-Model Placement:**
**Conditional / In Threat Model when custom `ConnectTCP` policies are configured** (default `90-default.policy:38` is `deny`). *(Local `qubes-core-admin` `5995681` added `^[1-9][0-9]{0,4}$` to `dom0` `qubes.ConnectTCP`, while `qvm-connect-tcp` in `qubes-core-agent-linux` remains unpatched.)*

**Concrete Minimal Fix:**
In both `qubes-core-admin:qubes-rpc/qubes.ConnectTCP:5` and `qubes-core-agent-linux:network/qvm-connect-tcp:17`, enforce `[[ "$PORT" =~ ^[1-9][0-9]{0,4}$ ]]` before numeric range comparison, and validate `$DOMAIN` against `^(@[a-zA-Z0-9_:-]+|[a-zA-Z0-9_.-]*)$` in `qvm-connect-tcp`.

---

### 12 — MEDIUM: Lifecycle & Hotplug Desynchronizations Across Suspend/Resume, `netvm=None` QubesDB Cleanup, `qubes-iptables` IPv6 Guard, and `qubes-app-linux-tor`

**Plain-English Impact:** Four cross-package lifecycle seams fall out of sync during host suspend/resume, NetVM disconnection/switching, IPv6 disabling, and Xen interface hotplug: preloaded DispVMs race host suspend, air-gapping a running VM (`netvm=None`) leaves stale IP/DNS in QubesDB, `qubes-iptables` never loads `qubes-ipv6-disabled.nft`, and `sys-tor`'s udev hook fails with an invalid `systemctl` command.

**Interacting Packages & Exact Upstream Commit SHAs:**
1. `qubes-core-admin-linux` (`27643ac15de4`) + `qubes-core-admin` (`525f22363206`)
2. `qubes-core-agent-linux` (`573c5c057134`)
3. `qubes-app-linux-tor` (`c1a9dc8ba9bf`) + `whonix-firewall` (`989ce72a5d73`)

**Source-Verified Cross-Package `file:line` Chains:**
1. **Unawaited Preload Cleanup in `internal.SuspendPre` (`qubes-core-admin-linux` -> `qubes-core-admin`):**
   - `qubes-core-admin-linux:pm-utils/qubes-suspend.service:10-11` -> `pm-utils/52qubes-pause-vms:5-6` invokes `internal.SuspendPre` synchronously before `sleep.target`.
   - `qubes-core-admin:qubes/api/internal.py:304-315` calls `qube.remove_preload_excess(0, reason="system wants to suspend")`, which in `qubes/vm/mix/dvmtemplate.py:847-851` **synchronously clears** `preload-dispvm` (making `dispvm.is_preload == False`) and schedules `asyncio.ensure_future(dispvm.cleanup())` **without awaiting it**. If a preload is mid-startup (`Running`), it is omitted from `previously_paused` (`lines 309-313`), suspended at `line 371`, and resumed on wake (`internal.SuspendPost`, `line 416`) as an active unrequested VM (if `cleanup()` lost the race or failed); if no non-paused VMs are running, `suspend_pre()` returns to `systemd-sleep` before `dispvm.cleanup()` executes a single step. (Also note `qubes/vm/dispvm.py:84-85` and `linux/aux-tools/preload-dispvm:21-22`: `int(value) if value else value` returns `""` instead of `0` when `dom0` `preload-dispvm-max=""`.)
2. **Unreachable `netvm=None` & IPv6 QubesDB Cleanup (`qubes-core-admin` -> `qubes-core-agent-linux` / `whonix-firewall`):**
   - `qubes-core-admin:qubes/vm/qubesvm.py:3260-3273` implements `# netvm set to None — remove network entries` inside `update_qdb_netvm_entries()`, **but `qubes/vm/mix/net.py:640-649` (`on_property_set_netvm`) returns early at `if newvalue is None: return` (`line 640`) and `apply_deferred_netvm` (`line 382`) skips `property-set:netvm` when `self.netvm` is `None`**, making `qubesvm.py:3260-3273` unreachable dead code! Likewise, `qubesvm.py:3254-3259` never removes `/qubes-ip6` / `/qubes-gateway6` when switching from an IPv6 NetVM to an IPv4-only NetVM, causing `qubes-core-agent-linux:network/setup-ip:231-233` to configure stale IPv6 addresses, and `whonix-firewall:usr/bin/whonix-workstation-firewall:50-51` caches `/qubes-gateway` once at boot without reloading when `update_qdb_netvm_entries()` updates `/qubes-gateway` on NetVM change.
3. **Dead `qubes-ipv6-disabled.nft` Guard (`qubes-core-admin` -> `qubes-core-agent-linux`):**
   - `qubes-core-admin:qubes/vm/qubesvm.py:3254-3259` omits `/qubes-ip6` and `/qubes-netvm-gateway6` when IPv6 is disabled, expecting `qubes-core-agent-linux:network/qubes-iptables:33-40` to load `qubes-ipv6-disabled.nft` (`policy drop`). However, `qubes-iptables:59` passes `ipt="ipv6"` while `line 38` checks `[ "$ipt" = "ip6tables" ]`, so `qubes-ipv6-disabled.nft` is **never loaded** in upstream 4.3.2 (`573c5c057134`; fixed locally in `6de1b6a`).
4. **Broken `qubes-app-linux-tor` Hotplug Udev Hook (`qubes-core-admin` -> `qubes-app-linux-tor`):**
   - When `qubes-core-admin:qubes/vm/mix/net.py:452` hot-attaches a Xen `eth*` interface after a NetVM restart, `qubes-app-linux-tor:99-qubes-tor-hook.rules:1` runs `/bin/systemctl --no-block qubes-tor.service` — **missing the `try-restart`/`restart` subcommand**, failing with `Unknown command verb qubes-tor.service`.

**Triggering Conditions:**
Host S3/S0ix suspend with preloaded DispVMs; setting `qvm-prefs <running-vm> netvm ""` or switching between IPv6/IPv4 or multiple Whonix-Gateways; booting any VM with IPv6 disabled; restarting `sys-tor`'s upstream NetVM.

**Qubes Threat-Model Placement:**
**Defense-in-Depth / Operational Edge-Condition Hardening** (except IPv6-disabled filter expectation in custom NetVMs).

**Concrete Minimal Fix:**
1. Make `remove_preload_excess` return cleanup tasks (or add `async remove_preload_excess_async`) and `await` them in `qubes/api/internal.py:306` before computing `previously_paused`; fix `get_preload_max` (`dispvm.py:85`, `preload-dispvm:22`) to `return int(value) if value else (0 if value is not None else None)`.
2. In `qubes/vm/mix/net.py:640`, call `if self.is_running(): self.update_qdb_netvm_entries()` **before** `if newvalue is None: return` (and unconditionally in `apply_deferred_netvm`), and add `else: self.untrusted_qdb.rm("/qubes-ip6")` / `rm("/qubes-gateway6")` in `qubes/vm/qubesvm.py:3255-3259`.
3. In `qubes-core-agent-linux:network/qubes-iptables:38`, check `[ "$ipt" = "ipv6" ]` (matching `qubes-ipv6-disabled.nft`).
4. In `qubes-app-linux-tor:99-qubes-tor-hook.rules:1`, change `systemctl --no-block qubes-tor.service` to `systemctl --no-block try-restart qubes-tor.service`, and add a `qubes-network-uplink` / IP-change reload drop-in for `whonix-firewall`.

---

## Clean Cross-Software Seams Audited & Confirmed Sound

To prevent false positives in downstream remediation, the following cross-software boundaries were audited end-to-end and verified sound:
- **Libvirt Domain/Device XML Generation (`qubes-core-admin` -> `qubes-core-libvirt` / `libxl`):** `qubes/app.py:1374-1383` initializes `jinja2.Environment(..., StrictUndefined, autoescape=True)`, preventing XML attribute/element injection across `templates/libvirt/xen.xml` and `templates/libvirt/devices/{block,net,pci}.xml`.
- **Guest Notification Proxy (`qubes-notification-proxy` -> `dom0` `xfce4-notifyd`):** `src/lib.rs:201-264, 369-406, 722-742` strictly validates RGBA dimensions/rowstride, caps lines (`500 x 1000` chars to prevent `xfce4-notifyd` CPU hangs), filters codepoints via `qubes_pure_code_point_safe_for_display`, and XML-escapes `<`, `>`, `&`, `'`, `"` in `body` whenever `BODY_MARKUP` is advertised.
- **AppMenu Sync & Menu Rendering (`qubes-desktop-linux-common` -> `qubes-desktop-linux-menu`):** `qubesappmenus/receive.py:62-71, 161-202, 266-274` enforces strict key/category whitelists and `qubes.StartApp+<name>` invocation, while `qubes_menu/utils.py:83, 135, 160-165` escapes all labels with `GLib.markup_escape_text()`.
- **AppMenu Icon Extraction (`qubes-core-agent-linux` `qubes.GetImageRGBA` -> `qubes-linux-utils` `qubesimgconverter`):** `imgconverter/qubesimgconverter/__init__.py:40-53, 188-200` bounds header length and `MAX_WIDTH x MAX_HEIGHT` raw RGBA stream reads before invoking `gm`/`PIL` in `dom0`.
- **Qrexec Confirmation Agent & `@default` Ask Target Collection (`qubes-core-qrexec`):** `qrexec/tools/qrexec_policy_agent.py:561-574, 658-662` escapes `service`, `argument`, `source`, and `target` via `GLib.markup_escape_text()`, `lib/qubes-rpc-multiplexer:30-36` separates `@keyword` (`QREXEC_REQUESTED_TARGET_KEYWORD`) from domain `name` (`QREXEC_REQUESTED_TARGET`), and `AbstractPolicy.collect_targets_for_ask` (`qrexec/policy/parser.py:1880-1904`) iterates rules in reverse so higher-priority `deny` rules (`80-whonix.policy:38,43,48`) properly subtract clearnet targets from lower-priority `ask` expansions.
- **VM Notes (`qubes-core-admin` -> `qubes-manager`):** `qubesmanager/settings.py:1866, 1884` uses `QPlainTextEdit.setPlainText()` / `toPlainText()`, preventing RichText HTML interpretation of `vm.notes`.
