# Bug-Class Sweep Checklist: Q44-S-0006

Chunk: `Q44-S-0006` (tree `r44`, class `S`, 676 lines, 14 functions):
- `qubes-core-qrexec/qrexec/tools/qrexec_legacy_convert.py:1-339` (9 functions)
- `qubes-core-qrexec/qrexec/tools/qrexec_policy_graph.py:1-244` (3 functions)
- `qubes-core-qrexec/qrexec/tools/qrexec_policy_restore.py:1-93` (2 functions)

All three files are standalone dom0 Python CLI utilities packaged in `/usr/bin/{qrexec-legacy-convert,qrexec-policy-graph,qrexec-policy-restore}` (`setup.py:12-45`, `rpm_spec/qubes-qrexec.spec.in:129,132,133`). None of them is invoked over qrexec RPC, vchan, QubesDB, XenStore, X11, or a guest-facing socket.

## a. C memory & integer safety
- **Checked:** All 3 files are pure Python (`qrexec_legacy_convert.py:1-339`, `qrexec_policy_graph.py:1-244`, `qrexec_policy_restore.py:1-93`); no C code, ctypes, FFI, struct packing, or manual memory/buffer arithmetic.
- **Found:** Clean (not applicable to pure Python CLI tools; no cross-boundary defect).

## b. Shared memory & double-fetch
- **Checked:** Searched for vchan, Xen grant rings, X11 SHM, QubesDB, XenStore, and concurrent file-read TOCTOU.
  - `qrexec_legacy_convert.py:279-304` does check-then-act on backup filenames (`exists()` then `shutil.copy`/`rename`) inside root-owned `/etc/qubes/policy.d` and `/etc/qubes-rpc/policy`.
  - `qrexec_policy_restore.py:66-82` does check-then-act (`exists()` then `mkdir()`/`open("w")`) inside `--dest` (default `/etc/qubes/policy.d`), though line 73 unconditionally raises `AttributeError` on nonexistent `parser.toposort`.
  - `qrexec_policy_graph.py:171` reads dom0 `internal.GetSystemInfo` over `/var/run/qubesd.internal.sock`.
- **Found:** Clean across Qubes trust boundaries (no guest-accessible shared memory, QubesDB, XenStore, or guest-writable directories are read or raced).

## c. Path, filename & filesystem safety
- **Checked:** All filesystem operations across the chunk:
  - `qrexec_legacy_convert.py:275-304,328-330`: writes only hardcoded filenames (`30-user.policy` and fixed `SERVICE_TO_FILE` values in `POLICYPATH`), renames files in root-owned `POLICYPATH_OLD`.
  - `qrexec_policy_graph.py:164-171,194`: opens admin-supplied CLI `--output`, `--system-info`, and `--policy-dir` (default `POLICYPATH`).
  - `qrexec_policy_restore.py:57-82`: creates `args.dest / "include"`, checks `is_dir()`/`is_symlink()` at line 68 (dom0-only bug: missing `return 1` after writing abort message at lines 69-70), then attempts `parser.toposort(args.path)` at line 73 (raises `AttributeError`, so lines 74-82 are unreachable; even if fixed, `args.dest / path` at line 74 lacks containment/symlink checks, which would only matter if an admin pointed the tool at an untrusted directory).
- **Found:** Clean across Qubes trust boundaries (no guest-controlled path reaches any file operation under Qubes OS defaults; dom0-only reliability bugs noted in `LEDGER.tsv`).

## d. Protocol framing & escaping
- **Checked:** All string formatting and output generation:
  - `qrexec_legacy_convert.py:277,291`: serializes parsed `parser.Rule` objects via `Rule.__str__` (`qrexec/policy/parser.py:1503-1510`) into dom0 `.policy` files.
  - `qrexec_policy_graph.py:103-134,195,238`: formats Graphviz DOT statements (`"{node}"`, `[label="{service} ..."]`) without DOT escaping. Checked all data sources: `system_info["domains"]` (dom0 `qubesd` `SystemInfoCache`), policy files in `/etc/qubes/policy.d` (root-owned; even optional `60-registered-arguments.policy` created by `policy.RegisterArgument` restricts arguments to `[A-Za-z0-9._+-]` at `qubes-rpc-dom0/policy.RegisterArgument:69,115`), and CLI `--source`/`--target`/`--service`.
  - `qrexec_policy_restore.py:60-82`: copies file text verbatim if `parser.toposort` existed.
- **Found:** Clean across Qubes trust boundaries (no untrusted guest data can inject DOT syntax, policy lines, or control characters under Qubes OS defaults).

## e. Command & option injection (Shell/C/Python)
- **Checked:** Grepped and manually inspected all 676 lines for `subprocess`, `os.system`, `os.popen`, `eval`, `exec`, shell invocations, or env-var consumption (`QREXEC_*`, `PATH`, `LD_*`).
- **Found:** Clean (zero external command executions, zero `eval`/`exec`, zero `QREXEC_*` environment variable reads in any of the three files).

## f. Policy, authorization & state machine
- **Checked:**
  - `qrexec_legacy_convert.py:89-154,166-190,193-335`: migrates legacy `/etc/qubes-rpc/policy` rules to `/etc/qubes/policy.d` when manually run in dom0, then verifies equivalence via `qrexec_policy_graph.main(..., --full-output)` at lines 199-204 and 307-316.
    - Dom0-only functional bugs observed (not cross-boundary security defects):
      1. `is_rule_compatible` (`qrexec_legacy_convert.py:115-120`) checks `str(self.rule.action) == "ask"` / `"allow"`, which fails when actions carry parameters (`target=...`, `default_target=...`) because `Ask.__str__`/`Allow.__str__` include parameters; those rules fall into `else: target = "@dispvm"` and get classified as compatible.
      2. `split_input_rules` (`qrexec_legacy_convert.py:181-190`) initializes `remaining_rules = []` but never appends unmatched rules in an `else` branch, dropping extra input rules per `(service, source)` pair (which the post-conversion state diff in `main` detects).
      3. `main` (`qrexec_legacy_convert.py:328-330`) revert loop calls `new_file.unlink()` on all `backups_made` entries, including `POLICYPATH_OLD` files already renamed away at line 303 (raising `FileNotFoundError`), and does not remove newly created `.policy` files that did not previously exist.
  - `qrexec_policy_graph.py:81-240`: read-only visualization of policy via `parser.FilePolicy` and `policy.evaluate`.
    - Dom0-only functional bugs observed:
      1. `main` (`qrexec_policy_graph.py:174`) excludes domains with `not key.startswith("uuid")` instead of `"uuid:"` (unlike line 183), silently omitting any dom0 qube legitimately named `uuid...`.
      2. `main` (`qrexec_policy_graph.py:213`) evaluates `service + (argument or "")` when `args.service` is set, raising `TypeError` if any policy rule has wildcard `service is None`.
      3. `handle_single_action` (`qrexec_policy_graph.py:103`) indexes `system_info["domains"][node]` without checking existence, raising `KeyError` if a rule references a nonexistent/deleted qube or `@default` with `--source`/`target=`.
- **Found:** Clean across Qubes trust boundaries (all authorization checks are enforced in dom0 `qrexec-policy-daemon`/`parser.py`, not by these local admin utilities; no untrusted qube can trigger or alter them).

## g. Network & firewall
- **Checked:** All 3 files for any networking, nftables/iptables, conntrack, DNS, proxy, or `vif+` interaction.
- **Found:** Clean (none of the files touch networking or firewall state; `qrexec_policy_graph.py:171` only queries local dom0 UNIX socket `/var/run/qubesd.internal.sock` via `qrexec.utils.get_system_info()`).

## h. Error paths & resource exhaustion
- **Checked:**
  - `qrexec_legacy_convert.py:313-333`: broad `except Exception` sets `current_state = "ERROR"`, then line 322 calls `initial_state.difference("ERROR")` (character-wise set diff) and line 325 calls `"ERROR".difference(...)` raising `AttributeError` before reaching the revert prompt. Dom0-only reliability bug.
  - `qrexec_policy_graph.py:165,239-240`: opens `--output` outside a `try/finally` or `with` block; also evaluates the Cartesian product `services x sources x targets` in memory (`connections` set), bounded by dom0's own policy and domain count.
  - `qrexec_policy_restore.py:68-73`: missing `return 1` on non-directory `includepath` and unconditional `AttributeError` at `parser.toposort(args.path)`.
- **Found:** Clean across Qubes trust boundaries (none of these error paths or loops can be triggered by an untrusted qube, USBVM, NetVM, or stubdom under Qubes OS defaults).

## i. Historical QSB & duplicate check
- **Checked:** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-core-qrexec`, `qrexec_legacy_convert`, `qrexec_policy_graph`, `qrexec_policy_restore`, and related QSBs (`QSB-038`, `QSB-087`, `QSB-089`, `QSB-099`, `QSB-118`, `QSB-119`, `QSB-120`).
  - No QSB has ever targeted `qrexec_legacy_convert.py`, `qrexec_policy_graph.py`, or `qrexec_policy_restore.py`.
  - `QSB-099` (policy leak via `policy.RegisterArgument`) and open PR `QubesOS/qubes-core-qrexec#262` relate to `qubes-rpc-dom0/policy.RegisterArgument`, not these three CLI tools.
  - Prior tracker phase-1 audit (`ref/tracker/audit/phase1/qrexec.md:148`) already noted the dom0-only broken `parser.toposort` call in `qrexec_policy_restore.py:73`; prior third-pass audit (`h02-qrexec-policy-result.json`) and `EXP-U17/covered-clean.md` audited all three files with no cross-boundary security findings.
  - Verified `r43` vs `r44` delta: `qrexec_legacy_convert.py` and `qrexec_policy_restore.py` are byte-identical between `r43` and `r44`; `qrexec_policy_graph.py` added per-node color attributes in `handle_single_action` (`system_info["domains"][node]["label"]`) in `r44`, which reads dom0-trusted `SystemInfoCache` data only.
- **Found:** Clean (no regression of any historical QSB and no unreported cross-boundary security variant).
