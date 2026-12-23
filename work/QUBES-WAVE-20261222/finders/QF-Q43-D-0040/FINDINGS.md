# Security Audit Findings: Chunk Q43-D-0040

## LEAD Q43-D-0040-01 | qubes-core-admin/qubes/app.py:1836 | default_kernel lacks path-separator check before validate_kernel os.path.join/exists

### Trust boundary and call chain
- **Trust boundary:** `delegated AdminVM / GuiVM (non-dom0 qube permitted admin.property.Set +default_kernel) -> dom0 (qubesd)`
- **Call chain:**
  1. `qubes-core-admin/qubes/api/__init__.py:340-347` (`QubesDaemonProtocol.respond`) dispatches an Admin API request with `untrusted_payload`.
  2. `qubes-core-admin/qubes/api/admin.py:303-320` (`QubesAdminAPI.property_set` -> `_property_set`) handles `admin.property.Set` with `arg == "default_kernel"` on `dest == dom0`, sanitizes `untrusted_payload` via `qubes.property.sanitize` (`qubes-core-admin/qubes/__init__.py:409-443`, which permits all `string.printable` ASCII characters including `'/'` and `'.'`), and calls `setattr(self.app, "default_kernel", newvalue)`.
  3. `qubes-core-admin/qubes/app.py:884-888` (`Qubes.default_kernel`) defines the property with **no `setter`** (in contrast to `QubesVM.kernel` at `qubes-core-admin/qubes/vm/qubesvm.py:828-837`, which sets `setter=_setter_kernel` to reject `'/'`).
  4. `qubes-core-admin/qubes/__init__.py:280-294` fires `property-pre-set:default_kernel`.
  5. `qubes-core-admin/qubes/app.py:1836-1842` (`Qubes.on_property_pre_set_default_kernel`) calls `validate_kernel(self, "default_kernel", newvalue)`.
  6. `qubes-core-admin/qubes/app.py:711-735` (`validate_kernel`) joins `kernel` directly into `os.path.join(...)`, runs `os.path.exists(dirname)` and `os.path.exists(os.path.join(dirname, "vmlinuz"))`, and raises distinct `QubesPropertyValueError` messages serialized back to the caller by `qubes-core-admin/qubes/api/__init__.py:376-397`.
  7. If accepted, `qubes-core-admin/qubes/storage/__init__.py:680-694` (`Storage.kernels_dir`), `qubes-core-admin/qubes/storage/kernels.py:55-80` (`LinuxModules.kernels_dir`), `qubes-core-admin/qubes/vm/qubesvm.py:297-333` (`_default_kernelopts`), and `qubes-core-admin/qubes/vm/qubesvm.py:2014-2041` (`kernel_path`, `initramfs_path`) resolve kernel binaries, initramfs, modules image, and `default-kernelopts-*.txt` from the traversed path for all qubes inheriting `default_kernel`.

### Attacker-controlled input, vulnerable code, and defect
The caller controls `untrusted_payload` (any printable ASCII string, including absolute paths such as `/etc/shadow` or relative traversals such as `../../../...`).

Vulnerable code in chunk (`qubes-core-admin/qubes/app.py:1836-1842`):
```python
    @qubes.events.handler("property-pre-set:default_kernel")
    # pylint: disable-next=invalid-name
    def on_property_pre_set_default_kernel(
        self, event, name, newvalue, oldvalue=None
    ):
        # pylint: disable=unused-argument
        validate_kernel(self, "default_kernel", newvalue)
```

Supporting property definition (`qubes-core-admin/qubes/app.py:884-888`) and helper (`qubes-core-admin/qubes/app.py:711-735`):
```python
    default_kernel = qubes.property(
        "default_kernel",
        load_stage=3,
        doc="Which kernel to use when not overriden in VM",
    )
```
```python
def validate_kernel(obj, property_name: str, kernel: str) -> None:
    """Helper function to validate existence of specific kernel"""
    if not kernel:
        return
    dirname = os.path.join(
        qubes.config.qubes_base_dir,
        qubes.config.system_path["qubes_kernels_base_dir"],
        kernel,
    )
    if not os.path.exists(dirname):
        raise qubes.exc.QubesPropertyValueError(
            obj,
            obj.property_get_def(property_name),
            kernel,
            "Kernel {!r} not installed".format(kernel),
        )
    for filename in ("vmlinuz",):
        if not os.path.exists(os.path.join(dirname, filename)):
            raise qubes.exc.QubesPropertyValueError(
                obj,
                obj.property_get_def(property_name),
                kernel,
                "Kernel {!r} not properly installed: "
                "missing {!r} file".format(kernel, filename),
            )
```

Because `os.path.join("/var/lib/qubes", "vm-kernels", "/arbitrary/path")` discards the base directory and returns `"/arbitrary/path"`, and `"../..."` climbs out of `/var/lib/qubes/vm-kernels`:
1. **Arbitrary dom0 path existence oracle:** Probing any dom0 path via `admin.property.Set +default_kernel` returns `"Kernel '<path>' not installed"` when the path does not exist, versus `"Kernel '<path>' not properly installed: missing 'vmlinuz' file"` when the path (file or directory, stat-ed as root by `qubesd`) exists.
2. **Directory escape out of `/var/lib/qubes/vm-kernels`:** Any dom0 directory outside `/var/lib/qubes/vm-kernels` containing a file named `vmlinuz` passes `validate_kernel` and is stored as `default_kernel`, causing VMs inheriting `default_kernel` to load `vmlinuz`, `initramfs`, `modules.img`, and `default-kernelopts-*.txt` from that directory. (The fix is to reject `'/'` and `'.'`/`'..'` in `validate_kernel` or share `_setter_kernel` with `Qubes.default_kernel`.)

### Preconditions under Qubes OS defaults and unverified assumptions
- **Not reachable under Qubes OS defaults:** `admin.property.Set` has `scope="global", write=True` (`qubes/api/admin.py:303`) and its default policy routes to `/etc/qubes/policy.d/include/admin-global-rwx`, which is empty by default (denying all non-dom0 qubes). Paranoid backup restore (`85-admin-backup-restore.policy`) grants only `admin.vm.property.Set` (which is protected by `_setter_kernel` rejecting `'/'`), not `admin.property.Set`.
- **Required precondition:** A non-default qrexec policy granting a non-dom0 qube (e.g., an opt-in GuiVM or delegated management qube allowed to change `default_kernel` without full dom0 filesystem visibility) permission to call `admin.property.Set +default_kernel` on `dom0`.
- **Unverified assumption:** Whether any optional GuiVM salt formula outside this repository (`qubes-mgmt-salt-dom0-virtual-machines`) grants `admin.property.Set +default_kernel` to `sys-gui` without granting full `admin-global-rwx` was not verified because that repository is not in `/srv/lanes/qubeswave/trees/r43`.

### Decisive verification observation
- Send `admin.property.Set +default_kernel` targeting `dom0` (or assign `app.default_kernel`) with an existing dom0 path (e.g., `/etc/passwd` or `../../../etc/passwd`) and a nonexistent dom0 path (e.g., `/etc/nonexistent-probe`): observe the two distinct `QubesPropertyValueError` messages (`missing 'vmlinuz' file` vs `not installed`), whereas after fixing (`'/'` and `'.'`/`'..'` rejected before `os.path.exists`), both should fail uniformly with `"Kernel name cannot contain '/'"` (or equivalent invalid-name rejection) without touching the filesystem.

### Duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `validate_kernel`, `default_kernel`, `on_property_pre_set_default_kernel`, `_setter_kernel`, and path traversal in `qubes/app.py`.
- **Status:** New (no matching QSB, advisory, issue, or PR found).

### r44 parity check
- **Present in `r44`:** Yes. `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/app.py` contains the identical code at `validate_kernel` (`988-1012`), `Qubes.default_kernel` (`1209-1213`, no `setter`), and `Qubes.on_property_pre_set_default_kernel` (`2137-2143`).

### Cross-repo variant check (`qubesidx.py`)
Ran `qubesidx.py similar` on `Qubes.on_property_pre_set_default_kernel` and `validate_kernel`, plus `qubesidx.py query --tree all "os.path.join untrusted property name exists validate kernel directory path traversal"`. Checked hits:
- `qubes-core-admin/qubes/vm/qubesvm.py:_setter_kernel` (`r43:69-81`, `r44:69-81`) and `QubesVM.on_property_pre_set_kernel` (`r43:1276-1279`): Rejects `'/'` in `kernel`; does not explicitly reject `'.'` or `'..'`, so `..` reaches `validate_kernel` and produces `"missing 'vmlinuz' file"` for `/var/lib/qubes`, but cannot traverse further or probe arbitrary paths because `'/'` is rejected.
- `qubes-core-admin/qubes/app.py:validate_kernel` (`r43:711-735`, `r44:988-1012`): Shared helper where the missing path-separator / `..` check lives.
- `qubes-core-admin/qubes/storage/__init__.py:Storage.kernels_dir` (`r43:679-694`, `r44:684-699`) and `qubes-core-admin/qubes/storage/kernels.py:LinuxModules.kernels_dir` (`r43:55-59`): Both pass `self.vm.kernel` (inherited from `default_kernel` when default) directly to `os.path.join`, relying on upstream property validation.
- `qubes-core-admin/qubes/storage/file.py:_check_path` (`r43:735-739`): Internal helper called on pool-constructed image paths (validated VM names), not untrusted property strings.
- `qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.dir_path` (`r43:1098-1103`, `r44:1215-1220`): Joins `self.name`, which is strictly validated by `validate_name` (`[a-zA-Z][a-zA-Z0-9_-]*`).
- `qubes-linux-utils/qrexec-lib/unicode.c:validate_path` / `qubes_pure_validate_file_name*` and `qubes-core-qubesdb/client/qdb-client.c:verify_path`: Unrelated C path validators in separate repos.
- All other `Qubes` properties in `qubes/app.py:837-977` use `VMProperty`, `_setter_pool`, `int`, or `bool` rather than unsanitized filesystem paths.

### Confidence
- **Confidence:** `low`
- **Why:** The missing path-separator check on `Qubes.default_kernel` / `validate_kernel` is unambiguously real and directly inconsistent with `QubesVM.kernel`'s `_setter_kernel`, but it is **blocked under Qubes OS defaults** because `admin.property.Set` on `dom0` is default-deny for all non-dom0 qubes (`include/admin-global-rwx` is empty). Impact depends on a non-default GuiVM or delegated admin policy granting `admin.property.Set +default_kernel` without full dom0 trust.
