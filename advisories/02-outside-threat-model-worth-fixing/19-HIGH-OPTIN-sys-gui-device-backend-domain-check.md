# Opt-in GUI domains (`sys-gui*`) can seize dom0 PCI and `sys-usb` devices; device blocklists and protected-tag guards can be bypassed

> **Upstream maintainer clarification (2 December 2026, [`QubesOS/qubes-issues#11323`](https://github.com/QubesOS/qubes-issues/issues/11323)) — retracted as a security bug (`R: not applicable — working as intended`):**
> Qubes OS project lead Marek Marczykowski-Górecki (`marmarek`) confirmed that both `H05A-04` and `H05A-03` are intentional upstream design choices rather than vulnerabilities: (1) the `sys-gui` Salt formula intentionally delegates full system control (`admin-global-permissions: 'rwx'`), whereas a limited `sys-gui` disables `admin-global-permissions` (removing device-modification rights altogether); and (2) `devices_denied` is an intentional UI safeguard against accidental manual click-to-attach in the tray (`mode == 'manual'`), as stated in the Qubes Global Config UI. Accordingly, `H05A-04` and `H05A-03` are **retracted as security claims** and kept here for historical audit completeness only.


| | |
|---|---|
| **Finding IDs** | `H05A-04` (**HIGH** in opt-in `sys-gui*` / delegated management setups), `H05A-03` (**MEDIUM**), `H05A-05` (**MEDIUM** standalone; escalated on default installs via `H05B-02`) |
| **Severity** | **HIGH (opt-in `sys-gui*` / `admin-local-rwx` configurations)** for `H05A-04`; **MEDIUM** for `H05A-03` and `H05A-05` |
| **Why this is outside the default QSB folder** | All three are confirmed defects present in live Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`) and upstream `qubes-core-admin` (`afb194637fe5`). They are placed here under the strict common-installation QSB bar (`v05a-admin-fw-api`: `CONFIRMED_NON_QSB` for all three): **1)** `H05A-04` requires an opt-in GUI domain (`qvm.sys-gui`, `qvm.sys-gui-gpu`, or `qvm.sys-gui-vnc`) or a custom partitioned management qube — on a default Qubes 4.3.2 install, `/etc/qubes/policy.d/include/admin-local-rwx` is empty (comments only). *(If the Qubes Security Team considers opt-in `sys-gui*` deployments in-scope for QSBs, `H05A-04` is QSB-grade.)* **2)** `H05A-03` requires either user-configured Device Blocks paired with an auto-attached USB port or a restricted caller holding `Attach` permission. **3)** Standalone `H05A-05` requires a non-dom0 caller holding both self `feature.Set` and `Create.*` *(note: the default-install `--paranoid-mode` escalation of `H05A-05` via `H05B-02` IS live-proven and published in folder 01 at [`03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md`](../01-in-qubes-threat-model-qsb/03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md))*. |
| **How it was proven** | Live `dom0` policy and code parity check on Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`) + deterministic unit tests against real upstream `qubes-core-admin` classes (`reproducers/H05A-01-to-05-core-admin-firewall-and-devices/test_invariants.py`, `5/5 OK`, independently re-run by `v05a`). **Honest proof bound:** an end-to-end live `sys-gui` Salt deployment PoC was not executed on the lab VM. |
| **Affected packages** | `qubes-core-admin` (`origin/HEAD` `afb194637fe5`, live `qubes-core-dom0-4.3.53-1.fc41`) |
| **Adversarial review** | Hunter [`h05a-admin-fw-api`](../../verification/adversarial-review/third-pass/h05a-admin-fw-api-result.json) -> Opposite-family verifier [`v05a-admin-fw-api`](../../verification/adversarial-review/third-pass/v05a-admin-fw-api-verdict.json) (`CONFIRMED_NON_QSB` on `H05A-03`, `H05A-04`, `H05A-05`) |
| **Reproducer** | [`reproducers/H05A-01-to-05-core-admin-firewall-and-devices/test_invariants.py`](../../reproducers/H05A-01-to-05-core-admin-firewall-and-devices/test_invariants.py) |
| **Verified fix** | [`patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch`](../../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch) |

## Plain-English summary

Three authorization gaps in `dom0`'s Admin API (`qubes-core-admin`) weaken device isolation and tag protection in opt-in management and device-blocking setups:

1. **Missing `backend_domain` authorization check in device Admin APIs (`H05A-04`):** When a GUI domain (`sys-gui`, `sys-gui-gpu`, or `sys-gui-vnc`) or any `admin-local-rwx` management qube assigns or attaches a device to one of its managed qubes, `dom0` checks only whether the caller controls the **target** qube — never whether the caller is authorized on the **backend** qube providing the device. A compromised `sys-gui*` can therefore assign `sys-usb` wildcard USB devices (`sys-usb+_+_`) or even **`dom0` PCI controllers** (`dom0+<bdf>+_`) to a managed HVM qube, causing `dom0` to unbind host PCI hardware (such as storage controllers) and pass DMA-capable devices straight into the attacker's qube.
2. **Per-qube `devices_denied` blocklist bypassed by `mode='auto-attach'` and port auto-attachment (`H05A-03`):** `dom0` enforces `devices_denied` (configured under Qubes Global Config -> Device Attachments -> Device Blocks) at only one place: `AdminExtension.on_device_attach`, and only when `mode == 'manual'`. Passing `mode='auto-attach'` in the `admin.vm.device.<class>.Attach` payload skips the check completely, and `Assign` / automatic port attachment (`qubes/ext/utils.py`, `block.py`, `qubesusbproxy`, `mic.py`) never consult `devices_denied` at all.
3. **`tag-created-vm-with` and `set-created-guivm` bypass `PROTECTED_TAG_PREFIXES` (`H05A-05`):** Non-dom0 qube creators can set `tag-created-vm-with` on themselves so `AdminExtension.on_tag_add()` stamps protected tags (`created-by-dom0`, `guivm-*`, `audiovm-*`, `relayvm-*`) and privileged policy tags (`backup-restore-mgmt`) directly in Python, bypassing `admin.vm.tag.Set` restrictions. Additionally, live Qubes 4.3.53 lacks upstream `main`'s `PROTECTED_TAG_PREFIXES` (`guivm-`, `audiovm-`, `relayvm-`), `PROHIBITED_PROPERTIES`, and `admin_vm_stats` permission filter.

## Technical details

### 1. Missing `backend_domain` authorization check (`H05A-04`)

- **Code paths:** `qubes-core-admin/qubes/api/admin.py:2039-2214` (`load_device_info()` at `2070-2086`), `qubes/device_protocol.py:604-623, 1360-1377` (live `319-327/551+`), `qubes/ext/admin.py:221-250`, `qubes/ext/pci.py:525-560`, `qubes-rpc-policy/90-admin-default.policy.header:23-38`, and Salt formula `qubes-mgmt-salt-dom0-virtual-machines/qvm/template-gui.jinja:55-60`.
- **Policy wiring (verified on live `dom0`):** `/etc/qubes/policy.d/90-admin-default.policy` maps `admin.vm.device.{mic,usb,block,pci}.{Assign,Attach,Detach,Unassign,Set.assignment}` to `include/admin-local-rwx` with argument `*`. Every GUI-domain Salt state (`sys-gui`, `sys-gui-gpu`, `sys-gui-vnc`) calls `gui_common()`, appending `<sys-gui> @tag:guivm-<sys-gui> allow target=dom0` and `<sys-gui> <sys-gui> allow target=dom0` to `include/admin-local-rwx` (and `50-gui` additionally grants `admin.vm.device.pci.Available * dom0 allow`).
- **Missing check:** `load_device_info()` parses `<backend>+<port>:<devid>` from `self.arg`, and `QubesAdminAPI` / `AdminExtension` never calls `self.policy_allows()` on `backend_domain`.
  - **Wildcard USB/Block seizure:** `VirtualDevice._parse('sys-usb+_+_')` produces `Port(sys-usb, '*', 'usb')` with `device_id='*'`. Calling `admin.vm.device.usb.Assign+sys-usb+_+_` with `mode='auto-attach'` matches every device on `sys-usb` (`DeviceAssignment.devices`) and writes `allow,user=root` entries into `/etc/qubes-rpc/policy/qubes.USB+<port>`.
  - **`dom0` PCI seizure:** Calling `admin.vm.device.pci.Assign+dom0+<bdf>+_` with `mode='required' _permissive='True' _no-strict-reset='True'` on a managed HVM qube and starting it causes `PCIDeviceExtension.on_domain_pre_start()` to unbind the device from `dom0` via libvirt `nodeDeviceLookupByName().dettach()` and pass it to the HVM.
  - **Hidden-VM existence oracle:** `VirtualDevice.from_qarg()` indexes `app.domains[backend_name]` *before* `fire_event_for_permission()`, aborting with an unhandled `KeyError` for non-existent VM names versus returning a structured Admin API response for existing hidden VMs (violating `doc/qubes-api.rst:28-31`).
- **Verification:** `test_invariants.py::test_3_device_api_missing_backend_auth_and_vm_leak` confirmed (with `AdminExtension.policy_allows` mocked to `False`) that `sys-gui` assigned `sys-usb+_+_` to `work` (matching `sys-usb`'s YubiKey) and distinguished a non-existent VM (`KeyError`) from `secret-vault`.

### 2. Per-qube `devices_denied` blocklist bypass (`H05A-03`)

- **Code paths:** `qubes/ext/admin.py:221-250` (live `206-229`), `qubes/api/admin.py:2050-2068, 2129-2144`, `qubes/devices.py:188-297` (live `181`), `qubes/ext/utils.py:83-175`, `qubes/ext/block.py:588-636`, `qubesusbproxy/core3ext.py:547-578`.
- **Root cause:** `AdminExtension.on_device_attach()` begins with `if mode != 'manual': return` (`ext/admin.py:231`, live `209-210`). `vm_device_attach()` deserializes `mode` from `untrusted_payload`, and `DeviceCollection.attach()` never requires `AssignmentMode.MANUAL` or checks `dest.devices_denied`. Likewise, `vm_device_assign()` and all auto-attach handlers (`device_list_change()`, `on_domain_start()`, USB/block/mic extensions) never check `dest.devices_denied`.
- **Verification:** `test_invariants.py::test_4_devices_denied_bypass_via_attach_mode_and_auto_attach` confirmed that on a qube with `devices_denied = 'u03****'` (HID keyboards blocked), an empty `Attach` payload raised `PermissionDenied('Device exposes a banned interface: u030101')`, whereas payload `b"mode='auto-attach'"` attached the banned keyboard and `device_list_change()` auto-attached it on assigned port `2-1`.

### 3. `tag-created-vm-with` / `set-created-guivm` bypass & 4.3.53 parity gap (`H05A-05`)

- **Code paths:** `qubes/ext/admin.py:30-35, 52, 94-109, 212-220` (live `30-35, 192-198`), `qubes/ext/gui.py:210-219`, `qubes/api/admin.py:1732-1742` (live `1303-1314`).
- **Root cause:** `PROHIBITED_FEATURES` omits `tag-created-vm-with` and `set-created-guivm`. When a non-AdminVM creator calls `admin.vm.Create.*`, `vm.tags.add('created-by-' + str(self.src))` fires `AdminExtension.on_tag_add()`, which iterates over `created_by.features.get('tag-created-vm-with', '').split()` and calls `vm.tags.add()` directly — bypassing `PROTECTED_TAG_PREFIXES` and `admin.vm.tag.Set` policy.
- **Live 4.3.53 backport gap:** Verified live in `/usr/lib/python3.13/site-packages/qubes/ext/admin.py`: Qubes 4.3.53 has **no** `PROTECTED_TAG_PREFIXES` symbol (only `created-by-` is checked on `tag.Set`, leaving `guivm-`, `audiovm-`, `relayvm-` unprotected in the extension), **no** `PROHIBITED_PROPERTIES`, and **no** `admin_vm_stats` permission filter.
- **Minor partial-state bug:** Because `vm.tags.add()` runs after `add_new_vm()` and before `try: await vm.create_on_disk() except: del self.app.domains[vm]`, an invalid tag token in `tag-created-vm-with` or non-existent VM in `set-created-guivm` leaves an uncreated VM object in `app.domains`.
- **Verification:** `test_invariants.py::test_5_tag_created_vm_with_forges_protected_tags` confirmed forging `created-by-dom0`, `guivm-dom0`, and `backup-restore-mgmt`.

## Am I affected? (Safe `dom0` self-check)

```bash
# 1. Check whether any non-dom0 qube has admin-local-rwx or admin-global-rwx (H05A-04 / H05A-05):
grep -v '^\s*#\|^\s*$' /etc/qubes/policy.d/include/admin-local-rwx /etc/qubes/policy.d/include/admin-global-rwx

# 2. Check whether any qube uses devices_denied alongside port assignments (H05A-03):
qvm-ls --raw-list | while read -r vm; do
  denied=$(qvm-features "$vm" devices_denied 2>/dev/null || true)
  [ -n "$denied" ] && echo "$vm: devices_denied=$denied"
done

# 3. Check 4.3.53 PROTECTED_TAG_PREFIXES parity gap (H05A-05):
grep -c 'PROTECTED_TAG_PREFIXES' /usr/lib/python3.*/site-packages/qubes/ext/admin.py
```

If Check 1 returns no lines, you do not have `sys-gui*` or a delegated management qube (`H05A-04` and standalone `H05A-05` do not apply; see folder 01 [`03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md`](../01-in-qubes-threat-model-qsb/03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md) for the default-install `--paranoid-mode` exposure).

## Workaround, fix, and verification

- **Immediate workaround (opt-in `sys-gui*` deployments):** Until patched, add explicit deny rules in `/etc/qubes/policy.d/30-hardened-gui-devices.policy` blocking `admin.vm.device.pci.*` from `sys-gui*` (`admin.vm.device.pci.Assign * sys-gui @anyvm deny`, etc.), and avoid pairing `devices_denied` with `auto-attach` USB port assignments.
- **Permanent fix:** [`patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch`](../../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch) adds backend-domain authorization checks and `KeyError -> PermissionDenied` handling on device APIs, enforces `devices_denied` centrally across `Attach` (requiring `mode == 'manual'`) and auto-attach paths, adds `tag-created-vm-with` and `set-created-guivm` to `PROHIBITED_FEATURES`, and enforces `PROTECTED_TAG_PREFIXES` inside `on_tag_add()`.
- **Verify after patching:** Run `python3 reproducers/H05A-01-to-05-core-admin-firewall-and-devices/test_invariants.py` (pre-fix tests demonstrate the bypasses; patched `qubes-core-admin` rejects cross-backend device assignment, `mode='auto-attach'`/`device_list_change` on denied interfaces, and `tag-created-vm-with` from non-AdminVM callers).
