# Bug-Class Sweep Checklist — Chunk Q43-D-0025

- **Chunk:** `Q43-D-0025` (`r43`, class `R43D`)
- **File & Range:** `qubes-core-qrexec/qrexec/policy/parser.py:1-870` (870 lines, 43 functions)
- **Scope:** Second whole-chunk sweep by bug class across every function and helper block in lines 1-870, with callers and downstream consumers traced in `parser.py:871-2385`, `qrexec/policy/{admin,parser_compat,utils}.py`, `qrexec/tools/{qrexec_policy_daemon,qrexec_policy_exec}.py`, `qrexec/utils.py`, `daemon/qrexec-daemon.c`, `daemon/qrexec-daemon-common.c`, and `qubes-core-admin/qubes/{api/internal,ext/admin,vm/remotevm,vm/adminvm}.py`.

---

## (a) C Memory & Integer Safety
- **Checked:** `qubes-core-qrexec/qrexec/policy/parser.py:1-870` (pure Python; confirmed zero `ctypes`, `cffi`, `struct`, `memoryview`, or C-extension memory operations).
- **Boundary handoff to C checked:** `AllowResolution.execute` (`parser.py:779-870`) emits a newline-delimited ASCII response read by `daemon/qrexec-daemon.c:parse_policy_response` (`:881-997`) via `qubes_read_all_to_malloc(..., 64, 4096, ...)` (`:1088, 1147`). `parse_policy_response` rejects NUL bytes (`:903`), duplicates, and malformed lines cleanly; responses exceeding 4096 bytes (e.g., RemoteVM `service=` with a ~4 KB argument) fail closed as `RESPONSE_MALFORMED`.
- **Result:** Clean (no C memory/integer defects in chunk).

## (b) Shared Memory & Double-Fetch / TOCTOU
- **Checked:** No Xen grant rings, vchan rings, X11 SHM, or shared memory reads exist in `parser.py:1-870`.
- **State snapshot & filesystem race check:**
  - `system_info` is fetched once per request (`qrexec_policy_exec.py:361` or `qrexec_policy_daemon.py:246`) and threaded consistently into `IntendedTarget.verify`, `match`, `expand`, `get_dispvm_template`, and `AllowResolution.execute` (no mid-evaluation double-fetch from `qubesd`).
  - `filter_filepaths` (`parser.py:67-98`) scans policy directories via `dirpath.iterdir()` and `path.is_file()` without holding `PolicyAdmin._lock()` (`admin.py:131`). When `PolicyAdmin._common_replace` (`admin.py:210-219`) writes temporary file `!<name>.policy` into `/etc/qubes/policy.d`, `PolicyWatcher` (`policy/utils.py:113`) marks the cache outdated and a concurrent reload raises `AccessDenied("invalid filename: ...")` in `filter_filepaths:94`, denying calls fail-closed. The root defect is `RENAME_PREFIX = "!"` in `admin.py` (outside this chunk; tracked in `ADV:16`), while `filter_filepaths` itself correctly enforces the documented strict filename allowlist.
- **Result:** Clean in chunk (noting the external `admin.py` `RENAME_PREFIX = "!"` interaction).

## (c) Path, Filename & Filesystem Safety
- **Checked:**
  - `FILENAME_ALLOWED_CHARSET` (`parser.py:64`) and `filter_filepaths` (`parser.py:67-98`): restricts filenames to `[0-9a-z_.-]`, requires `.policy` suffix, ignores dotfiles (`not path.name.startswith(".")`), validates all candidate filenames before returning any (all-or-nothing), and sorts deterministically (`filepaths.sort()`). Symlinks are followed by `path.is_file()` (documented in `doc/multifile-policy.markdown`); policy directories are dom0-owned.
  - `parse_service_and_argument` (`parser.py:101-121`): uses `rpcname.name` for `PurePath` inputs, stripping directory components before splitting on `+`.
  - `get_invalid_characters` (`parser.py:124-133`) and `validate_service_and_argument` (`parser.py:136-203`): exact ASCII frozenset membership (`RPCNAME_ALLOWED_CHARSET`), no regex, no Unicode normalization confusion, no filesystem paths constructed from service or argument in this chunk.
- **Result:** Clean.

## (d) Protocol Framing & Escaping
- **Checked:**
  - `AllowResolution.execute` (`parser.py:779-870`): constructs `\n`-joined `key=value` lines (`user`, `result`, `target`, `target_uuid`, `autostart`, `requested_target`, `service`, `policy_source`) parsed by `daemon/qrexec-daemon.c:parse_policy_response`.
  - Traced every interpolated value:
    - `self.user`: parsed by `Rule.from_line` via `line.split()` from dom0 policy files (no whitespace/newlines).
    - `self.autostart`: asserted `bool` (`:762, 783`) -> `"True"` / `"False"`.
    - `request.target` / `self.target`: sanitized in `qrexec-daemon.c:1480,1515,1562` to `[A-Za-z0-9._-@:]` (no `\n`, `\r`, `\0`, `=`, `+`, or space) and validated in `IntendedTarget` / `targets_for_ask`.
    - `request.source` / `request.requested_source`: dom0 domain name or verified key in `system_info["domains"]`.
    - `request.service` / `request.argument`: sanitized by `qrexec-daemon.c:1446` to `[A-Za-z0-9._-+]`.
    - `transport_rpc`: dom0 `RemoteVM.transport_rpc` property.
  - `IntendedTarget.verify` (`parser.py:442-445`): logs untrusted target via `%r` (escaped repr, already sanitized by `qrexec-daemon.c`).
  - **Protocol framing note:** In `AllowResolution.execute:855`, `service={transport_rpc}+{request.target}+{request.service}{request.argument}` expands the service string length; if total response exceeds 4096 bytes (`qrexec-daemon.c:1088`), `qrexec-daemon` rejects the call fail-closed.
  - **Semantic framing defect found:** Line 855 interpolates untrusted `request.target` instead of resolved `self.target` (LEAD `Q43-D-0025-01`), lines 793-805 omit `policy_source=` on dom0 targets (LEAD `Q43-D-0025-02`), and lines 820/858/869 emit raw `uuid:<uuid>` for `policy_source=` when `requested_source` is given as UUID (LEAD `Q43-D-0025-09`).
- **Result:** No line-splitting/CR/LF/NUL injection; semantic protocol field defects recorded under Leads 01, 02, and 09.

## (e) Command & Option Injection (Shell / C / Python)
- **Checked:** No shell commands, `subprocess`, `os.system`, `eval`, `exec`, or dynamic imports in `parser.py:1-870`.
- **Downstream handoff checked:** `qrexec-daemon.c:1246,1264` formats `QUBESRPC` strings using `AllowResolution.execute` outputs (`user`, `target_service_name`, `source_domain`, `target_domain`), and `do_exec` (`:1170`) uses `exec_qubes_rpc2` directly without a shell; all fields are restricted to `[A-Za-z0-9._-@:+]` with no whitespace or metacharacters.
- **Result:** Clean.

## (f) Policy, Authorization & State Machine
- **Checked every token class, predicate, expansion, verification, and resolution method (`parser.py:213-870`):**
  1. `AllowResolution.execute:855` — **LEAD Q43-D-0025-01** (`high`, already reported `ADV:20` / PR `#263`): RemoteVM `service=` embeds untrusted `request.target` instead of resolved `self.target` (after `ask` or `allow target=` redirect, call reaches attacker-chosen RemoteVM behind the same relay).
  2. `AllowResolution.execute:793-805` — **LEAD Q43-D-0025-02** (`medium`, already reported `ADV:20`): `is_dom0(target)` branch omits `policy_source={request.source}` when `request.requested_source` is set, causing `qrexec-daemon.c:1226` to attribute RemoteVM calls to `relayvm` (`QREXEC_REMOTE_DOMAIN=<relayvm>`).
  3. `IntendedTarget.verify:441-449` — **LEAD Q43-D-0025-03** (`medium`, **new for Qubes OS core**; previously noted only in third-party `qubes-mcp` `ADV:04`): rewriting non-existent targets to `DefaultVM("@default")` while preserving existing targets (including halted/internal qubes and UUIDs) creates a default-config qube-existence oracle through `90-default.policy:68` (`qubes.Notifications * @anyvm @default allow target=dom0`), where misses silently return allow (exit 0, no notification) and hits return deny (exit 126).
  4. `TypeVM.match:554-555`, `TypeVM.expand:557-564`, `TagVM.match:578-579`, `TagVM.expand:581-588` — **LEAD Q43-D-0025-04** (`medium`, **new**): inconsistent `dom0` vs `@adminvm` matching. Matches `"dom0"` and dom0's UUID (contradicting `doc/qrexec-policy.rst:41-42` that `@tag:`/`@type:AdminVM` never match dom0) while NOT matching `"@adminvm"` (allowing a guest to bypass `@type:AdminVM deny` or `@tag:<dom0-tag> deny` before `* allow/ask` by calling `@adminvm`, and breaking `AdminVM.expand` vs `TypeVM.expand`/`TagVM.expand` cancellation in `collect_targets_for_ask`).
  5. `DispVMTemplate.match:644-648` — **LEAD Q43-D-0025-05** (`high`, already reported `ADV:20`): omits `[8:]` prefix slice when comparing `self` (`@dispvm:uuid:<uuid>`) against `other_template` (`@dispvm:<name>`) for a `DispVM` (`@dispvm`) request, causing `@dispvm:uuid:<uuid> deny` rules to fail open without prompt.
  6. `DispVMTemplate.match:649` & `DispVMTag.match:688` — **LEAD Q43-D-0025-06** (`high`, already reported `ADV:20` / `#11017`): both inherit from `Source` (`:626, :673`) and are accepted in the source column by parser/linter/docs, but check `isinstance(other, DispVMTemplate)` against string `request.source`, so source-column `@dispvm:<tpl>` and `@dispvm:@tag:<tag>` deny rules silently never match (fail open).
  7. `AdminVM.expand:487-488`, `WildcardVM.expand:472-479`, `AnyVM.expand:521-529`, `DispVM.expand:604-605` — **LEAD Q43-D-0025-07** (`medium`, already reported `ADV:20` / draft PR `#250`): yielding unnormalized `@adminvm` (vs `dom0`) and unresolved `@dispvm` (vs `@dispvm:<default_dvm>`) breaks deny-before-ask target subtraction in `collect_targets_for_ask:1874-1911`, offering explicitly denied `dom0` or default disposable templates in the ask prompt.
  8. `DispVM.get_dispvm_template:610-623` — **LEAD Q43-D-0025-08** (`low`, already reported `ADV:50`): returns `DispVMTemplate("@dispvm:" + template)` without verifying `template in _system_info` or `template_for_dispvms=True` (defense-in-depth gap; `qubesd` enforces both separately).
  9. `AllowResolution.execute:788,820,858,869` — **LEAD Q43-D-0025-09** (`low`, already reported `ADV:16` / F5 & `08-gemini-hostile-review-repaired4.md`): `request.source == target` string comparison is bypassed when `target` is `uuid:<source_uuid>` (self-loopback only), and `policy_source={request.source}` emits raw `uuid:<uuid>` when `requested_source` is supplied as a UUID.
- **Verified clean policy primitives:** `VMTokenMeta.__init__` (`:213-220`), `match_strings` (`:223-236`), `is_dom0` (`:239-244`), `VMToken.__new__`/`__init__`/`match` (`:268-361`), `Redirect.__new__` (`:405-414`), `AdminVM.verify`/`match` (`:490-505`), `AnyVM.match` (`:512-519`), `DefaultVM.expand`/`verify` (`:536-540`), `DispVM.match`/`verify` (`:595-608`), `DispVMTemplate.verify` (`:661-670`), `DispVMTag.expand` (`:701-706`), `AllowResolution.from_ask_resolution` (`:764-777`).
- **Result:** 9 leads documented in `FINDINGS.md`.

## (g) Network & Firewall
- **Checked:** `parser.py:1-870` contains no network, routing, interface (`vif+`), `nftables`/`iptables`, conntrack, DNS, or proxy rules.
- **Result:** Not applicable / Clean.

## (h) Error Paths & Resource Exhaustion
- **Checked:**
  - Unhandled `KeyError` paths:
    - `DispVMTemplate.expand:657` indexes `info[self.value]` without checking `self.value in info` (outside `collect_targets_for_ask`'s `try/except KeyError`), crashing ask evaluation fail-closed without notification whenever any matching policy rule names a deleted disposable template (LEAD `Q43-D-0025-08`, already reported `ADV:50` / `audit/phase1/qrexec.md` #4).
    - `DispVMTag.match:693` indexes `system_info["domains"][other.value]` without checking existence after `get_dispvm_template()` (LEAD `Q43-D-0025-08`, already reported `ADV:50`).
    - `AllowResolution.execute:809,823,848` index `request.system_info["domains"][...]` directly; reachable with missing keys only from unverified `Ask.evaluate` `target=` redirects (`parser.py:1286`, outside this chunk) or corrupt `system_info`, failing closed.
  - CPU / Memory exhaustion:
    - `get_invalid_characters` (`:124-133`): recomputes `allowed.difference(disallowed)` per character (`O(|s| * 66)`), bounded by `MAX_SERVICE_NAME_LEN` (64 KiB) from `policy.GetFiles` — ~15 ms worst case, no unbounded memory/FD leak.
    - `VMToken.__new__` (`:268-320`): loops over 5 exact entries and 4 prefix entries — constant time, no regex/ReDoS.
    - `WildcardVM.expand`, `AnyVM.expand`, `TypeVM.expand`, `TagVM.expand`, `DispVMTag.expand`: single linear pass over `system_info["domains"]` (dom0-bounded).
  - Partial state updates: all functions in `parser.py:1-870` are stateless/pure (aside from import-time `VMTokenMeta` class registration), so exceptions leave no corrupted shared state or leaked FDs/locks.
- **Result:** Unhandled `KeyError` reliability paths recorded in LEAD `Q43-D-0025-08`; no resource exhaustion or partial-state defects.

## (i) Historical QSB & Duplicate Check
- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:**
  - **QSB-038** (2018, qube name handling / qrexec policy bypass): fixed in R4.0 via `sanitize_name` and `IntendedTarget` / `VMToken` redesign; checked that `VMToken.__new__` and `is_dom0` do not regress QSB-038.
  - **QSB-087** (2022, log injection) & **QSB-089** (2023, `qrexec-daemon` memory corruption): daemon/agent C fixes; checked `IntendedTarget.verify:442` uses `%r` on already-sanitized targets.
  - **QSB-099** (2024, `policy.RegisterArgument` policy leak): in `qubes-rpc-dom0/policy.RegisterArgument`, outside this chunk; checked `validate_service_and_argument` rejects `+` in service names cleanly.
  - **Prior advisories & open upstream PRs/issues in `history.tsv` & `ref/tracker/`:**
    - `ADV:20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm` & `QubesOS/qubes-core-qrexec#263` (open PR), `qubes-issues#10914`, `qubes-issues#11017`, `qubes-core-qrexec#250` (open draft PR): cover Leads 01, 02, 05, 06, 07 (all STILL unfixed in both `r43` and `r44`).
    - `ADV:50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide` & `audit/phase1/qrexec.md` #4: cover Lead 08 (still unfixed in `r43` and `r44`).
    - `ADV:16-LOW-qrexec-policy-and-daemon-robustness` / `02-gemini-4-carbon-c-boundary-review.md` F5 & `08-gemini-hostile-review-repaired4.md`: cover Lead 09 (still unfixed in `r43` and `r44`).
    - `ADV:04-LOW-qubes-mcp-qube-name-probes` (`alex-schose/qubes-mcp#4`): observed the `qubes.Notifications` probe on third-party `qubes-mcp` and noted it is default Qubes OS 4.3 behavior, but Lead 03 (`IntendedTarget.verify` + default `90-default.policy` qube-existence oracle) was never reported against Qubes OS core.
    - **Lead 04** (`TypeVM.match`/`expand` and `TagVM.match`/`expand` `dom0` vs `@adminvm` inconsistency & contradiction with `doc/qrexec-policy.rst:41-42`): **brand new** — zero prior hits in `history.tsv` or `ref/tracker/advisories`.
- **Result:** Complete duplicate mapping recorded for every lead in `FINDINGS.md`.
