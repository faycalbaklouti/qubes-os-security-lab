# Security Findings — Chunk Q43-D-0084

## LEAD Q43-D-0084-01 | qubes-core-admin/qubes/vm/qubesvm.py:2347 | QubesVM.get_default_user returns unvalidated boot-mode.default-user feature, enabling qrexec command injection and qrexec-client option injection

### Trust boundary and call chain
1. **Path A — `feature.Set caller (GuiVM / limited mgmtVM / backup-restore-mgmt) -> target Qube` (arbitrary root shell execution inside target qube via qrexec `:` protocol injection):**
   - `qubes-core-admin/qubes/api/admin.py:1176-1193` (`QubesAdminAPI.vm_feature_set`, `admin.vm.feature.Set`) accepts any printable ASCII value `[\x20-\x7E]*` (including `:`, spaces, leading `-`, quotes, and shell metacharacters) for `boot-mode.kernelopts.<mode>`, `boot-mode.default-user.<mode>`, and `boot-mode.active`; `qubes-core-admin/qubes/ext/admin.py:30-35` (`PROHIBITED_FEATURES`) does not prohibit `boot-mode.*`, and no `domain-feature-pre-set` handler validates `boot-mode.default-user.*`.
   - `qubes-core-admin/qubes/vm/qubesvm.py:222-249` (`_default_bootmode`) resolves `self.bootmode` to `<mode>` when `boot-mode.active` is `<mode>` and `boot-mode.kernelopts.<mode>` exists.
   - `qubes-core-admin/qubes/vm/qubesvm.py:2347-2360` (`QubesVM.get_default_user`) returns the raw `boot-mode.default-user.<mode>` feature string without applying the username restrictions in `_setter_default_user` (`qubesvm.py:123-135`) or `on_property_pre_set_default_user` (`qubesvm.py:1257-1274`).
   - `qubes-core-admin/qubes/vm/qubesvm.py:2155-2179` (`QubesVM.start_qrexec_daemon`) passes `self.get_default_user()` as positional argument `default_user` to `qrexec-daemon` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1750`).
   - When any authorized `DEFAULT:QUBESRPC <service> <src>` request is sent to the target VM (via qrexec policy `user=DEFAULT`, `qubes-core-qrexec/qrexec/policy/parser.py:831`, or `qrexec/client.py:112`), `qubes-core-qrexec/daemon/qrexec-daemon.c:661-679` replaces `DEFAULT` with `default_user`, emitting `<default_user>:QUBESRPC <service> <src>` over vchan to the target VM's `qrexec-agent`.
   - `qubes-core-qrexec/libqrexec/exec.c:549-570` (`parse_qubes_rpc_command`) splits on the first `:` (`strchr(cmdline, ':')`), setting `cmd->username` to the prefix before the first `:` and `cmd->command` to everything after it. Because `cmd->command` no longer starts with `"QUBESRPC "`, `prog` stays `NULL` and `qubes-core-qrexec/agent/qrexec-agent.c:316` executes `execle(pw->pw_shell, arg0, "-c", cmd, NULL, env)` as `cmd->username` (e.g., `root`).

2. **Path B — `guest (StandaloneVM / TemplateVM) -> dom0` (qrexec-client option injection under default Qubes OS policy):**
   - `qubes-core-admin/qubes-rpc-policy/90-default.policy:25` allows `qubes.FeaturesRequest * @anyvm dom0 allow` by default.
   - `qubes-core-admin/qubes/api/misc.py:35-69` (`QubesMiscAPI.qubes_features_request`) reads `/features-request/*` from the guest's QubesDB and allows every value matching `safe_set = string.ascii_letters + string.digits + "-.,_= "` (line 61) — permitting empty strings, spaces, `=`, `,`, and leading `-` (not `:`).
   - `qubes-core-admin/qubes/ext/core_features.py:35,123-186` (`CoreFeatures.qubes_features_request`) accepts `boot-mode.kernelopts.<mode>`, `boot-mode.default-user.<mode>`, and `boot-mode.active` from any StandaloneVM or TemplateVM (`getattr(vm, "template", None)` is falsy) without validating `boot-mode.default-user.<mode>` as a username.
   - `qubes-core-admin/qubes/vm/qubesvm.py:2347-2360` (`QubesVM.get_default_user`) returns the attacker-supplied value to `QubesVM.run_service` (`qubesvm.py:1881,1902-1910`) and `QubesVM.run` (`qubesvm.py:1950,1952-1958`), both of which pass `"{}:QUBESRPC {} {}".format(user, service, source)` / `"{}:{}".format(user, command)` to dom0's `qrexec-client` **without a `"--"` option terminator**.
   - `qubes-core-qrexec/daemon/qrexec-client.c:188-260` parses argv with `getopt_long(argc, argv, "hd:l:eEc:p:tTw:Wk", longopts, NULL)` (GNU argument permutation enabled), interpreting a leading-`-` username as CLI options to dom0's `qrexec-client`.

### Attacker control, vulnerable code, and failure mode
Vulnerable code in `qubes-core-admin/qubes/vm/qubesvm.py:2347-2360`:
```python
    def get_default_user(self):
        """Return a user account name suitable for use as a default user.

        Usually returns the value of the default_user property, but also
        allows boot modes to override the default user.
        """
        if self.bootmode == "default":
            return self.default_user
        bootmode_default_user = self.features.check_with_template(
            f"boot-mode.default-user.{self.bootmode}", None
        )
        if bootmode_default_user is None:
            return self.default_user
        return bootmode_default_user
```

Compare against the existing validation enforced on the `default_user` property in the same file (`qubesvm.py:123-135` and `1257-1274`):
```python
def _setter_default_user(self, prop, value):
    """Helper for setting default user"""
    value = str(value)
    # specifically forbid: ':', ' ', """, '"'
    allowed_chars = string.ascii_letters + string.digits + "_-+,."
...
    @qubes.events.handler("property-pre-set:default_user")
    def on_property_pre_set_default_user(
        self, event, name, newvalue, oldvalue=None
    ):
        # Not in the setter, a stored name must still load
        allowed_chars = set(string.ascii_letters + string.digits + "_-.")
        if (
            not newvalue
            or newvalue.startswith("-")
            or not set(newvalue) <= allowed_chars
        ):
            raise qubes.exc.QubesPropertyValueError(...)
```

What goes wrong:
- **Path A:** An attacker with `admin.vm.feature.Set` on a target VM (or its template) sets `boot-mode.kernelopts.m = ""`, `boot-mode.default-user.m = "root:<shell command> #"`, and `boot-mode.active = "m"`. Even though `default_user` explicitly forbids `:` and `qubes.VMShell` may be denied to that caller, `get_default_user()` returns the raw feature string containing `:`. When the target VM starts, `qrexec-daemon` expands `DEFAULT:` on any ordinary RPC service call into `root:<shell command> #:QUBESRPC ...`, causing `libqrexec/exec.c:550` to split on the first `:` and `qrexec-agent.c:316` to run `<shell command>` in a root shell.
- **Path B:** A compromised StandaloneVM (or TemplateVM) sets `boot-mode.default-user.m` to `"-h"` (or another leading-`-` string, space-containing string, or `""`) via `qubes.FeaturesRequest`. When dom0 calls `vm.run_service(...)` or `vm.run(...)` with default `user=None`, `qrexec-client` parses the injected leading `-` as an option: `"-h"` invokes `usage(argv[0], 0)` (`qrexec-client.c:253-255`) and exits `0` without running the requested service; other `-...` options (including `-l`) consume the final positional argument and fail at `if (optind >= argc)` (`qrexec-client.c:258`), so `-l` does **not** achieve dom0 local command execution here.

### Preconditions and unverified assumptions
- **Path A:** Requires a domain granted `admin.vm.feature.Set` on the target qube or its template (e.g., an opt-in GuiVM / management VM with local Admin API feature-write access, or `backup-restore-mgmt` under `85-admin-backup-restore.policy:15` during backup restore), and requires the target qube to start (or restart) so `start_qrexec_daemon()` loads the new `default_user`, followed by any `DEFAULT:QUBESRPC` call. **Unverified:** whether `qubes-core-admin-client`'s `--paranoid-mode` restore code strips `boot-mode.*` features before calling `admin.vm.feature.Set` (`qubes-core-admin-client` is not in the `r43` checkout).
- **Path B:** Reachable under Qubes OS defaults from any compromised StandaloneVM or TemplateVM (not AppVMs, which `core_features.py:35` ignores). Impact is limited to option injection into dom0 `qrexec-client` targeting that same VM (not dom0 code execution, because `"{}:QUBESRPC ..."` is the final argv element and `qrexec-client.c:258` requires `optind < argc`).

### Decisive observation for verification
- **Path A:** On a test qube whose policy denies `qubes.VMShell` to a caller holding `admin.vm.feature.Set`, set `boot-mode.kernelopts.t = ""`, `boot-mode.default-user.t = "root:id > /tmp/injected #"`, and `boot-mode.active = "t"`, start the qube, invoke any ordinary `DEFAULT:QUBESRPC` service on it, and observe that `/tmp/injected` is created as `uid=0(root)` inside the qube while `admin.vm.property.Set +default_user` rejects the same string with `QubesPropertyValueError`.
- **Path B:** From a StandaloneVM, advertise `boot-mode.kernelopts.t = "x"`, `boot-mode.default-user.t = "-h"`, and `boot-mode.active = "t"` via `qubes.FeaturesRequest`, then call `vm.run_service_for_stdio("qubes.GetDate")` in dom0 and observe `qrexec-client` printing its usage banner to stderr and returning exit code `0` without contacting the VM's qrexec agent.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **NEW**.
  - `ADV:02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation` covers leftover `backup-restore-mgmt` tags and `net.fake-ip`, not `boot-mode.default-user.*` or `get_default_user()`.
  - `ref/tracker/audit/phase1/core-admin.md:44` covers `\x0b`/`\x0c` XML persistence failures in `kernelopts`/`bootmode`, not `boot-mode.default-user.*` username bypass or qrexec `:`/`-` injection.

### Comparison with r44
- **Present in `r44` as well (identical vulnerable pattern):**
  - `r44/qubes-core-admin/qubes/vm/qubesvm.py:2824-2837`: `QubesVM.get_default_user` is verbatim identical and performs no validation.
  - `r44/qubes-core-admin/qubes/vm/qubesvm.py:2317-2325` (`run_service`) and `2367-2373` (`run`): still invoke `qrexec-client` without `"--"`.
  - `r44/qubes-core-admin/qubes/vm/qubesvm.py:2610` (`start_qrexec_daemon`): still passes `self.get_default_user()` to `qrexec-daemon`.
  - `r44/qubes-core-admin/qubes/api/admin.py:1542-1561` (`vm_feature_set`) and `r44/qubes-core-admin/qubes/ext/core_features.py:156-186`: still accept unvalidated `boot-mode.default-user.*` values.

### Cross-repo variant check
- `qubesidx.py similar r43:qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.get_default_user` checked top hits:
  - `qubes-core-admin/qubes/vm/qubesvm.py:1040-1056` (`QubesVM.bootmode_kernelopts`, outside chunk `Q43-D-0084`): sibling boot-mode feature reader that bypasses `_setter_kernelopts`'s 512-byte length limit (`qubesvm.py:94`), though `xen.xml` uses Jinja2 `autoescape=True` and `qubes.FeaturesRequest` limits characters to `[A-Za-z0-9\-.,_= ]` (only affects the VM's own kernel cmdline).
  - `qubes-core-admin/qubes/vm/qubesvm.py:123-135` (`_setter_default_user`) and `1257-1274` (`on_property_pre_set_default_user`): properly validate `default_user`, highlighting the missing validation on `boot-mode.default-user.*`.
  - `qubes-core-admin/qubes/vm/qubesvm.py:222-249` (`_default_bootmode`): looks up `boot-mode.active` and `boot-mode.kernelopts.*` directly from features.
- `qubesidx.py query "boot-mode default user feature without validation qrexec"` and `qubesidx.py query "qrexec-client option injection missing double dash username"` checked hits:
  - `qubes-core-qrexec/qrexec/client.py:100-115` (`make_command`): uses `"--"` for `qrexec-client-vm` and hardcodes `DEFAULT:` prefix for `qrexec-client` in dom0 (not vulnerable to option injection, but triggers Path A via `DEFAULT:` expansion in `qrexec-daemon`).
  - `qubes-core-qrexec/qrexec/policy/parser.py:795-835` (`AllowResolution.execute`): defaults to `user=DEFAULT`, causing normal policied peer-to-VM RPCs to trigger `qrexec-daemon`'s `DEFAULT:` expansion (Path A).
  - `qubes-desktop-linux-common/qubesappmenusext/__init__.py:37-57` (`AppmenusExtension.run_as_user`): uses `"runuser", "-u", user, "--"` with dom0 `qubes` group member (clean).

### Confidence
- **`medium`**: Both code paths and the exact validation bypass are verified verbatim across `qubes-core-admin` and `qubes-core-qrexec` in both `r43` and `r44`. Rated `medium` rather than `high` because the high-impact `:` -> root shell escalation (Path A) requires `admin.vm.feature.Set` authority on the target VM (such as a GuiVM/management VM or an unverified paranoid-restore path), whereas the default-install `qubes.FeaturesRequest` path (Path B) is constrained by `misc.py:61` (no `:`) and `qrexec-client.c:258` (no `-l` local execution).
