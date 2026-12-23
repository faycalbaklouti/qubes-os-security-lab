# Security Bug-Class Sweep — Q44-G-0044 (`qubes-core-qrexec/qrexec/policy/parser.py:1-889`)

Chunk reviewed: `qubes-core-qrexec/qrexec/policy/parser.py:1-889` (tree `r44`, class `G`, 889 lines, 43 functions).
Comparison tree: `r43` (`qubes-core-qrexec/qrexec/policy/parser.py:1-870`).
External context read for caller/boundary verification: `qrexec/__init__.py`, `qrexec/utils.py`, `qrexec/exc.py`, `qrexec/policy/parser.py:890-2429`, `qrexec/policy/parser_compat.py`, `qrexec/policy/admin.py`, `qrexec/policy/utils.py`, `qrexec/tools/qrexec_policy_daemon.py`, `qrexec/tools/qrexec_policy_exec.py`, `qubes-rpc-dom0/policy.RegisterArgument`, `daemon/qrexec-daemon.c`, `daemon/qrexec-daemon-common.c`, `qubes-core-admin/qubes/api/internal.py`, `qubes-core-admin/qubes/api/__init__.py`, `qubes-core-admin/qubes/ext/admin.py`, `qubes-core-admin/qubes/ext/relay.py`, `qubes-core-admin/qubes-rpc-policy/90-default.policy`, `qubes-core-admin/qubes-rpc/qubes.GetDate`.

## (a) C Memory & Integer Safety
- **Checked:** `parser.py:1-889` (imports at lines 35-70, all 43 functions).
- **Result:** Clean / not applicable. Pure Python module with no `ctypes`, `cffi`, `struct`, `mmap`, or native memory operations. Boundary C consumer `daemon/qrexec-daemon.c` was checked only as a caller/consumer of `AllowResolution.execute` output (`parse_policy_response` at `qrexec-daemon.c:882-997` and `qubes_read_all_to_malloc(..., 4096, ...)` at `qrexec-daemon.c:1088`); oversized RemoteVM `service=` responses fail closed with `RESPONSE_MALFORMED`.

## (b) Shared Memory & Double-Fetch / TOCTOU
- **Checked:**
  - `system_info` usage across `match_strings` (`:231-244`), `VMToken.match` (`:358-370`), `_BaseTarget.expand` (`:397-404`), `IntendedTarget.verify` (`:431-462`), `WildcardVM.expand` (`:483-490`), `AnyVM.expand` (`:532-540`), `TypeVM.match/expand` (`:558-575`), `TagVM.match/expand` (`:582-599`), `DispVM.get_dispvm_template` (`:621-636`), `DispVMTemplate.match/expand/verify` (`:643-683`), `DispVMTag.match/expand` (`:690-719`), and `AllowResolution.execute` (`:795-889`).
  - `filter_filepaths` (`:75-106`) interaction with `PolicyAdmin._common_replace` (`admin.py:239-248`) and `AbstractFileSystemLoader.load_policy_dirs` (`parser.py:2111-2126`).
- **Result:**
  - `system_info` is fetched once per policy evaluation request (`qrexec_policy_exec.py:367`) as a JSON snapshot from dom0 `qubesd` (`internal.GetSystemInfo`). No guest-writable shared memory is read.
  - `AllowResolution.execute` pins resolved non-dom0 targets by `target_uuid` (`:828`, `:866`, `:880`), preventing VM-rename races after approval, EXCEPT in the RemoteVM `service=` string (`:862`), which passes `request.target` (untrusted name) rather than the resolved target name (see `LEAD Q44-G-0044-04`).
  - `filter_filepaths` (`:75-106`) checks `path.is_file()` and `FILENAME_ALLOWED_CHARSET` (`[0-9a-z_.-]`). Because `PolicyAdmin._common_replace` (`admin.py:239`) creates temporary `!filename.policy` files inside `/etc/qubes/policy.d/`, a concurrent policy load or interrupted save causes `filter_filepaths` to raise `AccessDenied` (fails closed, blocking all calls; dom0/admin-only robustness bug already tracked in `ADV:16`).

## (c) Path, Filename & Filesystem Safety
- **Checked:** `FILENAME_ALLOWED_CHARSET` (`:72`), `filter_filepaths` (`:75-106`), `parse_service_and_argument` (`:109-129`), `get_invalid_characters` (`:132-141`), `validate_service_and_argument` (`:144-211`).
- **Result:** Clean for cross-boundary security.
  - `filter_filepaths` inspects only `path.name` from `dirpath.iterdir()`, skips dotfiles (`not path.name.startswith(".")`, excluding `.` and `..`), requires `.policy` suffix, and enforces strict ASCII allow-list `[0-9a-z_.-]`, failing closed with `AccessDenied` on any invalid filename. Symlinks to files are followed intentionally (`doc/multifile-policy.markdown:91`) in root/qubes-owned dom0 policy directories.
  - `parse_service_and_argument` takes `PurePath.name` and splits on first `+`; it performs no filesystem operations.
  - `get_invalid_characters` and `validate_service_and_argument` enforce `RPCNAME_ALLOWED_CHARSET` (`[A-Za-z0-9+-._]`) strictly on policy tokens; no filesystem paths are constructed from service/argument values in this chunk.

## (d) Protocol Framing & Escaping
- **Checked:**
  - `AllowResolution.execute` (`:795-889`) constructing newline-delimited `key=value` responses consumed by `qrexec-daemon.c:parse_policy_response` (`qrexec-daemon.c:882-997`) and `qrexec_policy_exec.py:get_result` (`:310-316`).
  - RemoteVM `service=` framing at `parser.py:862-863` (`f"{transport_rpc}+{request.target}+{request.service}{request.argument}"`).
  - Input sanitization upstream at `qrexec-daemon.c:861-880,1470-1565` (`sanitize_name(..., "+")` for service, `sanitize_name(..., "@:")` for target/requested_source) and `qrexec_policy_daemon.py:239-240` (`sanitize_domain_name(..., True)`).
- **Result:**
  - No newline (`\n`), carriage-return, NUL, or `=` injection is possible from untrusted guests into `AllowResolution.execute`'s `key=value` output because `qrexec-daemon.c:sanitize_name` restricts guest strings to `[A-Za-z0-9_.\-@:+]`, and `Rule.from_line` splits policy fields on all whitespace.
  - In `AllowResolution.execute:862-863`, `request.target` is interpolated directly into the `+`-delimited RemoteVM `service=` string without using the resolved target (`self.target`). While `+` is stripped from `target_domain` by `qrexec-daemon.c:sanitize_name(..., "@:")` (preventing `+` field-count injection), attacker-chosen values such as another RemoteVM name, `@default`, `@dispvm:...`, or `uuid:...` are still sent verbatim as the destination VM parameter to `transport_rpc` (see `LEAD Q44-G-0044-04`).

## (e) Command & Option Injection (Shell/C/Python)
- **Checked:** All 43 functions in `parser.py:1-889`, plus handoff from `AllowResolution.execute` (`:795-889`) to `qrexec-daemon.c:handle_execute_service_child` (`qrexec-daemon.c:1182-1277`).
- **Result:** Clean. No `subprocess`, `os.system`, `eval`, `exec`, `pickle`, or shell invocation exists in `parser.py:1-889`. All guest-controlled values passed to `qrexec-daemon.c` (`requested_target`, `service`, `policy_source`) are constrained to `[A-Za-z0-9_.\-@:+]`, and `IntendedTarget.verify` maps any unknown `-`-prefixed target name to `@default` (valid Qubes VM names start with an ASCII letter).

## (f) Policy, Authorization & State Machine
- **Checked:** Every token parser, matcher, expander, verifier, and resolution executor in `parser.py:214-889`:
  - `match_strings` (`:231-244`), `is_dom0` (`:247-252`), `VMToken.__new__/__init__/match` (`:277-370`)
  - `_BaseTarget.expand` (`:397-404`), `Redirect.__new__` (`:414-425`), `IntendedTarget.verify` (`:431-462`)
  - `WildcardVM` (`:474-490`), `AdminVM` (`:498-516`), `AnyVM` (`:523-540`), `DefaultVM` (`:547-551`), `TypeVM` (`:558-575`), `TagVM` (`:582-599`)
  - `DispVM` (`:606-636`), `DispVMTemplate` (`:643-683`), `DispVMTag` (`:690-719`)
  - `AbstractResolution` (`:735-759`), `AllowResolution` (`:765-889`)
- **Findings (8 leads across 7 functions):**
  1. **`IntendedTarget.verify` (`:431-462`) — NEW (`LEAD Q44-G-0044-01`):** Rewriting nonexistent target names/UUIDs to `DefaultVM("@default")` while keeping existing domains as `IntendedTarget(name)` creates a default-configuration cross-qube existence oracle against `@default allow` rules: `qubes.Notifications * @anyvm @default allow target=dom0` (`90-default.policy:68`, reachable from every qube including Whonix `@tag:anon-vm`) and `qubes.UpdatesProxy * @type:TemplateVM @default allow target=sys-net` / `@tag:whonix-updatevm` (`90-default.policy:74,78`, reachable from every TemplateVM), plus any opt-in `@default allow target=` rule (e.g., `qubes.Gpg2`, `qubes.ConnectTCP`).
  2. **`DispVMTemplate.verify` (`:674-683`) — NEW (`LEAD Q44-G-0044-02`):** Raising `AccessDenied` eagerly during `Request.__init__` before policy evaluation when `self.value` is missing or has `template_for_dispvms == False` creates a default-configuration cross-qube oracle disclosing every disposable template name/UUID and its `template_for_dispvms` flag to any non-`anon-vm` qube via `qubes.GetDate * @anyvm @anyvm allow target=dom0` (`90-default.policy:35`).
  3. **`TypeVM.match` (`:558-566`) & `TagVM.match` (`:582-590`) — NEW (`LEAD Q44-G-0044-03`):** Neither maps `"@adminvm"` to `"dom0"` before indexing `system_info["domains"]`, so `@type:AdminVM deny` and `@tag:<dom0-tag> deny` match `"dom0"` and `"uuid:00000000-0000-0000-0000-000000000000"` but return `False` for `"@adminvm"`, letting a guest targeting `"@adminvm"` fall through to a later `* allow`/`ask` rule that executes in `dom0`. (Note: `tests/policy/parser.py:614-615` explicitly asserts `False` for these two pairs; custom policy precondition.)
  4. **`AllowResolution.execute` (`:862`) — Known (`LEAD Q44-G-0044-04`, `QubesOS/qubes-core-qrexec#263`, `ADV:20`):** RemoteVM transport service uses caller-controlled `request.target` instead of resolved target (`uuid_to_name(domains, self.target)`), allowing a compromised caller to reach a different RemoteVM behind the same relay after an `ask` prompt or `allow target=` redirect.
  5. **`AllowResolution.execute` (`:809-819`) — Known (`LEAD Q44-G-0044-05`, `ADV:20`, impact expanded):** `is_dom0(target)` branch omits `policy_source={request.source}` when `request.requested_source` is set, so `qrexec-daemon.c` runs the dom0 RPC with `QREXEC_REMOTE_DOMAIN = relayvm`. Under default `90-default.policy` (`qubes.FeaturesRequest`, `qubes.NotifyTools`, `qubes.NotifyUpdates`, `qubes.SyncAppMenus` all `@anyvm dom0 allow`) and `90-default-gui-daemon.policy` (`qubes.WindowIconUpdater`), a compromised RemoteVM whose honest relay forwards calls to dom0 can corrupt the relay's own dom0 state; conversely a denied relay can invoke a dom0 service allowed to its RemoteVM and have dom0 execute it as `relayvm`.
  6. **`DispVMTemplate.match` (`:657-661`) — Known (`LEAD Q44-G-0044-06`, `ADV:20`):** Calls `match_strings(system_info["domains"], self, other_template)` without `[8:]`, so `@dispvm:uuid:<uuid> deny` fails to match `@dispvm` requests whose `default_dispvm` has that UUID, bypassing the deny rule to a fallback `@dispvm`/`@anyvm` allow rule.
  7. **`DispVMTemplate.match` (`:639,662`) & `DispVMTag.match` (`:686,702`) — Known (`LEAD Q44-G-0044-07`, `ADV:20`, `#11017`):** Both inherit `Source` so `@dispvm:<tpl>` and `@dispvm:@tag:<tag>` are accepted in the source column by parser and linter, but `Rule.is_match_but_target` passes plain-string `request.source` (`"disp1234"`), so `isinstance(other, DispVMTemplate)` is always `False`, causing source `deny` rules to silently fail open.
  8. **`AllowResolution.execute` (`:802-803`) — Known (`LEAD Q44-G-0044-08`, `ADV:16`):** Raw string equality `if request.source == target:` fails to normalize `uuid:<self-uuid>` (and runs before RemoteVM rewrites `target` to `relayvm_name`), allowing loopback qrexec calls to self (intra-VM unless loopback wedges `qrexec-daemon`).

## (g) Network & Firewall
- **Checked:** `parser.py:1-889`.
- **Result:** Not applicable. Policy parser operates solely on dom0 qrexec policy rules and `system_info`; no network interfaces, routing, or nftables/iptables rules.

## (h) Error Paths & Resource Exhaustion
- **Checked:**
  - `get_invalid_characters` (`:132-141`): O(|s|) over bounded ASCII charset (recomputes `allowed.difference(disallowed)` per char, constant 66-char set). No regex or catastrophic backtracking.
  - `VMToken.__new__` (`:277-329`): constant-size scans over `exacts` (4 entries) and `prefixes` (4 entries); fails closed with `PolicySyntaxError`.
  - Unchecked `dict` lookups on `system_info["domains"]`:
    - `DispVMTemplate.expand` (`:670`): `info[self.value]` raises unhandled `KeyError` if a dom0 policy rule names a deleted template during `ask` target collection (fails closed; dom0-author-only robustness bug tracked in `ADV:50`).
    - `DispVM.get_dispvm_template` (`:621-636`) & `DispVMTag.match` (`:707`): does not re-verify `default_dispvm` exists or has `template_for_dispvms=True` (enforced by `qubesd` dependency checks and `admin.vm.CreateDisposable`; robustness edge case tracked in `ADV:50`).
    - `AllowResolution.from_ask_resolution` (`:780-793`) & `AllowResolution.execute` (`:823,838,858`): an admin rule `ask target=@dispvm` leaves bare `"@dispvm"` unresolved and raises `KeyError` at `:838` (fails closed; dom0-author-only robustness bug).
  - `filter_filepaths` (`:100-102`): leftover `!*.policy` temp file from interrupted `PolicyAdmin._common_replace` raises `AccessDenied` blocking all policy loads (fails closed; dom0/admin-only robustness bug tracked in `ADV:16`).

## (i) Historical QSB & Duplicate Check
- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/` + `/srv/lanes/qubeswave/ref/tracker/`:**
  - **QSB-038 (2018)** (`$` shell parameter expansion in qrexec service/target names): checked `RPCNAME_ALLOWED_CHARSET` (`qrexec/__init__.py:48`), `FILENAME_ALLOWED_CHARSET` (`parser.py:72`), `get_invalid_characters` (`:132`), and `qrexec-daemon.c:sanitize_name` — `$` is excluded from all allow-lists; no regression or sibling variant in `parser.py:1-889`.
  - **QSB-087 (2022)** (unsanitized data injected into logs): `IntendedTarget.verify` (`:454`) logs `repr(str(self))` (`%r`) and `qrexec-daemon.c` sanitizes `target_domain` to `[A-Za-z0-9_.\-@:]` before sending to `policy.sock`; no control-char log injection from guests in `parser.py:1-889`.
  - **QSB-089 (2023)** (C memory corruption in service request handling): C daemon issue outside this Python chunk.
  - **QSB-099 (2024)** (`policy.RegisterArgument` policy leak): explicitly confirms in Qubes OS threat model that disclosing other **qube names** to an untrusted qube is a confidentiality concern (relevant to our new leads `Q44-G-0044-01` and `Q44-G-0044-02`).
  - **Prior tracker advisories / submissions checked:**
    - `ADV:16-LOW-qrexec-policy-and-daemon-robustness` -> covers `filter_filepaths` `!*.policy` temp file DoS and `AllowResolution.execute:802` UUID loopback bypass (`LEAD Q44-G-0044-08`).
    - `ADV:20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm` & `QubesOS/qubes-core-qrexec#263` & `QubesOS/qubes-issues#11017` -> cover RemoteVM `request.target` substitution (`LEAD Q44-G-0044-04`), RemoteVM `is_dom0` missing `policy_source=` (`LEAD Q44-G-0044-05`, where we additionally note the default-policy `@anyvm dom0 allow` relay-corruption boundary break), `DispVMTemplate.match` missing `[8:]` (`LEAD Q44-G-0044-06`), and `@dispvm:`/`@dispvm:@tag:` source rules never matching (`LEAD Q44-G-0044-07`).
    - `ADV:50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide` -> covers `DispVMTemplate.expand` `KeyError` on deleted template and `DispVM.get_dispvm_template` missing `template_for_dispvms` check.
    - **Not present in any QSB, `history.tsv`, or `ref/tracker/`:** `LEAD Q44-G-0044-01` (`IntendedTarget.verify` `@default` domain/UUID existence oracle on default `qubes.Notifications` / `qubes.UpdatesProxy`), `LEAD Q44-G-0044-02` (`DispVMTemplate.verify` disposable-template existence/`template_for_dispvms` oracle on default `qubes.GetDate`), and `LEAD Q44-G-0044-03` (`TypeVM.match` / `TagVM.match` failing to match `@adminvm`).
