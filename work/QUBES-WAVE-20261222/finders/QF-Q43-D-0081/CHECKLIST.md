# Bug-Class Sweep Checklist — Chunk Q43-D-0081

- **Chunk:** `Q43-D-0081` (`r43`, class `R43D`)
- **Scope:** `qubes-core-admin/qubes/vm/qubesvm.py:1-333` (module-top constants/imports `1-68` and all 14 functions `69-333`)

## a. C memory & integer safety
- **Checked:**
  - Chunk is pure Python (no C memory buffers, format strings, UAF, or uninitialized struct padding).
  - Integer conversions, bounds, and arithmetic in `MEM_OVERHEAD_BASE` / `MEM_OVERHEAD_PER_VCPU` (`qubesvm.py:63-64`), `_setter_positive_int` (`qubesvm.py:101-109`), `_setter_non_negative_int` (`qubesvm.py:112-120`), and `_default_maxmem` (`qubesvm.py:277-294`).
  - Downstream consumers of `memory`, `maxmem`, `stubdom_mem`, `vcpus`, `qrexec_timeout`, and `shutdown_timeout` in `qubesvm.py:1696-1698,2089-2117,2191,2843`, `templates/libvirt/xen.xml:10-20,216-218`, `qubes/qmemman/client.py:38-39`, `qubes/tools/qmemmand.py:193-243`, and `qubes-core-qrexec/daemon/qrexec-daemon.c:302-307`.
- **Findings:** Clean. `property.sanitize` (`qubes/__init__.py:428-435`) converts strict ASCII integers and maps `ValueError` (including Python's `int_max_str_digits`) to `QubesValueError`. `_setter_positive_int` enforces `> 0` and `_setter_non_negative_int` enforces `>= 0`. `_default_maxmem` uses arbitrary-precision Python ints and caps the computed default at `int(self.app.host.memory_total / 1024 / 2)`. Oversized integers fail closed in `qmemmand` (which reads at most 1024 bytes, returns `FAIL`, and releases `GLOBAL_LOCK` in `finally`), `OverflowError` on `vcpus * MEM_OVERHEAD_PER_VCPU` affects only starting that target VM, and `qrexec-daemon` falls back to `MAX_STARTUP_TIME_DEFAULT` if `atoi` <= 0.

## b. Shared memory & double-fetch
- **Checked:**
  - Module-top regex `_vm_uuid_re` (`qubesvm.py:66`, used at `qubesvm.py:1004` on XenStore stubdom UUID).
  - PCI assignment checks in `_setter_virt_mode` (`qubesvm.py:178`), `_default_virt_mode` (`qubesvm.py:253`), and `_default_kernelopts` (`qubesvm.py:315`).
  - `os.path.exists(path)` followed by `open(path)` in `_default_kernelopts` (`qubesvm.py:327-328`).
  - Feature lookups in `_default_bootmode` (`qubesvm.py:228-248`) and `_default_maxmem` (`qubesvm.py:283`).
- **Findings:** Clean. No shared memory rings, guest-writable XenStore/QubesDB double-fetch TOCTOU, or unprivileged filesystem races exist in lines `1-333`. `default-kernelopts-{pci,nopci}.txt` files live in dom0 root-owned `/var/lib/qubes/vm-kernels/<kernel>/`. PCI device attachment also re-checks `vm.virt_mode == "pvh"` in `qubes/ext/pci.py:447`.

## c. Path, filename & filesystem safety
- **Checked:**
  - `_setter_kernel` (`qubesvm.py:69-81`) together with `QubesVM.on_property_pre_set_kernel` (`qubesvm.py:1276-1279`) and `qubes.app.validate_kernel` (`qubes/app.py:711-736`).
  - `_setter_default_user` (`qubesvm.py:123-135`) and `on_property_pre_set_default_user` (`qubesvm.py:1257-1274`) for `.` / `..` / path uses across `r43`.
  - `_default_kernelopts` (`qubesvm.py:309-329`) path joins (`kernels_dir`, `default-kernelopts-pci.txt`, `default-kernelopts-nopci.txt`).
- **Findings:** Clean for security. `_setter_kernel` forbids `'/'` and `validate_kernel` checks existence of `/var/lib/qubes/vm-kernels/<kernel>/vmlinuz` before `_property_init` commits the property, blocking `..`/`.`/nonexistent paths. `default_user` is never used in dom0 filesystem paths.
- **Non-security functional note:** In `_default_kernelopts` (`qubesvm.py:312-314`), when `"kernel" not in self.volumes`, `os.path.join(qubes.config.system_path["qubes_kernels_base_dir"], self.kernel)` omits `qubes.config.qubes_base_dir` (since `qubes_kernels_base_dir` is `"vm-kernels"` relative to `/var/lib/qubes` per `qubes/config.py:61`). That fallback simply misses the file and returns `qubes.config.defaults["kernelopts"]`; untrusted guests cannot place files in `/vm-kernels`.

## d. Protocol framing & escaping
- **Checked:**
  - `_setter_kernelopts` (`qubesvm.py:84-98`) interaction with `property.sanitize` (`qubes/__init__.py:409-443`), `PropertyHolder.xml_properties` (`qubes/__init__.py:759-790`), `Qubes.save` (`qubes/app.py:1198-1225`), and `templates/libvirt/xen.xml:63-73` (Jinja2 `autoescape=True` at `qubes/app.py:1036`).
  - `_setter_denied_list` (`qubesvm.py:138-165`) canonicalization and regex `^([bump\*][0123456789abcdef\*]{6})*$` (`qubesvm.py:155-156`).
  - `_setter_kbd_layout` (`qubesvm.py:188-219`) `isascii()`, `+` split, and anchored regexes `\A[a-zA-Z0-9-_]*\Z` and `\A[a-zA-Z0-9-_:,]*\Z` (`qubesvm.py:203-218`), verified in Python that `-` after `0-9` is a literal hyphen rather than a range and `\Z` rejects trailing `\n`.
  - `_vm_uuid_re` (`qubesvm.py:66`), verified anchored `8-4-4-4-12` hex UUID bytes regex.
- **Findings:** **LEAD `Q43-D-0081-01`** in `_setter_kernelopts` (`qubesvm.py:84-98`). Because `property.sanitize` (`qubes/__init__.py:438`) permits all of `string.printable` (which includes `\x0b` vertical tab and `\x0c` form feed) and `_setter_kernelopts` validates only `len(value) <= 512`, XML 1.0 illegal control characters `\x0b` and `\x0c` are committed into live `qubesd` memory before `self.app.save()` fails in `lxml.etree` with `ValueError`, breaking all subsequent `qubes.xml` saves system-wide. Jinja2 `autoescape=True` prevents libvirt XML tag injection for `<`/`>`/`&`/`"`/`'`. All other setters in this chunk strictly reject `\x0b`/`\x0c`.

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `_setter_default_user` (`qubesvm.py:123-135`) and `on_property_pre_set_default_user` (`qubesvm.py:1257-1274`) feeding `start_qrexec_daemon` (`qubesvm.py:2172-2179`) and `run_service` (`qubesvm.py:1902-1910`).
  - `_setter_kbd_layout` (`qubesvm.py:188-219`) feeding `qubes/ext/gui.py:167,218,226`.
  - `_setter_kernelopts` (`qubesvm.py:84-98`) and `_default_kernelopts` (`qubesvm.py:297-333`) feeding `<cmdline>` in `xen.xml:65-72`.
  - No `subprocess`, `os.system`, `eval`, or `exec` calls exist in lines `1-333`.
- **Findings:** Clean. At runtime `on_property_pre_set_default_user` rejects empty strings, leading `-`, and any character outside `[A-Za-z0-9_.-]`; additionally `start_qrexec_daemon` passes `default_user` after `--` to `create_subprocess_exec` (no shell). `keyboard_layout` is never passed to any dom0 shell command and is restricted to ASCII `[A-Za-z]` + `[A-Za-z0-9_-]` + `[A-Za-z0-9_-:,]`.

## f. Policy, authorization & state machine
- **Checked:**
  - Default qrexec policies allowing `admin.vm.property.Set`: `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:17` (`@tag:backup-restore-mgmt -> @tag:backup-restore-in-progress`, `target=dom0`) and delegated `admin-local-rwx`.
  - `_setter_virt_mode` (`qubesvm.py:168-185`) and `_default_virt_mode` (`qubesvm.py:252-258`) for PVH+PCI consistency (`qubes/ext/pci.py:447`).
  - `_setter_denied_list` (`qubesvm.py:138-165`) interaction with `qubes/ext/admin.py:209-232`, `qubes/device_protocol.py:748-935`, and `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:244-261`.
  - `_default_bootmode` (`qubesvm.py:222-249`) interaction with `qubes.FeaturesRequest` (`qubes/api/misc.py:35-69`, `qubes/ext/core_features.py:35,108-206`).
  - `_default_with_template` / `_default_with_template._func` (`qubesvm.py:261-274`) and `_default_maxmem` (`qubesvm.py:277-294`) template inheritance and `r43` vs `r44` deferred-template differences (`active_template` does not exist in `r43`).
- **Findings:**
  - `85-admin-backup-restore.policy:17` provides a default-policy cross-boundary reachability path from an untrusted paranoid-restore disposable (`@tag:backup-restore-mgmt`) into `_setter_kernelopts` (`LEAD Q43-D-0081-01`).
  - `_setter_denied_list` itself strictly canonicalizes and validates the denied list; the unrelated case/length discrepancy in `DeviceInterface.__init__`/`core3ext.py` is outside this chunk (and a malicious USBVM backend already controls its reported interface codes, previously closed as non-boundary in tracker `U2-01`).
  - `_default_bootmode` only activates modes with an existing `boot-mode.kernelopts.<mode>` feature, and `core_features.py:35` blocks AppVMs/DispVMs from advertising `boot-mode.*` features via `qubes.FeaturesRequest`.

## g. Network & firewall
- **Checked:** All 333 lines of `qubes-core-admin/qubes/vm/qubesvm.py:1-333`.
- **Findings:** Clean (N/A — no network interfaces, routing, DNS, conntrack, or firewall rules appear in this chunk).

## h. Error paths & resource exhaustion
- **Checked:**
  - Partial state mutation on exception in `qubes/api/admin.py:318-319` (`setattr` -> `_setter_kernelopts` -> `app.save()`).
  - Unbounded payload length in `_setter_denied_list` (`qubesvm.py:138-165`), `_setter_kbd_layout` (`qubesvm.py:188-219`), `_setter_default_user` (`qubesvm.py:123-135`), `_setter_positive_int` (`qubesvm.py:101-109`), and `_setter_non_negative_int` (`qubesvm.py:112-120`), bounded upstream by `QubesDaemonProtocol.buffer_size = 65536` (`qubes/api/__init__.py:267`).
  - Regex backtracking in `_setter_denied_list` (`qubesvm.py:155`), `_setter_kbd_layout` (`qubesvm.py:203-204`), and `_vm_uuid_re` (`qubesvm.py:66`).
  - Template chain loop termination in `_default_bootmode` (`qubesvm.py:238-248`).
- **Findings:**
  - **LEAD `Q43-D-0081-01`** in `_setter_kernelopts` (`qubesvm.py:84-98`): `setattr` commits `\x0b`/`\x0c` in memory before `self.app.save()` fails with `lxml.etree` `ValueError` and is not rolled back, causing persistent system-wide `qubes.xml` save failure across all qubes in dom0 `qubesd`.
  - All regexes are linear-time with no catastrophic backtracking.
  - `_setter_kbd_layout` lacks an explicit length bound against `QDB_MAX_DATA` (3072 bytes), so a 4 KB layout set on a stopped restored VM only fails starting that VM itself (not cross-qube DoS).
  - `_default_bootmode` template traversal is bounded and acyclic.

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubesvm`, `kernelopts`, `string.printable`, `\x0b`/`\x0c`, `devices_denied`, `keyboard_layout`, `default_user`, `virt_mode`, `bootmode`, `backup-restore-mgmt`, and `QSB-066`.
- **Findings:**
  - **QSB-066** (XML injection in libvirt domain XML): mitigated by `autoescape=True` in `qubes/app.py:1036`, still intact in `r43`.
  - **`LEAD Q43-D-0081-01` (`_setter_kernelopts` `\x0b`/`\x0c` save poisoning):** Known duplicate of previously recorded tracker finding `M3` / `D5.2` (`ref/tracker/audit/phase1/core-admin.md:35-46`, `ADV:11-LOW-dom0-qubesd-startup-and-save-failures` in `history.tsv:153` and `ref/tracker/advisories/02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md`), which was marked "not sent" (`ref/tracker/docs/not-sent-accounting-2026-12-12.md:83`) and remains unfixed in both `r43` and `r44`. Notably, default policy `85-admin-backup-restore.policy:17` makes it reachable from an untrusted paranoid-mode backup restore disposable (`@tag:backup-restore-mgmt`), not only from dom0/explicit Admin API holders.
  - **`devices_denied`:** Related prior items `QubesOS/qubes-issues#11323` (closed `not planned`) and tracker `U2-01` (`ref/tracker/docs/uncovered-territories-coverage-2026-12-12.md:127`) confirmed not a security boundary; `_setter_denied_list` itself is clean.
