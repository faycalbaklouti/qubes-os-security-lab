> **Archived first-pass audit notes.** Written before the hostile reviews. Some claims and severity labels below were later lowered or refuted. Reviewed version: [dom0 denial of service](../../advisories/02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md) and [dom0 `qubesd`](../../advisories/02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md).

# Phase 1 review: qubes-core-admin, qubes-core-admin-linux

Scope: qubes-core-admin @ 525f223 (`CA/`) and qubes-core-admin-linux @ 27643ac (`CAL/`) under /srv/qubes-lab/repos/, read-only. "Reproduced" means run against the unmodified sources in memory with fake Xen and QubesDB objects.

Result: no memory-safety, path-traversal, shell-injection or privilege-escalation defect confirmed. Confirmed: 6 MEDIUM and 5 LOW defects, all availability, state-consistency or input-bound errors. No CRITICAL or HIGH.

### M1. Oversized meminfo from one qube stops memory balancing and qube start
MEDIUM. Class: integer bound (int to float overflow). `CA/qubes/qmemman/algo.py:42-44`, `:56`
```python
    if not untrusted_meminfo.isdigit():
        return None
    return int(untrusted_meminfo) * 1024

    mem_used = dom.mem_used * CACHE_FACTOR
```
Cause: a qube owns its xenstore key `memory/meminfo` (`CA/qubes/vm/qubesvm.py:3150`) and any digit count is accepted. Above about 306 digits `pref_mem()` raises OverflowError. The value stays in `dom_dict`, so every later `balance()` raises (swallowed at `CA/qubes/tools/qmemmand.py:167`) and so does `balloon()`: no qube that needs ballooning can start until the offending qube stops. Reproduced with 310 digits; 300 work. Assumes xenstored accepts a node that long (default quota 2048 bytes; not checkable here).
Tests: `test_000_meminfo` in `CA/qubes/tests/qmemman.py` uses small values and non-digits only.
Fix: return None when `len(untrusted_meminfo) > 16`. Test: 310 digits give None; `balance()` and `balloon()` do not raise.

### M2. A dotted qube name used as GUI or audio qube stops qubesd from starting
MEDIUM. Class: validation mismatch. `CA/qubes/vm/__init__.py:79`, `:211-213`
```python
    if re.match(r"\A[a-zA-Z][a-zA-Z0-9_.-]*\Z", value) is None:

        allowed_chars = string.ascii_letters + string.digits + "_-"
        if any(i not in allowed_chars for i in elem):
            raise ValueError("Invalid character in tag")
```
Cause: names may contain "." but tags may not, and tags are built from names (`CA/qubes/ext/audio.py:65-66`, `CA/qubes/ext/gui.py:129-130`). Setting `audiovm` or `guivm` to such a qube stores the property, then the handler raises ValueError; the next `app.save()` writes the value, and at the next start the domain-load handler raises inside `Qubes.load()` (`CA/qubes/app.py:1485-1487`). At `CA/qubes/api/admin.py:1732` a caller with a dotted name hits the same error after `add_new_vm()`, outside the rollback `try`, so the new qube stays registered without storage. Reproduced on the real `qubes.Qubes` with an in-memory store.
Tests: the tag tests in `CA/qubes/tests/app.py:999-1158` use valid tags only.
Fix: reject such names in the `property-pre-set` handlers for `guivm`, `audiovm` and `relayvm`; catch ValueError in the domain-load handlers; move `admin.py:1732` into the `try`. Tests: XML with a dotted `audiovm` loads; a rejected set changes nothing; a failed create rolls back.

### M3. Control characters in str properties make every later save fail
MEDIUM. Class: incomplete input validation. `CA/qubes/__init__.py:438-439`; `CA/qubes/api/admin.py:377-378`
```python
            allowed_set = string.printable
            if not all(x in allowed_set for x in untrusted_newvalue):

        setattr(dest, self.arg, newvalue)
        self.app.save()
```
Cause: `string.printable` contains `\x0b` and `\x0c`, which lxml refuses. Properties with no character check (`kernelopts`, `bootmode`) take the value, then `save()` raises ValueError. Until that property is reset, every state-changing call from any client changes memory and then fails in `save()`: a caller allowed to set one property on one qube blocks persistence system-wide. Reproduced with `admin.vm.property.Set kernelopts` = `a\x0bb`: an unrelated `admin.vm.tag.Set` then fails too, and `property.Reset` recovers.
Tests: `test_039` (`CA/qubes/tests/api_admin.py:475`) covers non-ASCII bytes only.
Fix: allow only `[\x20-\x7e]` in `property.sanitize`, as `admin.py:1550` does for features. Test: a `\x0b` payload gives QubesValueError with no save and no change.

### M4. Cyclic block-device parent from a backend qube recurses without bound in qubesd
MEDIUM. Class: uncontrolled recursion on untrusted QubesDB data. `CA/qubes/ext/block.py:277-278`
```python
            p_info = p.backend_domain.devices[p.devclass][p.port_id]
            parent_identity = p_info.device_id
```
Cause: `parent` comes from the backend qube's QubesDB, is only character-filtered and is looked up as a port (`:229-231`). `device_id` builds a new `BlockDevice` for the parent and asks for its `device_id`; with `/qubes-block-devices/sda/parent` = `sda` (or a two-device cycle) this ends in RecursionError after about 2,900 synchronous QubesDB calls. It is reached when `device-added:block` is serialised for an `admin.Events` client (`CA/qubes/ext/utils.py:69`), so device events for that backend stop. `admin.vm.device.block.Available` fails, and a qube with a block assignment on that port cannot start (`CA/qubes/vm/qubesvm.py:1540`). Reproduced through the real `on_qdb_change` and API handler.
Tests: `CA/qubes/tests/devices_block.py:233` has one acyclic USB parent.
Fix: ignore a parent equal to `self.port_id` or not matching `name_re`; pass a visited set through `device_id`. Tests: self-parent and two-device cycle; `device_id`, `serialize()` and `on_qdb_change` return.

### M5. qubes-dom0-update reports a failed download as success when progress reporting is on
MEDIUM. Class: pipeline exit status. `CAL/dom0-updates/qubes-dom0-update:400`
```bash
        qvm-run "${QVMRUN_OPTS[@]}" -- "$UPDATEVM" "$CMD" < /dev/null | sed "s/^/$(hostname):out: /" ; RETCODE=$?
```
Cause: without `pipefail`, `$?` is the status of `sed`, always 0 (confirmed with bash). The branch runs with `--just-print-progress` and an UpdateVM template older than 4.4; `qubes-vm-update` updates dom0 this way (`CAL/vmupdate/update_manager.py:485-487`). A failed download reaches "No updates available", clears `updates-available` (`CAL/dom0-updates/qubes-dom0-update:505`) and exits 0.
Tests: none for this script; `CA/qubes/tests/integ/dom0_update.py` has no failing-download case with progress reporting on.
Fix: `RETCODE=${PIPESTATUS[0]}`. Test: stub `qvm-run` exiting 1 with an old agent version; expect a non-zero exit and the feature untouched.

### M6. Progress text from a qube being updated aborts qubes-vm-update
MEDIUM. Class: unvalidated numeric input. `CAL/vmupdate/qube_connection.py:344-347`
```python
                    progress = float(line)
                except ValueError:
                    try:
                        progress = float(line.split()[-1])
```
Cause: every stderr line of the agent in the qube is parsed as progress. `nan` and `-inf` are accepted and reach the bar (`CAL/vmupdate/update_manager.py:341-342`); with the default tqdm bars the next `set_description()` raises "cannot convert float NaN to integer" in `feeding()`, which catches only `queue.Empty` (`:336`). The batch dies while other qubes are mid-update and cleanup is skipped. A whitespace-only line raises IndexError in the worker. Reproduced with the real `_collect_stderr` and tqdm.
Tests: `CAL/vmupdate/tests/test_qube_connection.py` covers `_limited_lines` and `_read_limited` only.
Fix: accept a token only if it matches `\d{1,3}(\.\d+)?` and is at most 100; guard the empty split. Tests: `nan`, `-inf` and a blank line emit no progress and do not raise.

### L1. Malformed Admin API input raises bare exceptions
LOW. Class: error handling. `CA/qubes/api/admin.py:1633` (same at `:1944`, `:1999`, `CA/qubes/device_protocol.py:605`)
```python
            untrusted_key, untrusted_value = untrusted_param.split("=", 1)
```
Cause: a create payload that is empty or has a token without "=", a device argument without "+", or an unknown backend name (`:609`) raises ValueError or KeyError. qubesd logs "unhandled exception" and drops the connection with no error reply. Reproduced for Create, Assigned, Attached, Detach and Unassign.
Tests: `test_335` to `test_339` in `CA/qubes/tests/api_admin.py` cover missing, duplicate and unknown keys only.
Fix: check for the separator and map lookup failures to ProtocolError. Tests: one case per site.

### L2. Digit strings converted with no length bound
LOW. Class: integer bound. `CA/qubes/api/misc.py:141`; `CA/qubes/vm/dispvm.py:85`
```python
        update_count = int(untrusted_update_count)

    return int(value) if value else value
```
Cause: Python 3.11+ raises ValueError above 4300 digits. Any qube can send such a `qubes.NotifyUpdates` payload (one unhandled-exception traceback per call). The `preload-dispvm-max` validator only checks `isdigit()` (`CA/qubes/vm/mix/dvmtemplate.py:243`); a stored 5000-digit value makes `get_preload_templates()` raise for every caller, including `internal.SuspendPre` (`CA/qubes/api/internal.py:304`; reproduced after a reload).
Tests: `CA/qubes/tests/api_misc.py:302-316` uses short values, as do the dvmtemplate tests.
Fix: cap both at 19 digits, as `validate_number` does. Tests: 5000-digit inputs are rejected.

### L3. Backup passphrase is typed through a canonical-mode pty
LOW (unusual input, high impact). Class: input neutralisation. `CA/qubes/backup.py:236`
```python
        pty.write(passphrase + b"\n")
```
Cause: only a newline is rejected (`CA/qubes/api/admin.py:2433-2437`). The tty line discipline edits the line: with byte 0x15 in the passphrase scrypt receives only the text after it, and the `backup_id!filename!` prefix is erased too; 0x7f erases characters; 0x03 kills scrypt. Reproduced with the real `launch_proc_with_pty`.
Tests: `CA/qubes/tests/backup.py:137` mocks `launch_scrypt`.
Fix: reject bytes below 0x20 and 0x7f before `backup_do`. Test: `a\x15b` gives QubesException.

### L4. qubes.ConnectTCP checks the port with shell arithmetic
LOW. Class: canonicalisation. `CA/qubes-rpc/qubes.ConnectTCP:5-6`
```bash
if [[ "$PORT" -ge 1 ]] && [[ "$PORT" -le 65535 ]]; then
    socat STDIO TCP:localhost:"$PORT"
```
Cause: `-ge` evaluates the argument as an expression. `010` is checked as 8 while socat connects to 10; `0177777` passes as 65535 and socat uses 46705 (tested with bash and socat). A policy that denies `+22` and allows `*` is bypassed with `+022`. The default policy denies the service.
Tests: none.
Fix: require `^[1-9][0-9]{0,4}$` before the range test. Test: table of `22`, `022`, `0x16`, `65536`.

### L5. Device property serialisation is ambiguous for values ending in "="
LOW. Class: protocol framing. `CA/qubes/device_protocol.py:224`
```python
        return "'" + str(value).replace("'", r"\'") + "'"
```
Cause: `serial='x='` is read back by `unpack_properties` as an empty `serial` plus a new key `x`; `serial='device_id='` overrides `device_id` (reproduced). Block-device name and serial come from the backend qube's QubesDB with "=" allowed (`CA/qubes/ext/block.py:112`); by reading `CA/qubes/device_protocol.py:1163-1167`, the client then shows the device as unknown.
Tests: no test calls `pack_property` or `unpack_properties`.
Fix: reject or escape a trailing "=" in `pack_property`. Test: round-trip over the allowed alphabet.

## Static-analysis triage (/srv/qubes-lab/reports/static/)
- `qubes-core-admin/cppcheck.txt`: absent; the repo has no C files.
- `qubes-core-admin/bandit.txt`: 178 results, all dismissed. 177 are in `qubes/tests/`: B108 x165 fixed /tmp paths; B103 x5 chmod of files the tests create; B602 x3 and B605 x1 shell commands built by the tests; B306 x2 `mktemp()`; B324 x1 SHA-1 comparing volume contents. None is reachable from qubesd or an RPC handler. The last, B103 at `setup.py:38`, sets 0o755 on installed executables as intended.
- `qubes-core-admin-linux/cppcheck.txt`: empty, so no warnings. Both C files were read by hand; no memory-safety defect found.
- `qubes-core-admin-linux/bandit.txt`: 5 results, all dismissed. B103 at `vmupdate/vmupdate.py:52` and `vmupdate/agent/source/log_config.py:71`: 0o664 log files for the `qubes` group, root-equivalent by `CAL/system-config/qubes.sudoers:1`. B108 x3 in `vmupdate/tests/test_qube_connection.py`: literals in tests.
- Neither tool reports the defects above.
