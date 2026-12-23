# Security Audit Findings: Q43-D-0082

## LEAD Q43-D-0082-01 | qubes-core-admin/qubes/vm/qubesvm.py:1040 | Unbounded untrusted `boot-mode.kernelopts.*` bypasses 512-char Xen cmdline cap and overrides dom0 kernelopts/LSM flags

### Trust Boundary and Call Chain
- **Trust boundary**: `guest (StandaloneVM / TemplateVM) -> dom0` (via default-allowed `qubes.FeaturesRequest`), and `backup-restore-mgmt DispVM -> dom0` (during paranoid backup restore via `admin.vm.feature.Set`).
- **Call chain (Path 1 — `qubes.FeaturesRequest`)**:
  1. `qubes-core-admin/qubes-rpc-policy/90-default.policy:25` (`qubes.FeaturesRequest * @anyvm dom0 allow`).
  2. `qubes-core-admin/qubes/api/misc.py:35-68` (`QubesMiscAPI.qubes_features_request`) reads `/features-request/*` from `self.src.untrusted_qdb` (up to `QDB_MAX_DATA - 1 = 3071` bytes per value, `qubes-core-qubesdb/daemon/db-cmds.c:127`) and enforces only `safe_set = string.ascii_letters + string.digits + "-.,_= "` with no length limit.
  3. `qubes-core-admin/qubes/ext/core_features.py:36,123-186` (`CoreFeatures.qubes_features_request`) accepts any VM without a `template` attribute (StandaloneVMs and TemplateVMs) and copies `boot-mode.kernelopts.<mode>` and `boot-mode.active` into `vm.features` with no length limit and no option filtering.
  4. `qubes-core-admin/qubes/vm/qubesvm.py:736-742` (`QubesVM.bootmode`, defaulting to `_default_bootmode` at `qubesvm.py:222-249`) resolves `self.bootmode` to `vm.features["boot-mode.active"]`.
  5. `qubes-core-admin/qubes/vm/qubesvm.py:1040-1056` (`QubesVM.bootmode_kernelopts`) reads `self.features.check_with_template(f"boot-mode.kernelopts.{self.bootmode}", None)` and returns `f" {kernelopts}"` verbatim without any length or content check.
  6. `qubes-core-admin/qubes/vm/qubesvm.py:1494` (`QubesVM.start`) -> `qubesvm.py:2886` (`_update_libvirt_domain`) -> `qubes/vm/__init__.py:584-598` (`create_config_file`) renders `qubes-core-admin/templates/libvirt/xen.xml:65,67,69,71` into the libvirt `<cmdline>` passed to `libvirt_conn.defineXML()`.
- **Call chain (Path 2 — paranoid backup restore)**:
  1. `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:15` (`admin.vm.feature.Set * @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0`).
  2. `qubes-core-admin/qubes/api/admin.py:1176-1193` (`QubesAdminAPI.vm_feature_set`) permits printable ASCII (`[\x20-\x7E]*`) of unbounded length for `boot-mode.kernelopts.<mode>` and `boot-mode.active`, reaching `QubesVM.bootmode_kernelopts` and `templates/libvirt/xen.xml:65-71` on VM start.

### Attacker-Controlled Input, Vulnerable Code, and Impact
- **Attacker controls**: The `boot-mode.kernelopts.<mode>` value (up to 3,071 bytes of `[A-Za-z0-9-.,_= ]` from a StandaloneVM or TemplateVM via `qubes.FeaturesRequest`, or arbitrary printable ASCII of unbounded length from `@tag:backup-restore-mgmt` via `admin.vm.feature.Set`) and the active boot mode selection via `boot-mode.active` (when dom0 has not explicitly overridden `vm.bootmode`).
- **Vulnerable code (`qubes-core-admin/qubes/vm/qubesvm.py:1040-1056`)**:
```python
    @property
    def bootmode_kernelopts(self):
        if self.bootmode == "default":
            return ""
        kernelopts = self.features.check_with_template(
            f"boot-mode.kernelopts.{self.bootmode}", None
        )
        if kernelopts is None:
            default_bootmode = _default_bootmode(self)
            if default_bootmode == "default":
                return ""
            kernelopts = self.features.check_with_template(
                f"boot-mode.kernelopts.{default_bootmode}", None
            )
            if kernelopts is None:
                return ""
        return f" {kernelopts}"
```
- **Contrasting invariant in the same file (`qubes-core-admin/qubes/vm/qubesvm.py:84-98`)**:
```python
def _setter_kernelopts(self, prop, value):
    """
    Helper for setting the domain kernelopts and running sanity checks on it.
    """
    if not value:
        return ""
    value = str(value)
    # At least some parts of the Xen boot ABI limits the cmdline to 1024 chars.
    # Limit it here to 512 chars, to leave some space for kernelopts_common
    # and still be safe also against off-by-one errors.
    if len(value) > 512:
        raise qubes.exc.QubesPropertyValueError(
            self, prop, value, "Kernelopts value too long (512 chars max)"
        )
    return value
```
- **Consumer (`qubes-core-admin/templates/libvirt/xen.xml:63-73`)**:
```xml
            {% if vm.kernel %}
                {% if vm.features.check_with_template('no-default-kernelopts', False) -%}
                <cmdline>{{ vm.kernelopts }}{{ vm.bootmode_kernelopts }}</cmdline>
                {% elif vm.features.check_with_template('apparmor', '0') == '1' -%}
                <cmdline>{{ vm.kernelopts_common }}{{ vm.kernelopts }} apparmor=1 security=apparmor{{ vm.bootmode_kernelopts }}</cmdline>
                {% elif vm.features.check_with_template('selinux', '0') == '1' -%}
                <cmdline>{{ vm.kernelopts_common }}{{ vm.kernelopts }} selinux=1 security=selinux{{ vm.bootmode_kernelopts }}</cmdline>
                {% else -%}
                <cmdline>{{ vm.kernelopts_common }}{{ vm.kernelopts }}{{ vm.bootmode_kernelopts }}</cmdline>
                {% endif -%}
            {% endif %}
```
- **What goes wrong**:
  1. **Bypass of Xen cmdline length invariant**: `_setter_kernelopts` explicitly enforces `<= 512` chars to stay under Xen's 1,024-char boot ABI command-line limit and guard against off-by-one bugs (`qubes/tests/vm/qubesvm.py:605` tests rejection of `"A" * 1024`). `QubesVM.bootmode_kernelopts` (and `CoreFeatures.qubes_features_request`) performs no length check at all, letting an untrusted StandaloneVM/TemplateVM inject up to 3,071 bytes into dom0's libvirt `<cmdline>` (and `@tag:backup-restore-mgmt` inject arbitrary lengths via `admin.vm.feature.Set`).
  2. **Override of dom0-configured `kernelopts` and LSM boot flags**: Because `xen.xml:65-71` appends `{{ vm.bootmode_kernelopts }}` after `vm.kernelopts_common`, `vm.kernelopts`, and `apparmor=1 security=apparmor` / `selinux=1 security=selinux`, a guest-requested boot mode can append later Linux kernel options (`apparmor=0`, `selinux=0`, `enforcing=0`, overriding dom0-set `kernelopts`) on the next boot whenever `vm.bootmode` uses its default.
  3. **No XML injection**: Verified that `qubes/app.py:1028-1036` creates the Jinja2 environment with `autoescape=True`, so XML metacharacters (`<`, `>`, `&`, `"`, `'`) in `bootmode_kernelopts` are XML-escaped and cannot inject arbitrary libvirt XML elements (QSB-066 remains mitigated).

### Preconditions and Unverified Assumptions
- **Preconditions under Qubes OS defaults**:
  - For Path 1 (`qubes.FeaturesRequest`): the attacker must be inside a StandaloneVM or TemplateVM (AppVMs/DispVMs are ignored by `core_features.py:36`), the VM must use a dom0-provided kernel (`vm.kernel` non-empty), and `vm.bootmode` must remain at its default (`_default_bootmode`). Note that in default Linux guests, `qubes-core-qubesdb/daemon/qubes-db.service:8` starts `qubesdb-daemon 0` without `--rw-socket-perms`, leaving `rw_socket_mode = 0666` (`db-daemon.c:44`), so unless a guest distro restricts the socket/directory, even non-root guest processes can write `/features-request/*` and call `qubes.FeaturesRequest`.
  - For Path 2 (`admin.vm.feature.Set`): the user must restore an untrusted backup in paranoid mode (`@tag:backup-restore-mgmt`) and subsequently start a restored qube that uses a dom0-provided kernel.
- **Assumptions not yet verified**:
  - Whether a >1,024-byte (e.g., 3,071-byte or >4 KB) `<cmdline>` triggers only safe truncation/boot failure in `libvirt` / `libxl` / `libxc` / Xen PV/PVH boot loaders on Qubes OS 4.3.2, or causes an error/off-by-one/crash in dom0 `libvirtd` or Xen domain builder (requires verifying Xen/libvirt sources or runtime behavior outside this source-only chunk).
  - Under Qubes OS's strict threat model, root inside a StandaloneVM or TemplateVM already controls that VM's root filesystem (and TemplateVM controls derived AppVMs' rootfs), so overriding guest kernel LSM flags matters primarily when dom0 intends `kernelopts`/`apparmor`/`selinux` to constrain a StandaloneVM or when a guest separates unprivileged users from root/sysmaint (e.g., Kicksecure `user-sysmaint-split` if `/var/run/qubes/qubesdb.sock` is not restricted).

### Decisive Verification Observation
- On a test StandaloneVM using a dom0-provided kernel (`vm.kernel` set) with `vm.features["apparmor"] = "1"` and `vm.bootmode` left at default:
  1. Have the StandaloneVM write `/features-request/boot-mode.kernelopts.long` (e.g., a 1,500-char string containing `apparmor=0`) and `/features-request/boot-mode.active = long` into QubesDB and invoke `qubes.FeaturesRequest`.
  2. Observe in dom0 that `vm.bootmode` resolves to `"long"`, `len(vm.bootmode_kernelopts)` exceeds 1,024 chars (bypassing `_setter_kernelopts`'s 512-char cap), and `vm.create_config_file()` emits `<cmdline>... apparmor=1 security=apparmor ... apparmor=0</cmdline>` with total `<cmdline>` length > 1,024 bytes.
  3. Start the VM in PV and PVH modes and observe whether `libvirtd`/`libxl`/Xen accepts, truncates, rejects, or errors on the oversized `<cmdline>`, and inspect `/proc/cmdline` in the booted guest to confirm whether `apparmor=0` overrides `apparmor=1`.

### Duplicate Check
- Checked `/srv/lanes/qubeswave/history.tsv` (636 entries) and `/srv/lanes/qubeswave/ref/tracker/`.
- **Status**: **New** (not previously reported or fixed).
  - Distinct from `ADV:11-LOW-dom0-qubesd-startup-and-save-failures.md` / `audit/phase1/core-admin.md:44` (which covers `\x0b`/`\x0c` in `qubes.property.sanitize` causing `Qubes.save()` failure for `bootmode`/`kernelopts`).
  - Distinct from `QubesOS/qubes-core-admin#1023` (which caps the *number* of features in `qubes.FeaturesRequest`, not `boot-mode.kernelopts.*` value length or `bootmode_kernelopts` cmdline assembly).
  - Distinct from QSB-066 (XML injection via libvirt templates, still mitigated here by Jinja2 `autoescape=True`).

### r44 Comparison
- **Same vulnerable code in `r44`**: **Yes.**
  - `r44/qubes-core-admin/qubes/vm/qubesvm.py:1154-1170` (`QubesVM.bootmode_kernelopts`) is line-for-line identical to `r43` lines 1040-1056.
  - `r44/qubes-core-admin/qubes/ext/core_features.py:123-186` and `r44/qubes-core-admin/templates/libvirt/xen.xml:63-73` are also identical.

### Cross-Repo Variant Check (`qubesidx.py`)
- **`qubesidx.py similar r43:qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.bootmode_kernelopts`** (top checked hits):
  1. `qubes-core-admin/qubes/vm/qubesvm.py:2347-2360` (`QubesVM.get_default_user`, rank 9, score 0.6633; `r44` lines 2824-2837): **Direct sibling variant** (outside this chunk, in `Q43-D-0084`) — returns `boot-mode.default-user.{self.bootmode}` verbatim from `vm.features` populated by `CoreFeatures.qubes_features_request` without enforcing `on_property_pre_set_default_user`'s leading-`-` or allowed-character checks (`qubesvm.py:1257-1274`), letting a StandaloneVM/TemplateVM supply a leading-`-` or space-containing username up to 3,071 bytes to `run_service`/`run` (which invoke `qrexec-client` without `--`) and `start_qrexec_daemon`.
  2. `qubes-core-admin/qubes/ext/core_features.py:31-235` (`CoreFeatures.qubes_features_request`, rank 15, score 0.6079): **Upstream producer** — copies `boot-mode.kernelopts.*` and `boot-mode.default-user.*` with no length cap or option/username validation beyond `misc.py:61`.
  3. `qubes-core-admin/qubes/vm/qubesvm.py:84-98` (`_setter_kernelopts`, rank 6, score 0.7147): enforces the 512-char limit that `bootmode_kernelopts` lacks.
  4. `qubes-core-admin/qubes/vm/qubesvm.py:2694-2732` (`QubesVM.kernelopts_common`, rank 2, score 0.8521) and `_default_kernelopts` (`297-333`, rank 3, score 0.8315): read only dom0-owned files under `kernels_dir`; clean.
- **`qubesidx.py query "kernelopts cmdline boot-mode untrusted features request length limit"`** (top checked hits):
  1. `qubes-core-admin/qubes/api/misc.py:36-80` (`QubesMiscAPI.qubes_features_request`, rank 5, score 0.6001): validates ASCII charset `[A-Za-z0-9-.,_= ]` but enforces no per-value length bound.
  2. `qubes-core-admin/qubes/ext/windows.py:27-64` (`WindowsFeatures.qubes_features_request`, rank 9, score 0.5769): strict allowlist (`"Windows"`, `"Linux"`, `"1"`); clean.
  3. `qubes-core-admin/qubes/ext/supported_features.py:34-74` (`SupportedFeaturesExtension.supported_features`, rank 19, score 0.5482): accepts only `"1"`; clean.

### Confidence
- **Confidence**: `low`
- **Why**: The bypass of `_setter_kernelopts`'s 512-char Xen cmdline cap and the post-`apparmor=1`/`selinux=1`/`kernelopts` placement in `xen.xml` are directly confirmed in source for both `r43` and `r44`. However, Jinja2 `autoescape=True` prevents XML injection into `libvirt.xml`, the real-world dom0 impact of an oversized `<cmdline>` in Xen/libxl/libvirt (crash/off-by-one vs harmless truncation/boot error) has not been verified against Xen/libvirt runtime, and under Qubes OS's default threat model a compromised StandaloneVM or TemplateVM already controls its own root filesystem.
