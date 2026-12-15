# EXP-U18: surfaces audited that held up, or are not findings

Code: qubes-core-admin `main` d6f47cb4 (2026-12-11) and `release4.3` d092db8b (2026-12-12); installed qubes-core-dom0 4.3.53 in the lab;
qubes-core-agent-linux `main` 573c5c05; Xen 4.19.6 + Qubes R4.3 patches (`/srv/qubes-lab/tcb/xen-4.19` base 1e04cd7c) and upstream staging.

## qubes/ext/pci.py (main), line by line

| Lines | Code | Verdict |
|---|---|---|
| 56-109 | `load_pci_classes`, `pcidev_class`, `pcidev_interface` | Reads dom0's own `pci.ids` and libvirt node-device XML (dom0 data). Empty-line handling fixed upstream (release4.3 -> main diff). Clean. |
| 112-139 | `attached_devices()` | Latent bug, no runtime effect: `xen.lowlevel.xs` returns `bytes` (live: `b'0000:00:05.0'`, `live/` probe in SUMMARY), so `app.domains[b'name']` raises KeyError and the function always returns `{}` (live: `attached_devices: {}` while e2e-u18-pv had 2 NICs). Its only caller is `PCIDevice.frontend_domain`, which nothing on main reads (`git grep` in SUMMARY). Dead code; mention to maintainers only if they touch it. |
| 150-205 | `PCIDevice.__init__` | `port_id` is a dom0 PCI path or SBDF from the Admin API; `regex` `[0-9a-f]{2}` groups; `DeviceNotFound` when the path does not resolve. Clean. |
| 207-356 | `vendor`/`product`/`interfaces`/`description`/`device_id`/`_load_desc` | libvirt node-device XML (dom0); `device_id` restricted to `[A-Za-z0-9-_.]` (line 300). Clean. |
| 371-392 | `on_device_list_pci` | dom0 only (`vm.qid != 0`), unsupported and vanished devices skipped. Clean. |
| 400-443 | `on_device_list_attached` | Built from the qube's live libvirt XML (written by qubesd). Clean. |
| 445-485 | `on_device_pre_attached_pci` | Refuses dom0 and PVH. `except subprocess.CalledProcessError` can never fire (libvirt raises `libvirtError`), and `vm.log.exception(msg, e)` passes an argument without a `%s` (logging prints "--- Logging error ---"). Cosmetic; libvirt errors still reach the caller. Manual PCI attach is refused on main anyway (`SUPPORTED_ASSIGNMENT_MODES = {REQUIRED}`). |
| 487-538 | `on_device_pre_detached_pci` | **Findings U18-01, U18-02, U18-03, U18-07** (see SUMMARY). |
| 497-513 | regex `^(\d+.\d+)\s+{sbdf}$` vs hex vslots | Not a live bug: the `Vdev` column is libxl's `vdevfn`, which Qubes never sets, so it is always `00.0` for PV qubes (live: `07-isolation-and-pv-setup.txt`) and the list is empty for HVM qubes. The fix removes the `xl pci-list` parsing altogether. |
| 540-549 | `on_domain_pre_start` | main refuses `UnknownDevice` (48cc783a); 4.3.53 lacks that check, fixed on release4.3 (e54b1cd2). Clean on current branches. |
| 551-578 | `bind_pci_to_pciback` | `VIR_ERR_INTERNAL_ERROR` treated as already detached; other errors raised. Clean. |
| 586-594 | `_cache_get` lru_cache | Known limitation marked `FIXME: needs to be smarter when pci-hotplug arrives`: a PCI path resolved once stays cached until qubesd restarts. Only matters with dom0 PCI hotplug; not claimed. |

## qubes/devices.py (main)

- `attach()` 188-248: refuses classes without MANUAL mode (PCI on main), halted qubes, unknown and ambiguous devices, double attach. Clean.
- `assign()` 261-296: adds to `_set` before `device-pre-assign`; a rejected assignment stays in memory. Already a tracker finding (S5B-CA-02 part 3, `patches/verified/saturation/s5-admin-salt-ansible-aem/qubes-core-admin-s5b-main.patch`), not repeated here.
- `update_assignment()`, `unassign()`, `detach()` 308-407: `detach()` only fires `device-pre-detach` for a device in libvirt's live XML and refuses required assignments on a running qube; so pci.py's "already detached" branch is reached only when libvirt and xen-pciback disagree, which is every HVM qube. `unassign()` works (live: `03-unassign-check.txt`).
- `AssignedCollection` 459+: keyed by (backend, port_id, device_id). Clean.

## qubes/device_protocol.py (main)

- `DeviceSerializer.unpack_properties` 80-144 / `pack_property` 147-163: values are always quoted with `'` escaped as `\'`, keys cannot contain `'` or spaces, so `='` only appears at real key boundaries and `rpartition("' ")` always finds the true end of a value. A backend-supplied name or description cannot inject `backend_domain`/`port_id`/`devclass`. `parse_basic_device_properties` 166-217 checks those three against the expected port. Clean.
- `VirtualDevice._parse` / qarg encoding 540-658: `check_device_id_for_qarg` rejects identities that do not round-trip. Clean.

## qubes/ext/block.py (main), untrusted QubesDB input from backend qubes

- Device names from `/qubes-block-devices/` pass `name_re` `\A[a-z0-9-]{1,12}\Z` (line 422) before use.
- `mode` limited to `r`/`w` (143), `size` to at most 20 digits (164), `desc` mapped to `[A-Za-z0-9()+,-.:=_/ ]` (111-113), `parent` mapped to `DEVICE_ID_SAFE_CHARS` (222-225). None of these allow `'`, so serialization quoting holds.
- `pre_attachment_internal` 514-588: options limited to `frontend-dev` (xvd*/sd*), `read-only` (parsed as bool), `devtype` (disk/cdrom); a read-only device cannot be attached writable (549-552); double attach refused (569-574).
- A backend can publish many entries and slow qubesd; DoS only, not security under the Qubes threat model.

## qubes/ext/core_features.py (main)

No device, PCI, block or USB code (`git grep -i 'device\|pci\|block\|usb'` returns nothing). Not applicable.

## qubes-core-agent-linux `qubes.DetachPciDevice` (main 573c5c05)

```
#!/bin/sh
read -r dev
BDF=0000:$dev
echo "$BDF" > "/sys/bus/pci/devices/$BDF/driver/unbind"
```
Input comes from dom0 (trusted). No security issue. Fails when no driver is bound: finding U18-06 (finding-02).

## Xen libxl (4.19.6 + Qubes patches, upstream staging)

- `libxl_pci.c` 1552: `if (!libxl_get_stubdom_id(CTX, domid)) rc = libxl__device_pci_add_xenstore(...)`; upstream since 83aa53f11094 (Xen 4.13). Root cause of the empty `xl pci-list` (finding U18-04).
- `do_pci_remove()` 2004-2020: `libxl_device_pci_list(ctx, domid)` on the HVM domid returns NULL, `rc = ERROR_FAIL`, no QMP `device_del` is sent (live `-vvv` trace `02-libxl-pci-detach-vvv.txt`).
- Isolation holds while the device is stuck: libvirt refuses a second qube (`PCI device 0000:00:06.0 is in use by driver xenlight, domain e2e-u18-pv`, `07-isolation-and-pv-setup.txt`), and libxl's assignable list excludes devices present in any backend, including the stubdomain's.

## Lab artifact (not a Qubes bug)

The re-appearing sys-net assignments after unassign + restart (`00-prep.txt`, `04-unassign-restart-sys-net.txt`) come from the lab image's openQA test stub `/usr/local/lib/python3.13/site-packages/qubesteststub` (not owned by any RPM, installed 2026-12-03): its `domain-pre-start` handler re-assigns every network-class device to sys-net and switches qubes with PCI devices to HVM. It was disabled (entry point removed) for the PV runs and restored afterwards.
