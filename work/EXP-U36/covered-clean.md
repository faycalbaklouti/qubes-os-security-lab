# EXP-U36: Clean Surfaces Audited on Qubes OS R4.4 (`main`)

All surfaces below were audited both in upstream `main` source (compared against `release4.3`) and live in private nested Qubes OS R4.4 development lab `u36` on `aws4` (overlay of `/srv/e2e/base/base-r44dev-20261214.qcow2`, KSM on at L0, dom0 `boot_id=dd0eb0cf-7552-4e84-ad92-4d162043bd03`, `qubes-core-dom0-4.4.1-1.96.fc41` = `qubes-core-admin` `main` `e4f81ba169bc` [upstream head `a9419362d5b9` read], `qubes-core-agent-4.4.2-1.42.fc44` = `qubes-core-agent-linux` `main` `573c5c057134`, `qubes-utils-libs-4.4.0-1.20.fc44` = `qubes-linux-utils` `main` `3272160ced6a`, `qubes-core-admin-addon-whonix-4.4.0-1.4.fc41` = `main` `cc2b3689`, `qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41` [upstream `main` `a889f199` read], Xen `4.22.0-1.18.fc41`, kernel `6.18.66-2.qubes.33.fc41`), plus an ASan+UBSan build of `vm-log.c` on `aws2` (`boot_id=e8ad5338-df7d-4ce8-b79d-67546ebeb636`).

## 1. Deferred Templates (`qubes-core-admin` `main` `e4f81ba169bc` / `a9419362d5b9`)

1. **AppVM and named `DispVM` live root volume, `/qubes-base-template`, and deferred application on shutdown (`qubes/vm/appvm.py:31-109,180-209`, `qubes/vm/dispvm.py:861-870,941-960`, `logs/d1_appvm.py.log`, `logs/d2_disp.py.log`):**
   - Changing `template` on a running `AppVM` (`fedora-44-xfce -> debian-13-xfce -> whonix-workstation-18 -> fedora-44-xfce -> debian-13-xfce`) keeps `volumes["root"].source` pointed at `qubes_dom0/vm-fedora-44-xfce-root`, `/qubes-base-template` inside the guest at `fedora-44-xfce`, and `/etc/os-release` at `ID=fedora` until shutdown (`S1`–`S2d`).
   - Reverting `template` back to `active_template` while running (`S2c`) deletes the explicit `active_template` override (`property_is_default("active_template") == True`).
   - On `domain-shutdown`, `apply_deferred_template()` deletes `active_template`, calls `template_changed_update_storage_tree()`, switches `volumes["root"].source` to `qubes_dom0/vm-debian-13-xfce-root`, and the next `qvm-start` boots Debian 13 (`ID=debian`, `/qubes-base-template = debian-13-xfce`).
   - Changing `template` on a running named `DispVM` (`auto_cleanup=False`, `test-dvm -> test-dvm2` in `d2_disp.py.log` `A1`–`A4`) likewise defers root and private volume source changes until shutdown, after which `root` points to `vm-debian-13-xfce-root`, `private` points to `vm-test-dvm2-private`, `default_dispvm` updates to `test-dvm2 (D)`, and the next boot runs `ID=debian` (`/qubes-base-template = test-dvm2`).
   - Changing `template` on a halted disposable template (`test-dvm2: debian -> fedora`, `d2_disp.py.log` `B0`–`B2`, `p1_preload_main.py.log` `3`) keeps a running named `DispVM` booted on Debian (`root_source = vm-debian-13-xfce-root`) until `named-disp` shuts down, whereupon `apply_deferred_template()` (`appvm.py:86-97`, commit `12745f48`) reconciles `named-disp:root` to `vm-fedora-44-xfce-root`. (Non-security observation `O1`: while `named-disp` is still running before shutdown, `CheckWithTemplate` without `+deferred` follows `named-disp.active_template` = `test-dvm2` -> `test-dvm2.active_template` = `fedora-44-xfce`, reporting `fedora` because `test-dvm2` itself was halted when switched.)
   - Firewall rules (`qvm-firewall work-test list`) and own tags (`exp-own-tag`) remain intact across deferred and applied template transitions (`d1_appvm.py.log`).

2. **`active_template` and `PROHIBITED_*` enforcement over the Admin API (`qubes/ext/admin.py:29-40,54-110`, `logs/d1_appvm.py.log`, `logs/d5_admin_matrix.py.log`, `logs/d5b_target_dom0.py.log`):**
   - `PROHIBITED_PROPERTIES` (`active_template`, `allowed_reboots_counter`) blocks `admin.vm.property.Set` and `admin.vm.property.Reset` for both `dom0` and scoped non-dom0 callers (`PermissionDenied: changing this property is prohibited by qubes.ext.admin.AdminExtension`).
   - `PROHIBITED_FEATURES` (`deferred-netvm-original`, `preload-dispvm`, `preload-dispvm-completed`, `preload-dispvm-in-progress`) and `PROTECTED_TAG_PREFIXES` (`created-by-`, `guivm-`, `audiovm-`, `relayvm-` for non-`AdminVM` callers) all denied `Set` attempts from a scoped `target=dom0` management qube (`d5b_target_dom0.py.log`).
   - `property-pre-reset:template` (`appvm.py:192-203`, `dispvm.py:905-919`) blocks unsetting `template`, and running `auto_cleanup=True` disposables reject `template` changes (`dispvm.py:920-940`: `QubesVMNotHaltedError`).

3. **`admin.vm.feature.CheckWithTemplate` and `CheckWithTemplateAndAdminVM` with and without `+deferred` (`qubes/api/admin.py:1425-1515`, `qubes/features.py:193-226`, `logs/d5_admin_matrix.py.log`, `logs/d5b_target_dom0.py.log`):**
   - With `target=dom0` and wildcard `*`, calling `CheckWithTemplate+u36-tpl-feat` on running `sender2` (`active_template=fedora-44-xfce`, `template=debian-13-xfce`) returned `from-fedora`, while `CheckWithTemplate+u36-tpl-feat+deferred` returned `from-debian` (`d5b_target_dom0.py.log`).
   - Under a narrow policy rule allowing only `+u36-tpl-feat`, qrexec policy denied `+u36-tpl-feat+deferred` (`rc=126 Request refused`), preventing unauthorized deferred-feature reads; out-of-scope targets (`vault`) were denied for all calls. (Unknown `+option` suffixes falling back to `active=True` is already tracked in `QubesOS/qubes-issues#11374` / `QubesOS/qubes-core-admin#1017`.)

4. **EXP-U23 R4.4 Admin API delta methods (`logs/d5_admin_matrix.py.log`, `logs/d5b_target_dom0.py.log`):**
   - Only one new `admin.*` method was added between `release4.3` and `main`: `admin.backup.Dom0HomeSize` (`e2a9e448`), routed via `include/admin-global-ro` (`90-admin-default.policy:41`, empty by default; returns integer byte count when granted).
   - `admin.backup.Info` moved to `scope="global"` (`bb914b2d`, `include/admin-global-ro`) and filters its summary through `self.fire_event_for_filter(self.app.domains)` (`api/admin.py:2585-2587`).
   - `admin.vm.volume.Clear` and `CloneTo` on a running qube are refused on `main` (`1431e95c`; `Clear` returned `QubesVMNotHaltedError` in `d5b_target_dom0.py.log`), while `admin.vm.volume.Set.ephemeral` on `volatile` of a running qube is intentionally permitted (`9b92297c`).
   - `admin.vm.List` filtered `dom0` enumeration to `['dom0', 'sender2']` for `work-test`, hiding `vault`, `personal`, and `anon-whonix`.

5. **Cloning a running qube with a deferred template change (`logs/d4_clone.py.log`):**
   - `qvm-clone work-test work-clone` while `work-test` ran Fedora with deferred `template=debian-13-xfce` created halted `work-clone` cleanly on `debian-13-xfce` (`active_template = debian-13-xfce (D)`, `root_source = vm-debian-13-xfce-root`, booted `ID=debian`).

## 2. `qubes.Log` / `vm-log.c` (`qubes-core-agent-linux` `main` `573c5c057134`, `qubes-linux-utils` `main` `3272160ced6a`)

1. **Shipped policy and 204-repo ecosystem scan (`logs/l0_probe.py.log`, `logs/src-grep-qubes-log.txt`, `logs/gh-search-syslog.json`):**
   - Across all 204 `QubesOS/*` default branches, only `/usr/lib/qubes/vm-log` (`/etc/qubes-rpc/qubes.Log`) exists on `main`. No `/etc/qubes/policy.d/` rule allows `qubes.Log` (`deny (no matching rule found)` across all 6 tested pairs), no `/etc/qubes/rpc-config/qubes.Log` exists, and no sender daemon or `sys-log` Salt formula is merged yet (open PR `qubes-linux-utils#152` adds optional colored logs support).

2. **Sender identity from `QREXEC_REMOTE_DOMAIN` and spoof resistance (`qubes-rpc/vm-log.c:299-317,158-175,243-247`, `logs/l1_log_identity.py.log`, `logs/l3_log_edge.py.log`, `asan/harness-output.txt`):**
   - Identity comes solely from `QREXEC_REMOTE_DOMAIN` and must pass `qubes_pure_is_valid_qube_name()` before any back end opens. Unset and 9 invalid domain names exited 1 with 0 bytes logged; forged body lines (`"sender2 <6> ..."`, `"qubes.Log(sender2)[1]: ..."`) stayed tagged `SYSLOG_IDENTIFIER="qubes.Log(work-test)"` in journald (`_UID="1000"`, `_COMM="qubes.Log"`).

3. **Control-character / UTF-8 sanitizing, format-string safety, and ASan+UBSan verification (`qubes-rpc/vm-log.c:96-175,193-295`, `logs/l1_log_identity.py.log`, `asan/harness-output.txt`):**
   - `qubes_pure_sanitize_string_safe_for_display()` replaces ASCII control bytes, `U+202E` RLO, invalid UTF-8, and overlong encodings with `_` while preserving printable UTF-8.
   - All `syslog()` / `fprintf()` calls use `"%s"` format specifiers (`"bogus %s %n value"` logged literally).
   - With `__syslog_chk` and `syslog` both intercepted in `asan/qdb_stub.c`, **3,986 ASan+UBSan runs** and **33,631 output lines** across `file`, `syslog`, and `stderr` back ends (lengths `4088..4103`, `8191..8193`, `65536`, `1048576`, all bytes `0x01..0xFF`, embedded NULs, 14 priority prefixes, 8 malformed `log-backend` values, QubesDB failure, and 3,000 seeded random inputs) produced **0 sanitizer reports and 0 bad outputs**.

4. **Log-qube-down behavior (`logs/l3b_log_enospc.py.log`, `logs/l3c_log_rest.py.log`):**
   - Halted `logvm` with default `allow` (`autostart=yes`) autostarted `logvm` and logged the message (`rc=0`); `allow autostart=no` returned `Request refused` without starting `logvm`; `qvm-kill logvm` mid-stream closed vchan and `qrexec-client-vm` exited `rc=255`.

## 3. `vm-config` Isolation (`qubes/ext/vm_config.py`, `logs/v1_vm_config.py.log`, `logs/v1b_template_noninherit.log`, `logs/p1_preload_main.py.log`)

- Only `vm-config.<name>` features reach `/vm-config/<name>` in QubesDB (`<= 52`-byte ASCII-letter-prefixed key names, `<= 3,071`-byte values); runtime sets and `--unset` deletes update `/vm-config/` immediately; `/` in feature names is rejected by `_validate_feature_name` (`ProtocolError`).
- `vm-config.*` on a `TemplateVM` does not export to `AppVM`s (`v1b_template_noninherit.log`), whereas `vm-config.*` on a disposable template copies to its disposables (`p1_preload_main.py.log` `from-dvm = dvm-copied`).
- Guest `qubes.FeaturesRequest` cannot set `vm-config.*` on itself or its template, and guest-local `qubesdb-write /vm-config/...` never reaches `dom0` or other qubes (`v1_vm_config.py.log` `4c`–`4d`).

## 4. Preloaded Disposables on `main` and Main-Only Cache, Tracing, and Memory Reporting (`logs/p1_preload_main.py.log`, `logs/d5_admin_matrix.py.log`, `logs/d5b_target_dom0.py.log`)

1. **Preloaded disposable lifecycle, `ephemeral-storage` (`c7ad6884`), and non-force shutdown (`bb75f085`):**
   - Preloaded disposables start hidden (`internal=1`), reach `Paused` with `preload-dispvm-completed=1`, hand over transparently on `qvm-run --dispvm=...`, and refill the gap (`p1_preload_main.py.log` `1`–`2`).
   - Switching a **halted** disposable template (`fedora -> debian`, step `3`) or shutting down a **running** disposable template with a deferred switch (`debian -> fedora`, step `4a`) discards the old preload and preloads the new template (`ID=debian` / `ID=fedora`).
   - `qvm-shutdown --wait` without `--force` on a paused preloaded disposable (`disp7675`, step `5`) cleanly destroys and removes the preload (`bb75f085`).
   - `ephemeral-storage=1` on `test-dvm` (`c7ad6884`, step `5`) exports `/qubes-ephemeral-storage = 1`, attaches `xvda` (`root`) and `xvdb` (`private`) read-only (`RO=1`) with ephemeral `xvde` (`private-changes`) backing `/rw`, and unsetting `ephemeral-storage` immediately invalidates and cleans up any preload (`disp9511`).

2. **`SystemInfoCache` `domain-add`/`domain-delete` invalidation (`01972b6d`), API-call tracing (`807a9a30`, `b5bdaba5`), and `admin.vm.Stats` / `query_xs_memory` (`4c9e3d0b`, `afad6416`, `e66c5ae8`):**
   - `domain-add` and `domain-delete` invalidate `SystemInfoCache` immediately (`d5_admin_matrix.py.log` `1`).
   - `--log-dom0-call` / `QUBES_LOG_DOM0_CALL` is off by default in `qubesd.service` and logs only payload byte count (`len(untrusted_payload)`), never payload bytes.
   - Live `admin.vm.Stats+` from scoped `work-test` on `dom0` emitted stats only for `['dom0', 'sender2']` (`d5b_target_dom0.py.log`), confirming `4c9e3d0b` closes the out-of-scope stats leak from R4.3.
   - With `maxmem=500`, `xenstored`'s 2,048-byte entry quota blocked a 4,305-digit guest `xenstore-write` to `memory/meminfo` (`write_rc=1`), preventing `query_xs_memory()` (`qubes/app.py:605`) from reaching Python's 4,300-digit `int()` `ValueError`, while negative, non-ASCII, and non-digit strings were cleanly ignored (`d5b_target_dom0.py.log` `2`).
