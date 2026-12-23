# Bug-Class Checklist — Chunk Q44-S-0020

Chunk: `Q44-S-0020` (`r44`, class `S`, 85 lines, 3 functions)
File: `qubes-core-admin/qubes-rpc-policy/generate-admin-policy:1-85`

## Whole-Chunk Execution Context
- `qubes-core-admin/qubes-rpc-policy/generate-admin-policy` is a build-time helper executed exclusively during `make install` at `qubes-core-admin/Makefile:185-197` to generate `$(DESTDIR)/etc/qubes/policy.d/90-admin-default.policy`.
- Verified via `qubes-core-admin/rpm_spec/core-dom0.spec.in` and cross-repo grep across `/srv/lanes/qubeswave/trees/r44/`: the script itself is NOT installed into dom0 or any VM RPM, and is never invoked at runtime by `qubesd`, `qrexec-policy-daemon`, or any RPC service.
- Comparison against `r43` (`/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes-rpc-policy/generate-admin-policy`): the only diff between `r43` and `r44` is a typo fix renaming local parameter `clasifiers` -> `classifiers` at lines 46-58 (zero behavioral change).

## Bug-Class Sweep

### (a) C memory & integer safety
- **Status:** Not applicable (pure Python 3 script, lines 1-85; no C code, ctypes, struct packing, or manual memory/buffer operations).
- **Checked:** `generate-admin-policy:1-85`.

### (b) Shared memory & double-fetch
- **Status:** Clean / Not applicable.
- **Checked:** `generate-admin-policy:1-85`. The script uses no Xen grant rings, vchan, X11 SHM, QubesDB, or XenStore reads. It reads static build-tree inputs (`args.header` at line 74 and `qubes.api.admin.QubesAdminAPI.list_methods()` at line 76) once at build time.

### (c) Path, filename & filesystem safety
- **Status:** Clean (build-time trusted inputs only).
- **Checked:**
  - `generate-admin-policy:30-38`: CLI path defaults (`--include-base='include'`, `--dest='/etc/qubes/policy.d/90-admin-default.policy'`, `--header='90-admin-default.policy.header'`).
  - `generate-admin-policy:64-66`: `os.path.join(args.include_base, file_to_include)` joins trusted `--include-base` (`include` in `Makefile:185`) with `admin-{scope}-{rwx}` where `scope` is constrained to `('local', 'global')` (line 52) and `rwx` is constrained to `'rwx'` or `'ro'` (lines 57-59). No path traversal or symlink-following risk from untrusted inputs.
  - `generate-admin-policy:73-75`: `open(os.path.join(args.dest), 'w')` (note redundant single-arg `os.path.join`) and `open(args.header)` operate solely on trusted build paths passed by `Makefile:186-187` inside the package build root `$(DESTDIR)`.

### (d) Protocol framing & escaping
- **Status:** Clean.
- **Checked:**
  - `generate-admin-policy:64-66`: formats `!include-service {} * {}\n` using `apiname` (from static `@qubes.api.method(...)` names and `setup.py` entry-point names in `qubes/api/admin.py` / `setup.py`) and `os.path.join(args.include_base, file_to_include)`.
  - Verified all 89 `@qubes.api.method` decorators in `qubes/api/admin.py` (lines 128-2741) and entry points in `setup.py:56-85`: no whitespace, newlines, control characters, or policy-syntax metacharacters appear in any `apiname`.
  - Checked `qubes-core-qrexec/qrexec/policy/parser.py:2007-2022` (`handle_include_service`): emitted lines match `!include-service {service} * {path}` syntax and are validated at policy load time by `validate_service_and_argument()`.

### (e) Command & option injection (Shell/C/Python)
- **Status:** Clean.
- **Checked:** `generate-admin-policy:1-85`. No `subprocess`, `os.system`, `popen`, `eval`, `exec`, or shell invocation anywhere in the file. No environment variable smuggling at runtime because the script is not installed or run on dom0.

### (f) Policy, authorization & state machine
- **Status:** Clean (no cross-boundary security defect in `generate-admin-policy`).
- **Checked:**
  - `generate-admin-policy:46-66`: `write_default_policy()` validates via `assert` that `'scope' in classifiers` (L48), `any(attr in classifiers for attr in ('read', 'write', 'execute'))` (L50), and `classifiers['scope'] in ('local', 'global')` (L52). Note: `qubes/api/__init__.py:104-124` already validates `read`, `write`, `execute` are booleans and `scope in [None, "local", "global"]` when the `@qubes.api.method` decorator runs. Even though `assert` would be stripped under `python3 -O`, `Makefile:185` invokes `qubes-rpc-policy/generate-admin-policy` directly via `#!/usr/bin/python3` (without `-O`), so assertions are active during package builds.
  - Classifier-to-file mapping (`generate-admin-policy:55-59`): if `write` or `execute` is truthy, maps to `admin-{scope}-rwx`; otherwise maps to `admin-{scope}-ro`. Checked whether an all-False classifier (`read=False, write=False, execute=False`) could accidentally land in `ro`: in `qubes/api/__init__.py:47`, `read` defaults to `True`, and verified across all 89 `@qubes.api.method` decorators in `qubes/api/admin.py` (both `r44` and `r43`) that every method has `scope` in `('local', 'global')`, every mutating/executing method sets `write=True` or `execute=True`, and read-only methods (`List`, `Get`, `GetAll`, `GetDefault`, `Help`, `Info`, `UsageDetails`, `Index`, `Events`, `CheckWith*`, `Available`, `Assigned`, `Attached`, `Stats`, `CurrentState`, `ListSnapshots`, `ListDrivers`, `Dom0HomeSize`) correctly map to `ro`.
  - Checked default include files (`qubes-rpc-policy/admin-{local,global}-{ro,rwx}`): all four ship with comments only (and `*-ro` includes `*-rwx`), granting zero `allow`/`ask` rules by default; `qrexec` fails closed (`AccessDenied`) for all untrusted qubes.
  - Checked `Makefile:185-197` + `90-admin-default.policy.header`:
    - `admin.vm.Create.AdminVM`, `admin.vm.CreateInPool.AdminVM`, and `admin.vm.device.testclass.*` are excluded via `--exclude`.
    - `admin.vm.Console` appears both in `90-admin-default.policy.header:19` (`!include-service admin.vm.Console * include/admin-local-rwx`) and in `QubesAdminAPI.list_methods()` (`qubes/api/admin.py:861-869`, `scope="local", write=True`), producing two identical `!include-service admin.vm.Console * include/admin-local-rwx` directives in `90-admin-default.policy`. Both include the exact same file with the same rules; first-match evaluation makes the second directive redundant and security-neutral.
    - `admin.vm.Create.RemoteVM` and `admin.vm.CreateInPool.RemoteVM` are emitted into `90-admin-default.policy` (via `qubes.vm` entry points in `setup.py:62`) under `include/admin-global-rwx` (empty by default), while `Makefile:4-126` (`ADMIN_API_METHODS_SIMPLE`) does not install `/etc/qubes-rpc/admin.vm.Create.RemoteVM` or `admin.vm.CreateInPool.RemoteVM` symlinks (harmless/fail-closed: policy has no allow rules by default and no RPC endpoint symlink exists).
    - `admin.vm.volume.Import`, `admin.vm.volume.ImportWithSize`, and `admin.vm.device.{mic,usb}.*` are explicitly listed in `90-admin-default.policy.header:20-38` because those handlers live outside `qubes/api/admin.py` (shell RPC scripts or external packages `qubes-gui-daemon` / `qubes-app-linux-usb-proxy`).

### (g) Network & firewall
- **Status:** Not applicable (no networking, interfaces, routing, conntrack, nftables, DNS, or proxy logic in this chunk).
- **Checked:** `generate-admin-policy:1-85`.

### (h) Error paths & resource exhaustion
- **Status:** Clean (build-time script only; no untrusted qube can trigger execution, loops, allocations, or file descriptors in this script).
- **Checked:** `generate-admin-policy:69-81`. `open(args.dest, 'w')` and `open(args.header)` use context managers (`with`), properly closing file descriptors on error.

### (i) Historical QSB & duplicate check
- **Status:** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
- **Findings:**
  - `ADV:84-LOW-OPTIN-sys-gui-keeps-global-admin-write-access` and `ADV:89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes` reference `generate-admin-policy` / `90-admin-default.policy` as background context for opt-in `sys-gui` Salt policy management (`template-gui.jinja`) and missing per-qube filtering in `admin.pool.volume.List` / `admin.vm.Stats` (`qubes/api/admin.py` and `qubes/ext/admin.py`), NOT a bug in `generate-admin-policy`.
  - No historical QSB or advisory identifies a defect in `generate-admin-policy` itself, and no sibling variant exists in this chunk.
