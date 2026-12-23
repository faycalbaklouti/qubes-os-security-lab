# Bug-Class Sweep Checklist: Q44-G-0134

Chunk: `Q44-G-0134` | Tree: `r44` | File: `qubes-core-admin/qubes/vm/qubesvm.py:1-402` (18 functions/blocks)

## a. C memory & integer safety
- Scope: Pure Python 3 module (`qubesvm.py:1-402`); no C memory buffers, manual pointer arithmetic, or `ctypes` calls.
- Integer handling checked in `setter_allowed_reboots` (`qubesvm.py:101-107`), `_setter_positive_int` (`qubesvm.py:110-118`), `_setter_non_negative_int` (`qubesvm.py:121-129`), and `_default_maxmem` (`qubesvm.py:291-308`):
  - `property.sanitize` (`qubes/__init__.py:400`) converts ASCII integer payloads via `int()`, which Python 3.11+ caps at 4,300 digits (`ValueError` -> `QubesValueError`).
  - Lower bounds are checked (`>= -1`, `> 0`, `>= 0`). No upper bound is enforced in `_setter_positive_int` or `_setter_non_negative_int`, so an untrusted paranoid backup-restore dispvm (`@tag:backup-restore-mgmt`) can set oversized values (e.g., `vcpus = 10**400` causing `OverflowError` at `qubesvm.py:2526` against float `MEM_OVERHEAD_PER_VCPU`, or large `memory`/`maxmem`/`stubdom_mem`/`qrexec_timeout`), but failures are confined to the restored qube's own startup/timeout and do not crash `qubesd` or `qmemman` for other qubes.
  - `_default_maxmem` (`qubesvm.py:304-306`) clamps `default_maxmem` to `int(self.app.host.memory_total / 1024 / 2)`, preventing over-allocation even if `self.memory` is large.
- Result: No cross-boundary security defects found.

## b. Shared memory & double-fetch
- Scope: No vchan ring buffers, Xen grant tables, X11 SHM, or direct XenStore/QubesDB reads inside lines `1-402`.
- Checked indirect QubesDB interaction via `_setter_denied_list` (`qubesvm.py:147-174`) and `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:245-262`: `USBDevice._load_interfaces_from_qubesdb` reads untrusted QubesDB `/qubes-usb-devices/<port>/interfaces` lazily and caches it in `self._interfaces`; validation gaps in that flow are captured in `LEAD Q44-G-0134-01`.
- Result: No double-fetch/shared-memory TOCTOU defects inside `qubesvm.py:1-402`.

## c. Path, filename & filesystem safety
- Checked `_setter_kernel` (`qubesvm.py:69-81`) and `_default_kernelopts` (`qubesvm.py:311-347`):
  - `_setter_kernel` rejects `'/'` (`qubesvm.py:76`) but does not itself reject `'.'`, `'..'`, or control characters.
  - At runtime (`events_enabled=True`, including `admin.vm.property.Set` from paranoid backup restore), `on_property_pre_set_kernel` (`qubesvm.py:1400-1403`) calls `qubes.app.validate_kernel` (`qubes/app.py:988-1013`), which requires both `/var/lib/qubes/vm-kernels/<kernel>` and `/var/lib/qubes/vm-kernels/<kernel>/vmlinuz` to exist before setting the property. Under Qubes OS defaults `/var/lib/qubes/vmlinuz` does not exist, so `'..'`, `'.'`, and control-char values are rejected before storage.
  - In `_default_kernelopts` (`qubesvm.py:324-326`), the fallback when `'kernel'` is not in `self.volumes` uses `os.path.join(qubes.config.system_path["qubes_kernels_base_dir"], self.kernel)` without `qubes.config.qubes_base_dir` (relative `"vm-kernels/<kernel>"`). This is a minor functional inconsistency (not exploitable; `qubesd` runs from `/` and falls back to built-in `qubes.config.defaults["kernelopts*"]`).
  - `_default_kernelopts` only reads dom0-owned `default-kernelopts-pci.txt` or `default-kernelopts-nopci.txt` inside `kernels_dir` (`qubesvm.py:330,338-341`).
- Result: No exploitable path traversal found; rejecting `.`/`..` inside `_setter_kernel` itself would be defense-in-depth for non-event loads.

## d. Protocol framing & escaping
- Checked XML serialization (`qubes/__init__.py:730-760`, `qubes/app.py:1508-1540`) and libvirt XML rendering (`qubes/app.py:1386-1394`, `templates/libvirt/xen.xml:63-73`):
  - Libvirt Jinja2 `Environment` sets `autoescape=True` (`qubes/app.py:1394`), preventing QSB-066-style XML injection through `kernelopts`, `bootmode_kernelopts`, or `kernel`.
  - **LEAD (`Q44-G-0134-02`)** in `_setter_kernelopts` (`qubesvm.py:84-98`): `property.sanitize` (`qubes/__init__.py:409`) permits all of `string.printable`, which includes XML-1.0-illegal vertical tab (`\x0b`) and form feed (`\x0c`). `_setter_kernelopts` checks only `len(value) <= 512` (`qubesvm.py:94`), and `kernelopts` has no `property-pre-set:kernelopts` handler. An untrusted paranoid backup-restore dispvm (`@tag:backup-restore-mgmt`, granted `admin.vm.property.Set` on `@tag:backup-restore-in-progress` by `qubes-rpc-policy/85-admin-backup-restore.policy:17`) can store `\x0b` or `\x0c` in `dest.kernelopts` inside `qubesd` memory, causing `self.app.save()` (`qubes/api/admin.py:380` -> `qubes/__init__.py:758`) to raise `ValueError` in `lxml.etree` and breaking every subsequent `qubesd` save until restart or property reset.
- Checked `_setter_kbd_layout` (`qubesvm.py:197-228`):
  - Verified Python regex behavior of `re_variant = r"\A[a-zA-Z0-9-_]*\Z"` (matches only `-0-9A-Za-z_`) and `re_options = r"\A[a-zA-Z0-9-_:,]*\Z"` (matches only `,-0-9:A-Za-z_`). Control chars, whitespace, and XML/shell metachars are excluded.
  - Note (non-security hardening): `_setter_kbd_layout` imposes no maximum length; a value >3,071 bytes set during paranoid backup restore causes `vm.untrusted_qdb.write("/keyboard-layout", ...)` (`qubes/ext/gui.py:195`) to fail only that restored qube's startup.
- Checked `_setter_denied_list` (`qubesvm.py:147-174`):
  - `DeviceInterface.from_str_bulk` enforces `len(value) % 7 == 0` (`qubes/device_protocol.py:813`), and `re.fullmatch(r"^([bump\*][0123456789abcdef\*]{6})*$", value)` prevents trailing newline smuggling because `7k + 1` is not divisible by 7. However, the lowercase-only and `[bump\*]` restrictions create a cross-component policy bypass with `DeviceInterface` and `qubes-app-linux-usb-proxy` (**LEAD `Q44-G-0134-01`**).
- Checked `_vm_uuid_re` (`qubesvm.py:66`):
  - `rb"\A/vm/[0-9a-f]{8}(?:-[0-9a-f]{4}){4}[0-9a-f]{8}\Z"` matches standard lowercase UUIDs `8-4-4-4-12` (4th `-4` concatenated with `8`) anchored with `\A`/`\Z`; used at `qubesvm.py:1123` to validate XenStore stubdom UUID path. Clean.

## e. Command & option injection (Shell/C/Python)
- Checked `_setter_default_user` (`qubesvm.py:132-144`):
  - Allows `ascii_letters + digits + "_-+,."` (including empty string and leading `-` for legacy XML load compatibility), while runtime `on_property_pre_set_default_user` (`qubesvm.py:1381-1399`) rejects empty strings, leading `-`, `+`, and `,`.
  - `start_qrexec_daemon` (`qubesvm.py:2607`) passes `"--"` before positional args.
- Checked `_default_bootmode` (`qubesvm.py:231-258`) -> `get_default_user` (`qubesvm.py:2824-2837`) -> `run_service` (`qubesvm.py:2317-2325`) / `run` (`qubesvm.py:2367-2373`):
  - Any VM can advertise `boot-mode.default-user.<mode>` starting with `-` via `qubes.FeaturesRequest` (`qubes/ext/core_features.py:156-186`), which `_default_bootmode` activates and `run_service`/`run` pass to `qrexec-client` without `"--"`.
  - Verified `qubes-core-qrexec/daemon/qrexec-client.c:188-260`: because `"{}:QUBESRPC {} {}".format(user, service, source)` is a single argv element, any option taking an argument (`-l`, `-d`, `-c`, `-p`, `-w`) consumes the whole token leaving `optind >= argc` -> `usage(argv[0], 1)`, and any flag without an argument hits `:` in the same token -> `default: usage(argv[0], 0)`. Nothing executes locally in dom0, and a compromised VM already controls exit status of services running inside itself. Matches prior tracker note `entry-points-2026-12-17` (N1, non-security).
- Checked `_setter_kbd_layout` (`qubesvm.py:197-228`):
  - Leading `-` is permitted in variant/options, but `keyboard_layout` is never passed to dom0 `setxkbmap` (`qubes-gui-daemon/gui-daemon/xside.c:5400` runs `setxkbmap -print` with no layout args); dom0 only writes it into the VM's own `/keyboard-layout` QubesDB key (`qubes/ext/gui.py:150,157,195`).
- Result: No command or option injection crossing a trust boundary in this chunk.

## f. Policy, authorization & state machine
- Checked **LEAD (`Q44-G-0134-01`)** in `_setter_denied_list` (`qubesvm.py:147-174`):
  - `QubesVM.devices_denied` (`qubesvm.py:1058-1064`) and `AdminVM.devices_denied` (`qubes/vm/adminvm.py:111-117`) rely on `_setter_denied_list`, which restricts patterns to `^([bump\*][0123456789abcdef\*]{6})*$` (rejecting `?` and uppercase `A-F`).
  - Enforcement in `AdminExtension.on_device_attach` (`qubes/ext/admin.py:242-265`) calls `DeviceInterface.matches` (`qubes/device_protocol.py:918-938`), which performs case-sensitive, equal-length character comparison.
  - Because `DeviceInterface.__init__` (`qubes/device_protocol.py:748-786`) accepts uppercase hex (`string.hexdigits`) and `len > 6` (warning to stderr only), and `USBDevice._load_interfaces_from_qubesdb` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:245-262`) emits `DeviceInterface.unknown()` (`?******`) on empty `/interfaces`, `[]` on `b":"`, uppercase `u0E0100` on `b":0E0100:"`, and 8-char `u0301010` on `b":0301010:"`, a compromised `sys-usb` (or 0-interface USB device for `?******`) bypasses `devices_denied` policies including `u0e****`/`u0b****`/`ue0****`/`uff****`, `u******`, and even `*******`.
- Checked `_setter_virt_mode` (`qubesvm.py:177-194`) and `_default_virt_mode` (`qubesvm.py:261-268`):
  - Allow-lists `hvm`/`pv`/`pvh`, blocks `pvh` with PCI devices (symmetric with `qubes/ext/pci.py:457`), defaults PCI-assigned VMs to `hvm`.
- Checked `default_with_template` (`qubesvm.py:271-288`), `get_active_template` (`qubesvm.py:401-402`), and `_default_bootmode` (`qubesvm.py:231-258`):
  - `active_template` is in `PROHIBITED_PROPERTIES` (`qubes/ext/admin.py:39`) and defaults to `self.template` with `allow_none=False` (`appvm.py:124-130`, `dispvm.py:280-286`), so `get_active_template` cannot be shadowed by `None` or tampered with by guests (verified across all callers including `qubes.NotifyUpdates` in `qubes/api/misc.py:150-157`).
  - Minor non-security note: `_default_bootmode` (`qubesvm.py:247-256`) walks `subject.template` rather than `get_active_template(subject)`, while calling `check_with_template` which uses `active_template` (`qubes/features.py:197`).
- Checked `setter_allowed_reboots` (`qubesvm.py:101-107`):
  - `allowed_reboots_counter` is protected in `PROHIBITED_PROPERTIES` (`qubes/ext/admin.py:38`); `DispVM` wrapper (`qubes/vm/dispvm.py:66-75`) forbids non-zero `allowed_reboots` when `auto_cleanup=True`.

## g. Network & firewall
- Scope: No firewall rule generation, `nft`/`iptables` rules, `vif+` interface checks, routing, or DNS configuration inside `qubesvm.py:1-402`.
- Result: Not applicable to this chunk (clean).

## h. Error paths & resource exhaustion
- Checked `_setter_kernelopts` (`qubesvm.py:84-98`) -> `QubesAdminAPI._property_set` (`qubes/api/admin.py:370-380`):
  - When `setattr(dest, self.arg, newvalue)` succeeds with `\x0b`/`\x0c` and `self.app.save()` subsequently throws `ValueError` in `lxml.etree`, there is no rollback of the mutated in-memory attribute, causing persistent failure of all future `app.save()` calls in `qubesd` (`LEAD Q44-G-0134-02`).
- Checked `_get_libvirt_event_dict` (`qubesvm.py:371-398`):
  - Runs once at class import time (`qubesvm.py:808`), no dynamic allocations driven by guests or leaked resources.
- Checked `_default_bootmode` (`qubesvm.py:247-257`):
  - Template chain walk is bounded (at most `DispVM -> AppVM -> TemplateVM`, 2 hops; `TemplateVM` has no `template` attribute).
- Checked `_setter_denied_list` (`qubesvm.py:147-174`):
  - Deduplicates via `set(DeviceInterface.from_str_bulk(value))`; `admin.vm.property.Set` payload size is bounded by `qubes.api` request size limits (`MAX_PAYLOAD` / qrexec), and only dom0/admin/paranoid-restore can set it.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-066` (XML injection through libvirt domain configuration): verified `qubes/app.py:1394` keeps `autoescape=True` on Jinja2 `Environment`; no regression in `kernelopts` or `bootmode_kernelopts`.
  - `ADV:11-LOW-dom0-qubesd-startup-and-save-failures`: previously documented `\x0b`/`\x0c` breaking `app.save()` via `property.sanitize` (`qubes/__init__.py:409`), but categorized it as requiring dom0/admin input and did not submit an upstream PR. `LEAD Q44-G-0134-02` notes that `r44` and `r43` remain unpatched and that `@tag:backup-restore-mgmt` (paranoid backup restore) is an untrusted caller reaching `_setter_kernelopts` under `85-admin-backup-restore.policy`.
  - `QubesOS/qubes-issues#11323`: previously reported `devices_denied` bypass via `mode='auto-attach'` (not via `interfaces` encoding/case/length/`?******` mismatch).
  - `QubesOS/qubes-issues#11339` / `QubesOS/qubes-app-linux-usb-proxy#66`: previously reported malformed USB `interfaces` causing `ProtocolError` DoS in `qvm-usb list`/`qvm-start`, and proposed turning malformed/uppercase/wrong-length values into `DeviceInterface.unknown()` (`?******`). Crucially, PR #66 did NOT evaluate or fix the `devices_denied` bypass (`LEAD Q44-G-0134-01`), and turning malformed values into `?******` still bypasses `devices_denied = u******` because `_setter_denied_list` rejects `?` and `DeviceInterface.matches` compares `'u' != '?'`.
  - `entry-points-2026-12-17` (N1): previously noted `boot-mode.default-user.*` bypassing `_setter_default_user` and missing `--` in `qrexec-client`; re-verified clean of dom0 code execution.
  - `QubesOS/qubes-core-admin#810` / `810-reboot-followup`: reboot feature (`setter_allowed_reboots`) functional bugs were in stop handler/qmemman outside lines 1-402.
