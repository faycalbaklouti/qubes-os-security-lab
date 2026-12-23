# Security Audit Findings — Chunk Q44-G-0028

## LEAD Q44-G-0028-01 | qubes-core-qrexec/daemon/qrexec-daemon-common.c:579 | NULL pointer dereference of `cmd->cmdline` in `handshake_and_go()` on prepare failure

### Trust Boundary & Call Chains
- **Boundary 1 (`guest -> dom0`):** Compromised AppVM/DispVM/TemplateVM -> dom0 `qrexec-daemon` forked per-request child:
  - `qubes-core-qrexec/daemon/qrexec-daemon.c:1450` (`handle_message_from_agent`)
  - -> `qubes-core-qrexec/daemon/qrexec-daemon.c:1279` (`handle_execute_service`)
  - -> `qubes-core-qrexec/daemon/qrexec-daemon.c:1182,1252` (`handle_execute_service_child`)
  - -> `qubes-core-qrexec/daemon/qrexec-daemon-common.c:499,529-530,563` (`run_qrexec_to_dom0`)
  - -> `qubes-core-qrexec/daemon/qrexec-daemon-common.c:566,574-579` (`handshake_and_go`)
  - Compounded on child SIGSEGV by `qubes-core-qrexec/daemon/qrexec-daemon.c:813,822-823` (`reap_children`, which skips `!WIFEXITED(status)` and leaks the `policy_pending[256]` slot).
- **Boundary 2 (`dom0 -> guest`, guest-timed completion):** dom0 `qrexec-client -d <vm> -l <local_cmdline>` (with optional `-k` kill) communicating with untrusted guest:
  - `qubes-core-qrexec/daemon/qrexec-client.c:161,383-393,423` (`main` unconditionally passes `cmd = NULL` to `handshake_and_go(&params, NULL)`)
  - -> `qubes-core-qrexec/daemon/qrexec-daemon-common.c:566,574-579` (`handshake_and_go`).

### Attacker Control, Vulnerable Code & Failure Mode
In `run_qrexec_to_dom0()` (`qubes-core-qrexec/daemon/qrexec-daemon-common.c:529-563`):
```c
    struct qrexec_parsed_command *command =
        parse_qubes_rpc_command(remote_cmdline, false);
    if (command == NULL) {
        prepare_ret = -2;
    } else if (!wait_for_session_maybe(command)) {
...
    return handshake_and_go(&params, command);
```
In `qrexec-client.c:383-425`:
```c
            if (local_cmdline != NULL) {
                struct qrexec_parsed_command *command =
                    parse_qubes_rpc_command(local_cmdline, false);
                if (!command)
                    prepare_ret = QREXEC_EXIT_PROBLEM;
                else {
                    prepare_ret = prepare_local_fds(command, &stdin_buffer);
                    /* Don't pass this to handshake_and_go() as this is not
                     * a service call to dom0. */
                    destroy_qrexec_parsed_command(command);
                }
            } else {
                prepare_ret = 0;
            }
...
            rc = handshake_and_go(&params, NULL);
cleanup:
            if (kill && domname) {
                size_t l;
                qubesd_call(domname, "admin.vm.Kill", "", &l);
            }
```
And in `handshake_and_go()` (`qubes-core-qrexec/daemon/qrexec-daemon-common.c:566-585`):
```c
int handshake_and_go(struct handshake_params *params,
                     const struct qrexec_parsed_command *cmd)
{
    int rc = QREXEC_EXIT_PROBLEM;
    if (params->data_vchan == NULL || !libvchan_is_open(params->data_vchan)) {
        LOG(ERROR, "Failed to open data vchan connection");
        goto cleanup;
    }
    int data_protocol_version = handle_agent_handshake(params->data_vchan,
                                                       params->remote_send_first);
    if (data_protocol_version >= 0) {
        if (params->prepare_ret != 0) {
            rc = params->prepare_ret == -1 ? QREXEC_EXIT_SERVICE_NOT_FOUND : rc;
            handle_failed_exec(params->data_vchan, params->remote_send_first, rc, cmd->cmdline);
        } else {
            assert((cmd != NULL) == params->remote_send_first);
            params->data_protocol_version = data_protocol_version;
            rc = select_loop(params, cmd);
        }
    }
```

What goes wrong:
1. In `run_qrexec_to_dom0()`, the guest controls the service name (up to 64,999 bytes via `MSG_TRIGGER_SERVICE3`/`MSG_TRIGGER_SERVICE4`, `qrexec-daemon.c:1362,1378`) and completes `handle_agent_handshake()`. If policy allows a request whose service name exceeds `NAME_MAX` (255 bytes) — or if `parse_qubes_rpc_command()` returns `NULL` for any other reason — `run_qrexec_to_dom0()` sets `prepare_ret = -2` with `command == NULL` and passes `NULL` to `handshake_and_go()`. Once the guest completes `MSG_HELLO`, `handshake_and_go()` evaluates `cmd->cmdline` on `NULL`, crashing the forked dom0 child with `SIGSEGV`.
2. When that forked child dies from `SIGSEGV`, `qrexec-daemon.c:822` (`reap_children`) checks `if (!WIFEXITED(status)) continue;` and fails to clear `policy_pending[i].pid` or send `MSG_SERVICE_REFUSED`. Repeating this 256 times permanently exhausts `policy_pending[256]` for that VM's `qrexec-daemon` (blocking further service requests from that VM and setting `policy_pending_max = 255`, which turns any unmatched `MSG_SERVICE_CONNECT` into the `.bss` out-of-bounds read at `qrexec-daemon.c:612`).
3. Separately, in `qrexec-client -d <vm> -l <local_cmdline>`, `qrexec-client.c:423` unconditionally passes `cmd = NULL` to `handshake_and_go()`. Whenever `local_cmdline` fails to parse or `prepare_local_fds()` fails (for example a missing local RPC service or failed socket connection), as soon as the guest completes `MSG_HELLO`, `handshake_and_go:579` unconditionally crashes `qrexec-client` with `SIGSEGV`. This also makes the `else` branch of `handle_failed_exec()` (`qrexec-daemon-common.c:464-466`) unreachable without crashing first, and aborts before `cleanup:` runs `admin.vm.Kill` when `-k` is set.

### Preconditions Under Qubes OS Defaults & Unverified Assumptions
- **Path 1 (`guest -> dom0`):** Under Qubes OS default policies (`qubes-core-admin/qubes-rpc-policy/90-default.policy` and `qubes-gui-daemon/common/90-default-gui-daemon.policy`), all dom0-targeted `allow` rules specify fixed service names shorter than 255 bytes (`qubes.FeaturesRequest`, `qubes.NotifyTools`, `qubes.GetDate`, `qubes.GetRandomizedTime`, `qubes.NotifyUpdates`, `qubes.SyncAppMenus`, `qubes.Notifications`, `qubes.WindowIconUpdater`), and `qrexec-daemon.c:1378` caps total `service_name` (including `+arg` and NUL) at `MAX_SERVICE_NAME_LEN` (`65000`), so `descriptor_len` cannot exceed `65000` in `parse_qubes_rpc_command()`. Therefore, deterministic guest triggering of Path 1 requires a non-default policy rule allowing a wildcard service name to `dom0` (e.g., `* * <vm> dom0 allow`, or an approved `ask`), or an OOM failure inside `parse_qubes_rpc_command()`. Impact is limited to a self-DoS on that guest's own per-VM `qrexec-daemon` (forked child crash + `policy_pending` slot leak; no cross-qube impact, no code execution).
- **Path 2 (`qrexec-client -l`):** Reachable whenever dom0 invokes `qrexec-client -d <vm> -l <local_cmdline>` and `local_cmdline` fails to parse or prepare; no custom policy required, though `local_cmdline` itself is dom0-supplied (`qubes-app-linux-input-proxy/qubes-rpc/qubes-input-sender:15` is the only in-tree caller and passes an executable command rather than a `QUBESRPC` service, so under defaults Path 2 only triggers on `fork`/`socketpair`/`sigaction` failure or an explicit failing `-l` invocation).
- **Unverified assumptions:** Confirmed strictly by static source review (no live execution performed in this lane).

### Decisive Observation for Verification
- For Path 1: invoke `handshake_and_go(&params, NULL)` with `params.remote_send_first = true`, `params.prepare_ret = -2`, and a connected `data_vchan` whose peer completes `MSG_HELLO` (or trigger `run_qrexec_to_dom0()` with an unparseable `remote_cmdline` such as a >255-byte service name). Pre-fix: process terminates with `SIGSEGV` (ASan/AddressSanitizer SEGV at `qrexec-daemon-common.c:579`) and sends no `MSG_DATA_EXIT_CODE`. Post-fix: process logs the failure cleanly (handling `cmd == NULL`), sends empty `MSG_DATA_STDERR`/`MSG_DATA_STDOUT` and `MSG_DATA_EXIT_CODE` (`125`), and returns `QREXEC_EXIT_PROBLEM` (`125`) without crashing.
- For Path 2: invoke `qrexec-client -d <vm> -l "QUBESRPC nonexistent.Service dom0" ...` against a running VM (or unit-test `handshake_and_go(&params, NULL)` with `remote_send_first = false` and `prepare_ret = -1`). Pre-fix: `qrexec-client` dies with `SIGSEGV` at `qrexec-daemon-common.c:579` and never reaches `handle_failed_exec:465` or `cleanup:` (`-k`). Post-fix: `qrexec-client` logs `"failed to spawn process for socket ..."` and exits cleanly with `QREXEC_EXIT_SERVICE_NOT_FOUND` (`127`) after running `cleanup:`.

### Duplicate Check (`history.tsv` & `ref/tracker/`)
- **Already tracked internally (unsubmitted upstream, unfixed in `r44`):**
  - `history.tsv` lines 158 (`ADV:16-LOW-qrexec-policy-and-daemon-robustness`) and 172 (`ADV:31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp`) reference `daemon/qrexec-daemon-common.c:577-579` (`QREXEC-02`) alongside `QubesOS/qubes-issues#11331` / `QubesOS/qubes-core-qrexec#256`.
  - `ref/tracker/advisories/02-outside-threat-model-worth-fixing/31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md:126` states: *"The NULL dereference was not sent: it is not in 4.3.2."*
  - Tracker patches `ref/tracker/patches/verified/userspace-c/11331a-qubes-core-qrexec-daemon-safety-main.patch` and `ref/tracker/patches/qubes-core-qrexec.patch` guard line 579 with `cmd ? cmd->cmdline : "(unparsed)"`.
  - The additional `qrexec-client -l` unconditional NULL-dereference path (`qrexec-client.c:423` -> `handshake_and_go:579`, bypassing `handle_failed_exec:465` and `-k` cleanup) was not documented in `ADV:16`/`ADV:31`, though it is fixed by the same NULL check (or by passing `cmdline_for_logging` explicitly as `agent/qrexec-agent-data.c:206` does).

### Comparison Against `r43`
- **Not vulnerable in `r43`.** Diffing `trees/r43/qubes-core-qrexec/daemon/qrexec-daemon-common.c` against `trees/r44/...` shows `r43` line 571 called `handle_failed_exec(params->data_vchan, params->remote_send_first, rc)` with no `cmdline_for_logging` parameter and did not dereference `cmd` when `params->prepare_ret != 0`. The defect was introduced on `r44` (`main`) when `cmdline_for_logging` (`cmd->cmdline`) was added to `handle_failed_exec()`.

### Cross-Repo Variant Check (`qubesidx.py`)
- **`qubesidx.py similar r44:qubes-core-qrexec/daemon/qrexec-daemon-common.c:handshake_and_go`** — checked top related functions:
  - `qubes-core-qrexec/agent/qrexec-agent-data.c:handle_new_process_common` (`lines 202-321`, score 0.7071): **SAFE** — accepts a separate `const char *cmdline_for_logging` parameter (`line 206`), guards `if (cmd != NULL)` before `execute_parsed_qubes_rpc_command` (`line 253`), and logs `cmdline_for_logging` (`line 261`) without dereferencing `cmd`.
  - `qubes-core-qrexec/agent/qrexec-agent-data.c:handle_data_client` (`lines 348-413`, score 0.7471): **SAFE** — does not call `handle_failed_exec` or dereference `cmd`.
  - `qubes-core-qrexec/agent/qrexec-agent.c:handle_server_exec_request_init` (`lines 596-655`, score 0.5938): **SAFE** — logs `params->cmdline` when `cmd == NULL` (`line 615`) and passes `params->cmdline` as `cmdline_for_logging`.
- **`qubesidx.py query "null pointer dereference cmd->cmdline when parse_qubes_rpc_command fails in handle_failed_exec"`** — checked hits:
  - `qubes-core-qrexec/agent/qrexec-fork-server.c:handle_single_command` (`lines 69-105`, score 0.7081): **SAFE** — checks `if (cmd == NULL) goto fail;` (`line 97`) before calling `handle_new_process`.
  - `qubes-core-qrexec/agent/qrexec-agent-data.c:handle_just_exec` (`lines 139-188`, score 0.6076): **SAFE** — explicitly checks `if (cmd == NULL) return QREXEC_EXIT_PROBLEM;` (`lines 143-144`).
  - `qubes-core-qrexec/daemon/qrexec-client.c:main` (`lines 161-433`, score 0.6142): **AFFECTED CALLER** — line 423 passes `NULL` as `cmd` to `handshake_and_go(&params, NULL)` even when `prepare_ret != 0` (`lines 386-393`), directly triggering this bug.
  - `qubes-core-qrexec/daemon/qrexec-daemon-common.c:run_qrexec_to_dom0` (`lines 499-564`, score 0.7097): **AFFECTED CALLER** — lines 529-530 and 563 pass `command == NULL` with `prepare_ret == -2` to `handshake_and_go(&params, command)`, triggering this bug.
- No unpatched sibling copies of this exact `cmd->cmdline` NULL dereference were found outside `handshake_and_go()`.

### Confidence
- **High** for the existence and exact mechanism of the NULL pointer dereference in `r44` (`cmd->cmdline` is unconditionally dereferenced on two provably reachable `cmd == NULL, prepare_ret != 0` paths, including an unconditional crash path from `qrexec-client.c:423`). Security impact under Qubes OS defaults is **low** (reliability/crash bug in `qrexec-client -l`, and self-DoS slot leak in `qrexec-daemon` requiring a non-default wildcard dom0 policy or OOM; no cross-qube or privilege-escalation impact).
