> **Archived first-pass audit notes.** Written before the hostile reviews. Some claims and severity labels below were later lowered or refuted. Reviewed version: [qrexec](../../advisories/02-outside-threat-model-worth-fixing/09-LOW-qrexec-policy-and-daemon-robustness.md).

# qubes-core-qrexec: phase 1 reliability and boundary review

Commit `662cbf0` (4.4.2). Paths are relative to `/srv/qubes-lab/repos/qubes-core-qrexec`; `daemon.py` and `agent.py` are the files in `qrexec/tests/socket/`; a bare `:N` refers to the file cited just before it. Snippets are verbatim, dedented.

**Result: no CRITICAL or HIGH defect confirmed; 1 MEDIUM, 8 LOW. None is QSB material on current evidence:** eight end in a crash, hang or deny (fail closed) and none gives controllable memory corruption or lets one qube reach another qube's data. Finding 5 is the only one that changes an authorization result and needs a live test before it is rated higher. All nine were reproduced on a local source copy (stub-vchan C harness, direct Python calls), not on a running Qubes system; finding 8 only as the `sscanf` return value.

## 1. MEDIUM - Policy Admin Replace can leave a file that blocks all policy loading (non-atomic update)
`qrexec/policy/admin.py:242-243`
```py
temp_path = path.with_name(RENAME_PREFIX + path.name)
temp_path.write_bytes(data)
```
`qrexec/policy/parser.py:93-94`
```py
if not set(path.name).issubset(FILENAME_ALLOWED_CHARSET):
    raise exc.AccessDenied("invalid filename: {}".format(path))
```
- **Cause:** Replace writes `!<name>.policy` into the live directory and renames it later (`qrexec/policy/admin.py:251`). The loader accepts that name as a policy file (`qrexec/policy/parser.py:86-88`) and aborts the whole load on the `!`. A reload between write and rename fails; if anything fails in between (ENOSPC, kill, power loss) the file stays.
- **Impact:** availability, system-wide: every qube-initiated call is denied and later Replace/Remove fail on the same check until the file is removed by hand in dom0. Only a caller already holding `policy.Replace` (fully trusted) can trigger it.
- **Tests:** `qrexec/tests/policy/admin.py:121-199` cover success, token and syntax errors; none fails after the write.
- **Fix:** dot-prefixed temp name (ignored by `filter_filepaths`), `os.replace`, unlink in `finally`. **Test:** make `Path.chmod` raise; assert no stray file and `FilePolicy` still loads.

## 2. LOW - NULL dereference when a dom0-side command cannot be prepared (CWE-476)
`daemon/qrexec-daemon-common.c:577-579`
```c
if (params->prepare_ret != 0) {
    rc = params->prepare_ret == -1 ? QREXEC_EXIT_SERVICE_NOT_FOUND : rc;
    handle_failed_exec(params->data_vchan, params->remote_send_first, rc, cmd->cmdline);
```
- **Cause:** `cmd` is NULL in two cases. (a) `run_qrexec_to_dom0` passes an unchecked parse result (`daemon/qrexec-daemon-common.c:528-531`, `:563`); parsing fails when the service name exceeds NAME_MAX (`libqrexec/exec.c:604-607`), a length the calling qube chooses. (b) `qrexec-client -l` always passes NULL (`daemon/qrexec-client.c:423`) with a non-zero `prepare_ret` when the local command cannot be parsed, found or spawned (`:386-389`).
- **Impact:** one per-request dom0 helper dies with SIGSEGV (read at address 0) instead of sending EOF and an exit code. A qube reaches (a) only if policy lets it call arbitrary service names on dom0; (b) is dom0-local. Feeds finding 3.
- **Tests:** `daemon.py:1197-1209` fail dom0 services only with commands that parse; `:825` uses `-l` only with a command that spawns.
- **Fix:** pass `cmd ? cmd->cmdline : "(unparsed)"`. **Test:** in `daemon.py`, a 256-character service name via `connect_service_request`, and `qrexec-client -l "QUBESRPC no.Such dom0"`; assert exit status 125 / 127, no signal.

## 3. LOW - Policy child killed by a signal leaks its slot and never answers (logic error)
`daemon/qrexec-daemon.c:821-823`
```c
if (policy_pending[i].pid == pid) {
    if (!WIFEXITED(status))
        continue;
```
- **Cause:** `waitpid` reports only terminated children, so `!WIFEXITED` means killed by a signal. `continue` skips the cleanup: the slot keeps the dead pid, no `MSG_SERVICE_REFUSED` is sent, and the requesting `qrexec-client-vm` waits forever. Triggers: OOM killer, operator `kill`, `abort()` on this path, finding 2.
- **Impact:** availability of the calling qube only: a hung caller, one slot lost per case, and with all 256 gone its daemon refuses every request (`:1289-1293`) until restart. Other qubes have their own daemon.
- **Tests:** `daemon.py:168` covers a refusing policy program only; no test kills it.
- **Fix:** handle a signaled child like a failed one: refuse if still pending, always clear `pid`. **Test:** policy stub running `kill -KILL $$`; assert the agent receives `MSG_SERVICE_REFUSED` for that ident.

## 4. LOW - Ask evaluation raises KeyError for unknown or unresolved targets (missing validation)
`qrexec/policy/parser.py:658-660`
```py
info = system_info["domains"]
if info[self.value]["template_for_dispvms"]:
    yield uuid_to_name(info, self)
```
`qrexec/policy/parser.py:1289-1293`
```py
if self.target is not None:
    if is_dom0(self.target):
        targets_for_ask = ["dom0"]
    else:
        targets_for_ask = [self.target]
```
- **Cause:** (a) `DispVMTemplate.expand` indexes unchecked (compare `:394`) and runs in the `for` header at `:1887-1889`, outside the `try` at `:1890`: one rule naming `@dispvm:<deleted qube>` breaks every `ask` without `target=` for that source and service. (b) An explicit `ask target=` is offered unresolved: `@dispvm` is not mapped to a template (Allow does, `:1204-1215`), a missing name is not rejected, and approval ends in `KeyError` at `:825`.
- **Impact:** fail-closed denial caused by stale or unusual policy text, not controllable by a qube. `handle_request` catches only `AccessDenied` (`qrexec/tools/qrexec_policy_exec.py:397-400`), so the call is refused without the "denied" notification.
- **Tests:** `qrexec/tests/policy/parser.py:1399` uses existing templates only; `ask default_target=@dispvm` is tested (`:1874`), `ask target=@dispvm` is not.
- **Fix:** `expand` yields nothing for an unknown name; `Ask.evaluate` resolves `target=` as `Allow.evaluate` does, else `AccessDenied`. **Test:** `StringPolicy` cases (`@dispvm:gone` rule plus `ask`; `ask target=@dispvm`; `ask target=gone`) that must not raise `KeyError`.

## 5. LOW - Loopback guard skipped when the caller names itself by UUID (identity comparison)
`qrexec/policy/parser.py:787-789`
```py
# XXX remove when #951 gets fixed
if request.source == target:
    raise AccessDenied("loopback qrexec connection not supported")
```
- **Cause:** `request.source` is a name; `target` keeps the caller's spelling and `uuid:` targets are accepted (`:444`). Under a rule that covers it (for example target `@anyvm`), a qube targeting its own UUID gets `result=allow` for the self-connection the guard exists to block. `collect_targets_for_ask` already removes both spellings (`:1920-1923`).
- **Impact:** a qube covered by a broad allow rule gets an allowed connection to itself. That alone gives no access to another qube; what the unsupported loopback connection does next was not exercised and is the open question for phase 2.
- **Tests:** `test_133_execute_loopback` (`qrexec/tests/policy/parser.py:2656`) uses the name only.
- **Fix:** compare `uuid_to_name()` of both sides. **Test:** `test_133` with `uuid:<source uuid>`, expect `AccessDenied`.

## 6. LOW - `load_service_config()` frees the caller's out-parameter (invalid free, CWE-590)
`libqrexec/exec.c:512-516`
```c
int rc = load_service_config_raw(cmd, user);
if (rc >= 0) {
    *wait_for_session = cmd->wait_for_session;
    free(user);
}
```
- **Cause:** `user` is a `char **`, normally the address of a stack variable; freeing it aborts in glibc on every non-error return. The symbol is exported and only deprecated (`libqrexec/libqrexec-utils.h:132-134`).
- **Impact:** none in-tree (no caller left); any out-of-tree program still calling it aborts. Out-of-tree users were not checked.
- **Tests:** none.
- **Fix:** delete the `free(user);` line or drop the symbol. **Test:** C test calling it with a stack `char *user` under ASan.

## 7. LOW - Error log reads one slot past `policy_pending[]` (off-by-one, CWE-125)
`daemon/qrexec-daemon.c:610-612`
```c
if (i > policy_pending_max) {
    LOG(ERROR, "Connection with ident %s not requested or already handled",
            policy_pending[i].params.ident);
```
- **Cause:** after an unmatched loop (`:603`) `i` is `policy_pending_max + 1`, so the message prints an unrelated slot, not the ident received in `buf`. With the last of the 256 slots in use the index is past the array (`:99`).
- **Impact:** a wrong ident in the log, or a few bytes of adjacent daemon globals copied into a dom0-only log. Needs 256 concurrent requests plus an unmatched `MSG_SERVICE_CONNECT` on the dom0-local socket; a qube alone cannot trigger it.
- **Tests:** `daemon.py:570` takes the branch with an empty table and ignores the text.
- **Fix:** log `buf` with `%.*s`. **Test:** 256 blocked policy stubs and one unknown ident under `USE_ASAN=1 ./run-tests`.

## 8. LOW - Unparsable refused ident closes an uninitialized fd (CWE-457)
`agent/qrexec-agent.c:729-730`
```c
if (sscanf(params.ident, "SOCKET%d", &socket_fd))
    close(socket_fd);
```
- **Cause:** `sscanf` returns EOF (-1, true) for an empty ident or a strict prefix of `SOCKET`; `socket_fd` (`:719`) is then garbage and an unrelated descriptor may be closed. The sibling at `:666` uses `!= 1`.
- **Impact:** none in normal operation: needs a malformed ident from dom0, and the damage stays inside the qube's own agent.
- **Tests:** `agent.py:437` sends well-formed idents only.
- **Fix:** `== 1`. **Test:** send `MSG_SERVICE_REFUSED` with an all-zero ident; assert the "unknown service request" warning is logged.

## 9. LOW - `qrexec-policy-exec --path` always crashes (wrong variable)
`qrexec/tools/qrexec_policy_exec.py:245-247`
```py
parsed_args = argparser.parse_args(args)
if len(parsed_args.path) > 2:
    parsed_args.path = args.path[2:]
```
- **Cause:** `args` is the raw list, not the namespace, so any `--path` raises `AttributeError`. The daemon has the right form (`qrexec/tools/qrexec_policy_daemon.py:314-315`).
- **Impact:** no security effect; a documented CLI option is unusable.
- **Tests:** `qrexec/tests/tools/qrexec_policy_exec.py` never passes `--path`.
- **Fix:** `parsed_args.path[2:]`. **Test:** `get_result(["--path", tmpdir, "--just-evaluate", src, dst, svc])` with system info mocked.

## Static-analysis triage
| Warning | Verdict |
|---|---|
| cppcheck `libqrexec/ioall.c:107` preprocessorErrorDirective | Dismissed. Compile-time platform guard (`:106-108`) evaluated without system headers; file reviewed by hand. |
| cppcheck `libqrexec/txrx-vchan.c:58`, `:72` arithOperationsOnVoidPointer | Confirmed, portability only. GNU extension, no runtime effect with gcc/clang; cast to `char *`. Same idiom at `libqrexec/ioall.c:239`. |
| bandit B103 `qrexec/tools/qrexec_policy_daemon.py:356` | Dismissed. Intended root:qubes access to the policy sockets (`:369-371`). |
| bandit B602 `qrexec/tools/qubes_policy_editor.py:151` | Dismissed as injection. Same-user interactive tool, `$EDITOR` expansion intended, path suffix charset-checked (`:48`). Hardening: `shlex.quote`. |
| bandit B103 `setup.py:46` | Dismissed. Build-time mode of launcher scripts. |

bandit counts 332 low-severity results but lists none in `bandit.txt` or `bandit.json`; not triaged.

## Not confirmed
- `daemon/qrexec-daemon.c:681`, `:1501`, `:1546` and `agent/qrexec-agent.c:606` move a whole message (up to about 65 KB) in one `libvchan_send/recv`; the control ring is created with 4096 bytes (`:411`). If libvchan-xen rejects that, an oversized service name ends the qube's own daemon. libvchan source is not in the lab repos.

## Minor notes (by inspection)
- `agent/qrexec-agent-data.c:307-308`: `logger_fd` stays 0, not -1, for non-RPC commands (`req` is zero-filled at `:212`), so their stderr is also written to fd 0 (`libqrexec/remote.c:179-180`).
- `libqrexec/ioall.c:325`: `qubes_read_all_to_malloc` closes `sock` (`:195`) and `qubesd_call2` closes it again (`:334-335`).
- `qrexec/policy/parser.py:1975-1979`: no include-cycle check; a hand-edited cycle raises `RecursionError` and every call is refused.
- `qrexec/tools/qrexec_policy_restore.py:73` calls `parser.toposort`, which does not exist.

Reviewed without findings: vchan framing (`libqrexec/remote.c:66`), agent-message sanitizing (`daemon/qrexec-daemon.c:1338-1445`), `exec_qubes_rpc2`, TOML config parser, Admin API path confinement (`qrexec/policy/admin.py:309-323`).
