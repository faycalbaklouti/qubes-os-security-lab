# Bug-Class Audit Checklist: Q43-D-0051

Target: `qubes-core-admin/qubes-rpc-policy/generate-admin-policy:1-85` (`r43`, 85 lines, 3 functions: `<module-top>`, `write_default_policy`, `main`).
Packaging/reachability verified: invoked only at package build time by `qubes-core-admin/Makefile:213-225` (called from `qubes-core-admin/rpm_spec/core-dom0.spec.in:142`) to generate `/etc/qubes/policy.d/90-admin-default.policy`; `generate-admin-policy` itself is not installed by `Makefile`, `setup.py`, or `rpm_spec/core-dom0.spec.in`.

## a. C memory & integer safety
- Checked `generate-admin-policy:1-85`.
- Result: Clean / not applicable. Pure Python 3 script with no C code, native extensions, `ctypes`, `struct`, or manual buffer/integer sizing.

## b. Shared memory & double-fetch
- Checked `generate-admin-policy:1-85` and callee `qubes/api/__init__.py:194-208` (`AbstractQubesAPI.list_methods`).
- Result: Clean / not applicable. No vchan, Xen grant rings, X11 SHM, QubesDB, or XenStore reads; `list_methods()` inspects static Python class attributes in-process during build.

## c. Path, filename & filesystem safety
- Checked `generate-admin-policy:30-38` (CLI defaults), `:66` (`os.path.join(args.include_base, file_to_include)`), `:73` (`open(os.path.join(args.dest), 'w')`), `:74` (`open(args.header)`), and `Makefile:213-225`.
- Result: Clean. Paths come solely from hardcoded `Makefile:213-225` arguments writing into `$RPM_BUILD_ROOT` during RPM packaging; no untrusted input, temp-file races, or symlink traversal. Note: `:73` uses redundant single-argument `os.path.join(args.dest)` and non-atomic open/truncate, which is safe in build-only `$RPM_BUILD_ROOT` usage.

## d. Protocol framing & escaping
- Checked `generate-admin-policy:55-66` (`'admin-{scope}-{rwx}'.format(...)`, `'!include-service {} * {}\n'.format(apiname, ...)`), `:74-75` (`90-admin-default.policy.header` copy), and consumer `qubes-core-qrexec/qrexec/policy/parser.py:1974-1992` (`handle_include_service` -> `validate_service_and_argument`).
- Result: Clean. `apiname` comes only from static `@qubes.api.method(...)` decorators in `qubes/api/admin.py` and in-tree `setup.py` entry points (`qubes.vm`, `qubes.devices`), with no attacker-controlled bytes or newline/delimiter injection.

## e. Command & option injection (Shell/C/Python)
- Checked `generate-admin-policy:1-85` and `Makefile:213-225`.
- Result: Clean. No subprocess execution, shell invocation, `eval`/`exec`, or untrusted environment handling; imports only `argparse`, `os`, `sys`, and `qubes.api.admin` (`:21-26`).

## f. Policy, authorization & state machine
- Checked `generate-admin-policy:46-66` (`write_default_policy`), `:69-81` (`main`), `Makefile:213-225`, `qubes-rpc-policy/90-admin-default.policy.header:1-38`, `qubes-rpc-policy/admin-{local,global}-{ro,rwx}`, `qubes-rpc-policy/91-admin-default-deny.policy`, and all 88 `r43` (and 89 `r44`) `@qubes.api.method` decorators in `qubes/api/admin.py`.
- Result: Clean.
  - Every `QubesAdminAPI` method in `r43` (88 methods) and `r44` (89 methods) defines `scope` in `('local', 'global')` and explicit `True` values for `read`, `write`, and/or `execute` (0 classifier anomalies).
  - `write_default_policy:55-59` routes any method with truthy `write` or `execute` to `admin-{scope}-rwx` and read-only methods to `admin-{scope}-ro`.
  - All four shipped `include/admin-{local,global}-{ro,rwx}` files contain no `allow` rules by default, so default Qubes OS 4.3 policy remains fail-closed for all untrusted qubes.
  - Non-security observations:
    1. `admin.vm.Console` is listed in `90-admin-default.policy.header:19` and also emitted by `QubesAdminAPI.vm_console` (`qubes/api/admin.py:650`) because `Makefile:216-225` omits it from `--exclude`; both lines emit identical `!include-service admin.vm.Console * include/admin-local-rwx` (idempotent in qrexec policy evaluation).
    2. `write_default_policy:48-53` relies on `assert` (which `python3 -O` strips) and checks key presence rather than truthiness at `:50`; neither triggers in `r43` or `r44` because `Makefile:213` executes `#!/usr/bin/python3` without `-O`, all classifiers are explicit `True`, and `r44` commit `0843cf91` added `ValueError`/`bool` validation in `qubes.api.method()`.

## g. Network & firewall
- Checked `generate-admin-policy:1-85`.
- Result: Clean / not applicable. No network interfaces, nftables/iptables rules, conntrack, routing, DNS, or proxy logic.

## h. Error paths & resource exhaustion
- Checked `generate-admin-policy:48-53`, `:73-81`.
- Result: Clean. Invalid classifiers raise `AssertionError` and fail the package build rather than emitting partial/permissive rules; `with open(...)` context managers at `:73-74` close file descriptors cleanly on exception; loop at `:76` is bounded by static `QubesAdminAPI` methods (88 in `r43`) and unreachable from any guest.

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/tracker/`, and `r43` vs `r44` diff.
- Result: Clean.
  - No historical QSB or open/merged defect targets `generate-admin-policy`.
  - `ADV:89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes` and `AUDIT:dom0-core-and-xen-notes-2026-12-13` mention `generate-admin-policy` only as architectural context for how `scope="global", read=True` methods route to `include/admin-global-ro`; that opt-in info leak stems from missing per-qube filters in `qubes/api/admin.py` / `qubes/ext/admin.py` (outside this chunk).
  - The entire `r43` vs `r44` diff of `generate-admin-policy` is the 8-line local parameter rename `clasifiers` -> `classifiers` (lines 46-58, from `r44` commit `0843cf91` / PR #1040), with no behavioral change.
  - Cross-repo `qubesidx.py similar` and `qubesidx.py query` hits (`qubes-core-qrexec/qrexec/policy/parser.py`, `admin.py`, `parser_compat.py`, `qubes_policy_editor.py`, `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py`) show no matching defect pattern in this chunk.
