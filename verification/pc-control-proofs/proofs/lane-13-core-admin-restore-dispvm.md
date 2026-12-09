# Lane 13 Proof: Core Admin, Paranoid Backup Restore, DispVM Firewall/Preload, `qmemman`, `qubes.StartApp` & `appicons_create` (`Class A2`)

## Executive Verdict

**Classification:** **`Class A2` — Managed Python 3 Bytecode Logic / State / Path / Exception Defects (`0` Native Memory Corruption, `0` `PC`/`RIP` Control, `0` Shell/Eval Command Execution Pre-Fix and Post-Fix; `100%` Functional Bug Closure Post-Fix).**

Across all 10 assigned advisories and upstream issues (`#11317`, `#11318`, `#11319`, `#11323` closed/retracted, `#11324`), every affected code path in `qubes-core-admin`, `qubes-core-admin-client`, `qubes-desktop-linux-common`, and `qubes-core-agent-linux` (`qubes-rpc/qubes.StartApp`) runs inside memory-safe CPython 3 bytecode without raw native pointer writes, dynamic code compilation/evaluation, unsafe `pickle`/`marshal` deserialization, or untrusted shell command interpolation.

| Entry | Issue / Advisory | Pre-Fix Effect (Bounded & Honest) | Pre-Fix `PC` / Memory / Shell | Post-Fix Behavior (`Verified Patch`) |
|---|---|---|---|---|
| 1 | **`#11317` (`11317a..d`)** — `01/03-HIGH` *(unassisted QSB chain retracted; 4 narrower source defects)* | `AdminExtension.on_tag_add` copies protected tags from `tag-created-vm-with`; `RestoreInDisposableVM.finalize_tags` leaves forged `backup-restore-*` / role tags; `NetVMMixin` & `clone_vm` allow duplicate IPs overwriting `/qubes-firewall/<ip>/`. | `PC=0`, `mem_corrupt=0`, `shell=0` (`Class A2` Python set/dict/IP state) | Protected tags blocked; paranoid restore fail-closed cleanup & tag/feature sanitization; online duplicate IPs rejected & active firewall trees guarded; `clone_vm` skips `ip`/`ip6`. |
| 2 | **`#11318`** — `01/04-HIGH-named-disposable-loses-inherited-firewall.md` | `DispVM` clones `template.firewall` in RAM before `dir_path` exists and never writes `firewall.xml`, failing open to `0 accept` after `qubesd` restart or backup restore. | `PC=0`, `mem_corrupt=0`, `shell=0` (`Class A2` XML persistence omission) | `11318` saves `firewall.xml` on `domain-create-on-disk` (`0 drop` survives reload & backup) and cancels `_expire_timer` handles on DispVM close/removal. |
| 3 | **`#11319`** — `01/05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md` | `Firewall.load()` and `Firewall.clone()` omit scheduling `_expire_rules()`, leaving expired `accept` active in `sys-firewall` QubesDB while `qvm-firewall` hides it. | `PC=0`, `mem_corrupt=0`, `shell=0` (`Class A2` `asyncio` timer state) | `11319` immediately purges already-expired rules on `domain-load` and schedules `_on_expire_timer` on `load()` and `clone()`. |
| 4 | **`01-MEDIUM`** — `02/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md` | `qubes.StartApp:24` compares `QubesDB().read()` (`bytes`) against `arg` (`str`), always `False` for `>37`-char Flatpak IDs; `is_preload_outdated()` ignores firewall/tag drift. | `PC=0`, `mem_corrupt=0`, `shell=0` (`Class A2` `bytes` vs `str` check; launches only installed `.desktop` files via `Gio.DesktopAppInfo`) | `pass2-unified/qubes-core-agent-linux` commit `11/12` compares `== arg.encode()`, restoring `XDG_DATA_DIRS='/usr/share/qubes/xdg-override'` on 60-char Flatpak IDs. |
| 5 | **`02-MEDIUM`** — `02/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md` | `NetVMMixin` listens on dead `feature-pre-set:net.fake-*` event names instead of `domain-feature-pre-set:net.fake-*`, storing unvalidated printable strings in `vm.features`. | `PC=0`, `mem_corrupt=0`, `shell=0` (`Class A2` Python dict storage) | `pass2-unified/qubes-core-admin` commit `2/2` binds `domain-feature-pre-set/set/delete` and validates `ipaddress.IPv4Address` & `0..24` netmask (`QubesValueError` on bad input). |
| 6 | **`06-LOW-DOS`** — `02/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md` (`qmemman` half) | 310–400 digit XenStore `meminfo` string passes `.isdigit()` and raises `OverflowError: int too large to convert to float` in `dom.mem_used * 1.3`, caught in `qmemmand.py:170`. | `PC=0`, `mem_corrupt=0`, `shell=0` (`Class A2` managed CPython `PyLong_AsDouble` `OverflowError`) | `pass2-unified/qubes-core-admin` commit `1/2` rejects `len > 16` or non-ASCII digits (`returns None`), keeping `qmemman` balancing alive. |
| 7 | **`11-LOW`** — `02/11-LOW-dom0-qubesd-startup-and-save-failures.md` | Dotted `guivm`/`audiovm`/`relayvm` tags, `0x0b`/`0x0c` XML chars, cyclic `BlockDevice` parents (managed `RecursionError`), huge digit strings, backup PTY control bytes, and `qubes.ConnectTCP` octal port parsing. | `PC=0`, `mem_corrupt=0`, `shell=0` (`Class A2`; `ConnectTCP` default-denied & gated by qrexec `[A-Za-z0-9+._-]`) | `pass2-unified/qubes-core-admin` commit `1/2` rejects dotted VM tags, `0x0b`/`0x0c`, PTY control bytes, `>19`-digit integers, breaks `BlockDevice` cycles in `O(V)`, and enforces `^[1-9][0-9]{0,4}$`. |
| 8 | **`#11323` (`19-HIGH-OPTIN`)** — `02/19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md` | **CLOSED / RETRACTED** (2 Dec 2026 by maintainer `marmarek`): `sys-gui` intentionally holds delegated admin permissions and `devices_denied` is a UI manual-attach guard, not an API boundary. | `PC=0`, `mem_corrupt=0`, `shell=0` (`Class A2` retracted non-vulnerability) | No patch applied (intentional upstream design preserved; withdrawn device hunks excluded from verified patches). |
| 9 | **`#11324` (`21-MEDIUM`)** — `02/21-MEDIUM-dom0-appicons-path-traversal.md` | `menu-items` entries containing `/` (e.g. `../../outside.desktop`) cause `Appmenus.appicons_create()` to re-tint an existing `.png` outside the qube's `apps.icons` dir via Pillow. | `PC=0`, `mem_corrupt=0`, `shell=0` (`Class A2` Pillow PNG decode/HSV-tint/PNG-encode only; valid `89 50 4e 47` output, 0 arbitrary/executable bytes) | `11324` filters `[... for x in whitelist if x and '/' not in x]`, leaving sibling/outside PNGs byte-for-byte untouched while preserving `_private.png` & `org..example.png`. |
| 10 | **`49-MEDIUM`** — `02/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md` (`core-admin` scope) | Preloaded DispVMs miss firewall/tag/expiry changes; `AUDIO`/`GUI` omit `clone-properties` (leaving wrong `audiovm-dom0`/`guivm-dom0` tags); `main` `QubesVM.start()` cancel & `vm_remove`/`ImportEnd` locking races. | `PC=0`, `mem_corrupt=0`, `shell=0` (`Class A2` `asyncio.Lock` / `Task` / tag-set state) | `p6-qubesd-net-whonix/qubes-core-admin-{r43,main}.patch` invalidates/refreshes stale preloads, reconciles `audiovm-*`/`guivm-*` on `clone-properties`, cleans up cancelled `start()` (`main`), and serializes `vm_remove` & `ImportEnd` under `startup_lock`. |

---

## 1. Static Python AST Memory-Safety & No-Dynamic-Exec Proof (`Task 1`)

We ran `reproducers/pc-control-proofs/common/py_ast_boundary_check.py` across all **14 primary target Python modules** (`11,532` LOC) and **16 companion touched modules** (`12,300` LOC) across four repository trees (`origin/release4.3`, `origin/main`, checked-out `fix/security-hardening`, and the full verified patch stack):

### Primary Target Modules (`14/14` `native_pc_safe=True`)
- `qubes-core-admin`:
  - `qubes/ext/admin.py` (`404` LOC): `native_pc_safe=True`, `findings=0`
  - `qubes/vm/mix/net.py` (`1,040` LOC): `native_pc_safe=True`, `findings=0`
  - `qubes/firewall.py` (`679` LOC): `native_pc_safe=True`, `findings=0`
  - `qubes/vm/dispvm.py` (`1,220` LOC): `native_pc_safe=True`, `findings=0`
  - `qubes/vm/qubesvm.py` (`3,399` LOC): `native_pc_safe=True`, `findings=0`
  - `qubes/qmemman/__init__.py` (`19` LOC), `algo.py` (`293` LOC), `client.py` (`49` LOC), `domainstate.py` (`48` LOC), `systemstate.py` (`559` LOC): all `native_pc_safe=True`, `findings=0`
- `qubes-core-admin-client`:
  - `qubesadmin/backup/dispvm.py` (`605` LOC): `native_pc_safe=True`, `findings=0`
  - `qubesadmin/backup/restore.py` (`2,264` LOC): `native_pc_safe=True`, `0` `ctypes`/`cffi`, `0` `eval`/`exec`/`compile`, `0` `pickle`/`marshal`, `2` static `subprocess_shell_true` sites (proven unreachable by untrusted bytes below)
- `qubes-desktop-linux-common`:
  - `qubesappmenus/__init__.py` (`897` LOC): `native_pc_safe=True`, `findings=0`
- `qubes-core-agent-linux`:
  - `qubes-rpc/qubes.StartApp` (`56` LOC): `native_pc_safe=True`, `findings=0`

### Exact Line-by-Line Proof of Every Flagged Site & Script Gate

1. **`qubesadmin/backup/restore.py` lines `833` and `858` (`subprocess_shell_true`):**
   - Line `833` (`get_supported_hmac_algo`):
     ```python
     with subprocess.Popen(
             'openssl list-message-digest-algorithms || '
             'openssl list -digest-algorithms',
             shell=True, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL) as proc:
     ```
   - Line `858` (`get_supported_crypto_algo`):
     ```python
     with subprocess.Popen(
             'openssl list-cipher-algorithms || '
             'openssl list -cipher-algorithms',
             shell=True, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL) as proc:
     ```
   - **AST Proof (`Test01_StaticASTMemorySafetyProof`):** Python `ast.parse()` confirms `call.args[0]` at both sites is an `ast.Constant` compile-time string literal with **zero** variable interpolation (`hmac_algorithm` / `crypto_algorithm` are `yield`ed before `Popen` and never substituted into the command). Every other `subprocess` call in `restore.py` and `dispvm.py` uses explicit `list[str]` `argv` arrays with `shell=False`.
2. **Companion `qubes/api/admin.py` line `34` (`from ctypes import CDLL, c_bool`):**
   - Used solely at lines `2729–2743` in `vm_notes_set()` after `len(untrusted_payload) <= 256000` and `untrusted_payload.decode("utf8")`:
     ```python
     lib = CDLL("libqubes-pure.so.0")
     safe_for_display = lib.qubes_pure_code_point_safe_for_display
     safe_for_display.restype = c_bool
     ... if safe_for_display(ord(c)) ...
     ```
   - Passes a pure scalar integer Unicode codepoint (`0..0x10FFFF`) by value and reads a boolean return value (`c_bool`). Zero pointers are constructed or written.
3. **Companion `qubes-rpc/qubes.ConnectTCP` (`11-LOW`, 12-line dom0 bash script):**
   - Denied by default for all qubes (`qubes-rpc-policy/90-default.policy:22`: `qubes.ConnectTCP * @anyvm @anyvm deny`).
   - Across any opt-in qrexec policy rule, `$1` is the qrexec service argument (`qubes.ConnectTCP+<arg>`), which `qrexec-daemon` / `qrexec-policy` restricts strictly to `RPCNAME_ALLOWED_CHARSET = [A-Za-z0-9+._-]` (`qubes-core-qrexec/qrexec/__init__.py:50-52`), blocking `[`, `]`, `$`, `(`, `)`, `` ` ``, `;`, whitespace, and `\x00` before `/etc/qubes-rpc/qubes.ConnectTCP` is ever spawned. Post-fix adds `[[ "$PORT" =~ ^[1-9][0-9]{0,4}$ ]]` before `-ge`/`-le`, rejecting octal (`022`), hex (`0x16`), and `1+1`.

---

## 2. Executable Boundary & Pre/Post-Fix Invariance Suite (`Task 2`)

`tests/test_pc_core_admin_suite.py` and `tests/run_test.py` implement `BoundarySafetyGuard` (intercepting `os.system`, `os.popen`, and `subprocess.Popen` to fail immediately if any sentinel token ever reaches a shell, plus verifying filesystem non-existence of canary paths) and feed the full adversarial boundary corpus into **both** standalone pre/post-fix models (`Test02`–`Test06`) and **real extracted upstream `origin/release4.3` & `origin/main` repositories before and after applying the verified patches** (`Test07`):

- **Pointer / Integer Poison:** `0x5a5a5a5a5a5a5a50`
- **Shell Injection Probes:** `$(touch /tmp/pwn)`, `$(touch <lane_tempdir>/canary)`, `` `id` ``
- **Embedded NUL Byte:** `prefix\x00suffix`, `1024\x00`
- **400-Digit & 310-Digit `qmemman` Numbers:** `"9" * 400`, `"9" * 310`, Unicode `"\u00b2\u00b3"`
- **Appicons Traversal & Pillow Re-Tint:** `../../outside.desktop` (`../../outside.png`), `../../test-other/apps.icons/other.desktop`
- **Paranoid Restore & Duplicate-IP Payloads:** `backup-restore-mgmt`, `backup-restore-in-progress`, `created-by-dom0`, `guivm-dom0`, `audiovm-dom0`, `anon-gateway`, `whonix-updatevm`, duplicate `10.137.0.210`, `net.fake-ip = "10.0.0.1 accept; } #"`
- **DispVM Firewall & `expire=` Rules:** named/unnamed `DispVM` `0 drop` persistence across `qubes.xml` reload, past (`now - 30s`) and future (`now + 30s`) `expire=` timestamps on `domain-load` & `Firewall.clone()`, malformed `expire=` strings
- **60-Character Flatpak ID for `qubes.StartApp`:** `io.github.ungoogled_software.ungoogled_chromium.browser.app1` (`len == 60`) with `bytes`-returning `QubesDB`

### Summary of Test Results (`results.log`)
- **Static AST Scan (`Step 1a` + `Step 1b`):** `30` Python modules scanned across `origin/release4.3`, `origin/main`, and post-fix trees -> `rc=0`.
- **Full `pytest` Suite (`Step 2`, Standalone + Real Upstream Repos & Verified Patches):** **`13/13 PASSED` (`2.35s`, `rc=0`)**, child exit code `0` (`termsig=0`, `0` native crashes, `0` `PC` control, `0` shell executions) in both real pre-fix and real post-fix runs.
- **Standalone-Only `unittest` Mode (`Step 3`, without `/srv/qubes-lab`):** **`OK` (`0.028s`, `rc=0`)**.
- **Read-Only Repository Hygiene (`Step 4`):** **`0` modified/untracked files** across all 6 inspected repositories under `/srv/qubes-lab/repos/`.

---

## 3. How to Reproduce

On `aws`:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 \
  reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py
```
