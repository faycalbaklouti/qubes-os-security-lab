# Bug-Class Sweep Checklist: Q44-G-0047

Chunk: `Q44-G-0047` (`r44`, class `G`, 333 lines, 27 functions)
Files:
- `qubes-core-qrexec/qrexec/policy/parser_compat.py:1-207` (17 functions)
- `qubes-core-qrexec/qrexec/policy/utils.py:1-126` (10 functions)

Comparison vs `r43`:
- `parser_compat.py`: docstring-only diff (no logic changes).
- `utils.py`: byte-for-byte identical.

## a. C memory & integer safety
- **Scope**: Not applicable (both files are pure Python with no C/ctypes/FFI code).
- **Checked**:
  - Comparator ordering in `_NoArgumentLastKey.__lt__` (`parser_compat.py:41-46`): verified irreflexive strict weak ordering (`"*"` never `<` `"*"`; all non-`"*"` strings sort before `"*"`).
  - `pyinotify` event unpacking (`pyinotify.Notifier.read_events`) operates only on kernel-generated inotify records from dom0-owned policy directories; no untrusted qube can craft raw filenames in those directories.
- **Result**: Clean.

## b. Shared memory & double-fetch (TOCTOU)
- **Checked**:
  - `PolicyCache.get_policy` (`utils.py:100-105`) vs `PolicyWatcher` callbacks (`utils.py:108-126`): `get_policy()` synchronously reloads `parser.FilePolicy(policy_path=self.paths)` and sets `self.outdated = False` only after reload completes. If a dom0 policy file changes while `FilePolicy` is reading, the kernel queues a new inotify event on the fd, which stays unread until the next `asyncio` tick and immediately sets `self.outdated = True` again.
  - Runtime policy writers across `r44`: verified `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:497-513` (`allow_usb_service` creating/writing/unlinking `/run/qubes/policy.d/50-usb-proxy-*.policy`), `qubes-core-qrexec/qrexec/policy/admin.py:239-249` (`_common_replace` renaming temp files into `/etc/qubes/policy.d`), and `qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument` (appending to `60-registered-arguments.policy`). All trigger watched inotify events (`IN_CREATE`, `IN_MODIFY`, `IN_DELETE`, `IN_MOVED_TO`).
  - `asyncio` event-loop scheduling in `qrexec_policy_daemon.py:315-363` and `qubes-core-admin/qubes/tools/qubesd.py:55-101`: both attach `pyinotify.AsyncioNotifier` to the active event loop via `loop.add_reader`; new Unix socket connections schedule coroutines on the loop while `AsyncioNotifier.handle_read` runs synchronously in the epoll callback batch.
- **Result**: Clean (no untrusted-qube-triggerable TOCTOU or stale-policy window).

## c. Path, filename & filesystem safety
- **Checked**:
  - `_list_compat_files` (`parser_compat.py:63-84`): calls `filepath.is_file()` (excludes directories, FIFOs, device nodes, and dangling symlinks), skips `IGNORED_SUFFIXES = (".rpmsave", ".rpmnew", ".swp")` (line 30, 68), skips dotfiles (`filepath.name.startswith(".")`, line 72), and rejects any filename with characters outside `RPCNAME_ALLOWED_CHARSET` (`A-Za-z0-9+-._`) via `parser.get_invalid_characters` (line 77).
  - `Compat40Loader.resolve_path` (`parser_compat.py:193-195`): evaluates `(self.legacy_path / included_path).resolve()` without confining `$include:` directives to `self.legacy_path` (matching `AbstractFileSystemLoader.resolve_path` at `parser.py:2135`). Verified that `/etc/qubes-rpc/policy` is installed `0775 root:qubes` (`qubes-core-qrexec/Makefile:66`), is empty on fresh Qubes OS 4.3/4.4 installs, and cannot be written by any untrusted qube or by `PolicyAdmin` (`policy.Replace` writes only to `/etc/qubes/policy.d` and `/etc/qubes/policy.d/include`).
  - `PolicyCache.initialize_watcher` (`utils.py:70-88`): watches `/run/qubes/policy.d` (`2770 root:qubes` via `systemd/qrexec.conf:2`), `/etc/qubes/policy.d` (`0775 root:qubes`), and `/etc/qubes-rpc/policy` (`0775 root:qubes`) with `rec=True, auto_add=True`.
  - Non-security caveat (dom0-only): `pyinotify` with `rec=True` does not follow symlinks or watch `!include` targets outside the watched directories; verified no shipped policy in `r44` uses symlinks or external includes, and no untrusted qube can place symlinks in policy directories.
- **Result**: Clean.

## d. Protocol framing & escaping
- **Checked**:
  - `_sorted_compat_files` (`parser_compat.py:49-60`) calling `parser.parse_service_and_argument(filepath, no_arg="*")`: splits on first `+` (matching `qrexec_policy_exec.py:368`); because `*` is not in `RPCNAME_ALLOWED_CHARSET`, single-directory filenames map injectively to `(service, argument)` keys with no overwrite collisions.
  - Checked edge case of a dom0 file named `+arg` in `/etc/qubes-rpc/policy`: passes `get_invalid_characters` and `validate_service_and_argument("", "+arg")`, creating an unreachable rule for empty service `""`; neither untrusted qubes nor `PolicyAdmin` can create files in `/etc/qubes-rpc/policy`, and `qrexec-daemon` / `policy.Eval*` reject empty service names (`qrexec_policy_daemon.py:194-198`).
  - `Compat40Parser.load_policy_file` (`parser_compat.py:165-167`) and `Compat40Parser.handle_compat40` (`parser_compat.py:169-173`): fail-closed guards preventing full-file parsing or recursive `!compat-4.0`.
- **Result**: Clean.

## e. Command & option injection (Shell/C/Python)
- **Checked**: Entirety of `parser_compat.py:1-207` and `utils.py:1-126`. Neither file invokes `subprocess`, `os.system`, `os.popen`, `eval`, `exec`, dynamic imports from variable input, or reads environment variables.
- **Result**: Clean.

## f. Policy, authorization & state machine
- **Checked**:
  - `_NoArgumentLastKey` (`parser_compat.py:34-46`) and `_sorted_compat_files` (`parser_compat.py:49-60`): verified specific arguments (`+arg`, empty `+`) always sort before wildcard (`*`) so specific legacy files take precedence.
  - `Compat40Parser.execute` (`parser_compat.py:122-156`): for every `argument != "*"` legacy file, appends `@anyvm @anyvm deny` (lines 133-143) and `@anyvm @adminvm deny` (lines 145-156). Verified against `parser.py:506-543`: `AnyVM.match` returns `not is_dom0(other)` (matching all non-dom0 sources and all non-dom0 targets including `@dispvm`, `@dispvm:*`, `@default`, and VM names) and `AdminVM.match` returns `is_dom0(other)` (matching `dom0`, `@adminvm`, `uuid:00000000-0000-0000-0000-000000000000`). Direct calls from any untrusted qube cannot bypass these implicit denies.
  - `Compat40Parser.collect_targets_for_ask` (`parser_compat.py:162-163`): verified via `rg '\.policy\b' parser.py` that `collect_targets_for_ask` (`parser.py:1321`) is the only method called on `Rule.policy`; delegation to `self.master.collect_targets_for_ask(request)` is exact.
  - Checked interaction between `Compat40Parser.execute`'s `@anyvm @adminvm deny` and `parser.py:collect_targets_for_ask`: if a legacy argument-specific `ask` rule sits above a literal `dom0` `ask` rule in `policy.d`, `parser.py`'s late `@adminvm -> dom0` normalization (pre-existing H02-04 in `ADV:20`) leaves `dom0` in the prompt list, though direct calls to `dom0` are still denied. Root cause is in `parser.py`, not `parser_compat.py`, and requires both non-default legacy files and a non-default `ask` rule to `dom0` plus manual user selection.
  - `PolicyCache.get_policy` (`utils.py:100-105`) and `PolicyWatcher` (`utils.py:108-126`): verified `pyinotify._ProcessEvent.__call__` strips `IN_ISDIR` before calling `process_IN_CREATE`/`process_IN_DELETE`/`process_IN_MODIFY`/`process_IN_MOVED_TO`/`process_IN_MOVED_FROM`. Verified both callers (`qrexec_policy_exec.handle_request` at line 397 and `qubes/ext/admin.py:policy_allows` at line 216) catch `AccessDenied` (which is the superclass of `PolicySyntaxError`, `qrexec/exc.py:39`) and fail closed when `get_policy()` raises.
- **Result**: Clean.

## g. Network & firewall
- **Scope**: Not applicable (neither file handles networking, routing, DNS, or firewall rules).
- **Result**: Clean.

## h. Error paths & resource exhaustion
- **Checked**:
  - `PolicyCache.get_policy` (`utils.py:100-105`): on `FilePolicy` error, `self.outdated` stays `True` (so the next call retries instead of silently serving stale `self.policy`) and exception propagates to fail closed. When unchanged (`self.outdated == False`), returns cached policy in O(1); untrusted qubes cannot write to watched directories under Qubes defaults to force reload churn.
  - `PolicyCache.cleanup` (`utils.py:90-98`): safe if `initialize_watcher()` was never called or `cleanup()` is called repeatedly; `self.notifier.stop()` unregisters the asyncio reader and closes the inotify fd (releasing all watches, including `auto_add` subdirectory watches).
  - Non-security dom0 robustness observations (not triggerable by untrusted qubes):
    - `watch_manager.add_watch(..., quiet=True)` (`utils.py:76,85`) logs rather than raising if inotify watch limits are exhausted at startup.
    - Directories absent at `initialize_watcher()` time (`os.path.exists` checks at `utils.py:72,82`) are not watched if created later (`systemd/qrexec.conf` and RPMs create all three before daemons start).
    - `IN_ATTRIB`, `IN_DELETE_SELF`, `IN_MOVE_SELF`, and `IN_Q_OVERFLOW` have no explicit handlers (note `IN_Q_OVERFLOW` on this dedicated inotify fd cannot occur without prior watched events in the same queue already setting `outdated = True`).
    - Non-UTF-8 bytes in a dom0 policy file raise `UnicodeDecodeError` in `parser.py` (outside `AccessDenied`; `PolicyAdmin` rejects non-UTF-8 before writing).
- **Result**: Clean.

## i. Historical QSB & duplicate check
- **Checked**:
  - Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-core-qrexec`, `parser_compat`, `policy/utils.py`, `PolicyCache`, `PolicyWatcher`, `Compat40`, and historical QSBs (`QSB-038`, `QSB-087`, `QSB-089`, `QSB-099`).
  - Checked prior tracker advisories `ADV:16` (interrupted `policy.Replace` `!*.policy` temp file; `qrexec-policy-exec --path` crash), `ADV:20` (RemoteVM target substitution, `@dispvm:` source tokens, H02-04 `collect_targets_for_ask`), and `ADV:50`, plus `qubes-core-qrexec/debian/changelog` history for `PolicyCache` (file-move invalidation `IN_MOVED_FROM`/`IN_MOVED_TO`, `cleanup()`, lazy load).
  - Ran `qubesidx.py similar` and `qubesidx.py query` on `PolicyCache.initialize_watcher` and `Compat40Parser.execute` across `r44`.
- **Result**: Clean (no unpatched QSB variants, regressions, or duplicate leads in this chunk).
