# Audit Findings: Q44-G-0027 (`qubes-core-qrexec/daemon/qrexec-client.c:1-435`)

## LEAD Q44-G-0027-01 | qubes-core-qrexec/daemon/qrexec-client.c:254 | Unrecognized CLI options silently exit 0 with usage on stdout, turning guest-controlled leading-dash `boot-mode.default-user` into silent no-op dom0 qrexec calls

- **Trust boundary & call chain**:
  - Boundary: `guest (TemplateVM or StandaloneVM) -> dom0 (qubesd / qrexec-client)` (and propagates to AppVMs/DispVMs inheriting the template's `appvm-default` boot mode).
  - Step 1 (guest sets unvalidated `boot-mode.default-user.<mode>`): compromised TemplateVM or StandaloneVM writes `/features-request/boot-mode.kernelopts.<mode>`, `/features-request/boot-mode.default-user.<mode>` (starting with `-`, e.g. `-x`), and `/features-request/boot-mode.active` (and for a TemplateVM, `/features-request/boot-mode.appvm-default`) into QubesDB, then invokes `qubes.FeaturesRequest`.
    - `qubes-core-admin/qubes/api/misc.py:69-75`: validates values only against `safe_set = string.ascii_letters + string.digits + "-.,_= "`, which permits a leading `-`.
    - `qubes-core-admin/qubes/ext/core_features.py:154-206`: accepts `boot-mode.default-user.<mode>` without applying the `default_user` character/leading-dash check from `qubes-core-admin/qubes/vm/qubesvm.py:1381-1398`, and accepts `boot-mode.active` / `boot-mode.appvm-default`.
  - Step 2 (dom0 resolves `user` and invokes `qrexec-client` without `--`):
    - `qubes-core-admin/qubes/vm/qubesvm.py:2824-2837` (`get_default_user()`): returns the `boot-mode.default-user.<mode>` value when `self.bootmode != "default"`.
    - `qubes-core-admin/qubes/vm/qubesvm.py:2295-2325` (`run_service()`) and `qubes-core-admin/qubes/vm/qubesvm.py:2364-2373` (`run()`): invoke `/usr/bin/qrexec-client -d <name> [opts] "{user}:QUBESRPC {service} {source}"` (or `"{user}:{command}"`) with **no `--` end-of-options separator** before the command argument.
  - Step 3 (`qrexec-client` parses the leading-dash command argument as an option and exits `0`):
    - `qubes-core-qrexec/daemon/qrexec-client.c:188`: `getopt_long(argc, argv, "hd:l:eEc:p:tTw:Wk", longopts, NULL)` parses `"{user}:QUBESRPC ..."` as an option because it starts with `'-'`.
    - `qubes-core-qrexec/daemon/qrexec-client.c:253-256`: `case 'h':` falls through into `default: usage(argv[0], 0);`.
    - `qubes-core-qrexec/daemon/qrexec-client.c:95-117`: `usage(name, 0)` selects `FILE *stream = status ? stderr : stdout;` (`status == 0` -> `stdout`), prints the full usage banner to `stdout`, and calls `exit(0)`.

- **Attacker-controlled input, vulnerable code, and failure mode**:
  - The attacker controls `boot-mode.default-user.<mode>` (any ASCII string from `[A-Za-z0-9-.,_= ]`, including `-x`, `-k`, or `--foo`).
  - Vulnerable code (`qubes-core-qrexec/daemon/qrexec-client.c:95-98, 188, 253-256`):
    ```c
    _Noreturn static void usage(const char *const name, int status)
    {
        FILE *stream = status ? stderr : stdout;
        fprintf(stream, ...);
        exit(status);
    }
    ```
    ```c
        while ((opt = getopt_long(argc, argv, "hd:l:eEc:p:tTw:Wk", longopts, NULL)) != -1) {
            switch (opt) {
                ...
                case 'h':
                default:
                    usage(argv[0], 0);
            }
        }
    ```
  - When `getopt_long` encounters an unrecognized option (e.g., `-x:...` or the `:` after `-k` in `-k:...`) it returns `'?'`. Instead of handling `case 'h': usage(argv[0], 0);` separately from `default: usage(argv[0], 1);` (or `2`, matching `qrexec-client-vm.c:191-192,232-233` and `pacat-simple-vchan.c:1223-1226`), `qrexec-client` exits with status `0` and writes the usage message to `stdout`.
  - Consequently, dom0 callers that rely on `qrexec-client`'s exit code (especially `vm.run_service_for_stdio()` / `vm.run_for_stdio()` / `vm.run_service()` without explicit `user=`) observe **returncode 0 (success)** and receive `qrexec-client`'s usage banner as the service's stdout instead of `subprocess.CalledProcessError`. Affected dom0 call sites include `DispVM._wait_for_service()` (`qubes/vm/dispvm.py:664` — preload startup `qubes.WaitForSession` appears to succeed immediately without waiting), `Backup.backup_do()` (`qubes/backup.py:876` — `qubes.Backup` exits 0 immediately), `GUI.send_gui_mode()` (`qubes/ext/gui.py:40`), and any user/script calling `vm.run_service()` / `vm.run()`.
  - Note on privilege escalation / dom0 exec check: injecting `-l<cmd>` cannot execute a local dom0 command because `"{user}:QUBESRPC ..."` is the final argv element, so `-l` consumes the entire argument as `optarg` leaving `optind == argc`, which fails with exit status `1` at `qrexec-client.c:258-259`. Injecting `-k` fails on the following `':'` inside `getopt_long` and exits `0` at line 255 before reaching `cleanup:` (`:425`). Thus the impact is silent failure / exit-code spoofing (false success) and stdout corruption on dom0-initiated calls to that VM (or AppVMs derived from a compromised TemplateVM), not dom0 arbitrary code execution.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Preconditions: attacker compromises a StandaloneVM or TemplateVM (ordinary template-based AppVMs are blocked from `qubes.FeaturesRequest` by `hasattr(vm, "template")` at `qubes-core-admin/qubes/ext/core_features.py:35`), and dom0 runs `vm.run_service()` / `vm.run_service_for_stdio()` / `vm.run()` without specifying an explicit `user=` argument (so `get_default_user()` is used). Note that `qubes.SuspendPre`, `qubes.SuspendPost`, `qubes.DetachPciDevice`, `qubes.ResizeDisk`, and `qubes.WaitForNetworkUplink` pass `user="root"` explicitly and are unaffected; calls omitting `user=` (`dispvm.py:664`, `backup.py:876`, `ext/gui.py:40`, `api/admin.py:2448`, `qvm-sync-clock`, `qubes.GetDate`) are affected.
  - Unverified assumption: this is a source-only audit; runtime exit code and stdout behavior were not executed live on a Qubes dom0 (verified from glibc `getopt_long` semantics and direct reading of `qrexec-client.c:95-117,188,253-256`).

- **Decisive observation for a verification test**:
  - Run `qrexec-client -d dom0 -x:QUBESRPC` (or invoke `qrexec-client -d <vm> "-x:QUBESRPC qubes.WaitForSession dom0"`): observe exit code `0` and `"usage: qrexec-client ..."` written to `stdout` (instead of non-zero exit code and usage written to `stderr`).
  - End-to-end with `qubesd`: after a StandaloneVM or TemplateVM advertises `boot-mode.kernelopts.m=foo`, `boot-mode.default-user.m=-x`, and `boot-mode.active=m` via `qubes.FeaturesRequest`, call `vm.run_service_for_stdio("qubes.WaitForSession")` from dom0 and observe it returns `(b"usage: /usr/bin/qrexec-client ...", b"")` with exit status `0` without ever executing `qubes.WaitForSession` in the VM.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/{advisories,docs}`.
  - **Partially related prior note (not a full duplicate)**: `ref/tracker/docs/audits/entry-points-2026-12-17.md:225` noted that `boot-mode.default-user` lacks the `default_user` character check and that two calls in `qubesvm.py` pass it to `qrexec-client` without `--`, stating *"On the shipped binary, that ended in a usage message, with nothing run."* That note did **not** identify the `qrexec-client.c:254-255` bug where `default:` falls through from `case 'h':` to `usage(argv[0], 0)`, causing `qrexec-client` to return **exit code 0** and print usage to **stdout** instead of failing with a non-zero exit code. No QSB, advisory, or open/closed GitHub issue/PR in `history.tsv` reports `qrexec-client.c:254-255`.

- **Presence in `r43`**:
  - **Yes**: `/srv/lanes/qubeswave/trees/r43/qubes-core-qrexec/daemon/qrexec-client.c` is byte-for-byte identical to `r44` (`diff -u` empty; lines 253-255 have the exact same `case 'h': default: usage(argv[0], 0);`), and `r43` `qubes-core-admin/qubes/vm/qubesvm.py:1902-1910, 1952-1958` likewise omits `--` before `"{}:..."`.

- **Cross-repo variant check**:
  - Ran `qubesidx.py similar r44:qubes-core-qrexec/daemon/qrexec-client.c:main -k 15` and `qubesidx.py query "getopt_long default usage exit 0 unrecognized option" -k 15`.
  - Checked hits across repos:
    - `qubes-core-qrexec/agent/qrexec-client-vm.c:191-192,232-233`: **clean** (`case 'h': usage(argv[0], 0);` vs `case '?': usage(argv[0], 2);`).
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:1676-1689,1728-1731`: **clean** (`usage()` unconditionally calls `exit(1)`).
    - `qubes-core-qrexec/agent/qrexec-agent.c:1000-1012,1035-1038`: **clean** (`usage()` unconditionally calls `exit(2)`).
    - `qubes-gui-daemon/pulse/pacat-simple-vchan.c:1223-1226`: **clean** (`case 'h': usage(argv[0], 0);` vs `default: usage(argv[0], 1);`).
    - `qubes-gui-daemon/gui-daemon/xside.c:4898-4900`: **clean** (`default: usage(stderr); exit(1);`).
    - `qubes-app-linux-input-proxy/src/input-proxy-receiver.c:559-561`: **clean** (`default: usage(); return -1;`).
    - `qubes-core-qubesdb/client/qubesdb-cmd.c:371-379`: **clean** on option errors (`default: usage(argv[0]); exit(1);`), though `argc <= 1 || do_cmd == 0` exits `0` at `:385` (not an unrecognized-option path).
  - Only `qrexec-client.c:253-255` has the `case 'h': default: usage(argv[0], 0);` fallthrough regression (likely introduced by the changelog entry *"Pipe `qrexec-client(-vm) --help` output to stdout"* which split `case 'h'` vs `case '?'` in `qrexec-client-vm.c` but missed splitting `case 'h':` from `default:` in `qrexec-client.c`).

- **Confidence**: `high`
  - The fallthrough from `case 'h':` to `default: usage(argv[0], 0);` at `qrexec-client.c:253-255` and `FILE *stream = status ? stderr : stdout;` at `qrexec-client.c:97` are unambiguous in source, directly contrasting with `qrexec-client-vm.c:191-192,232-233`. Security severity is low (`bug:low` / hardening): it causes false-success exit code 0 and stdout usage output for dom0 calls lacking `--` when a TemplateVM/StandaloneVM sets a leading-dash `boot-mode.default-user`, without crossing into dom0 code execution.

---

### Secondary non-cross-boundary defects observed in `qrexec-client.c` (recorded for completeness; not cross-boundary security leads)

1. **`qrexec-client.c:383-393, 423` (NULL dereference in `handshake_and_go` on failed `-l` command, `r44` only)**:
   - When `-l local_cmdline` fails in `parse_qubes_rpc_command()` (`:386`, setting `prepare_ret = QREXEC_EXIT_PROBLEM`) or `prepare_local_fds()` (`:389`, returning `-1`/`-2`), `main()` destroys `command` (`:392`), proceeds to initialize vchan and wait for the VM, and calls `handshake_and_go(&params, NULL)` (`:423`). In `r44`, `handshake_and_go()` (`qrexec-daemon-common.c:577-579`) dereferences `cmd->cmdline` (`NULL->cmdline`) in `handle_failed_exec()` whenever `params->prepare_ret != 0`, crashing `qrexec-client` with SIGSEGV. (In `r43`, `handle_failed_exec()` did not take `cmd->cmdline`.) Not a cross-boundary security lead because `-l` is only supplied by trusted dom0 callers (e.g. `qubes-input-sender` or dom0 CLI). Cross-referenced with `ADV:31-MEDIUM` Bug 6 (which reported the same `cmd->cmdline` NULL deref on the `run_qrexec_to_dom0` path, where `command` is `NULL`).
2. **`qrexec-client.c:231` (unchecked `strdup` on `--socket-dir`)**:
   - Uses `strdup(optarg)` instead of `xstrdup(optarg)`; on OOM `socket_dir` becomes `NULL` and is dereferenced in `connect_unix_socket()`. Local dom0 OOM only.
3. **`qrexec-client.c:360-365, 425-428` (`-k` ignored on VM->VM `-c` path)**:
   - Deprecated 5-arg `qrexec-policy-exec` passes `-EWkd <uuid> -c ...` for disposable targets (`qrexec_policy_exec.py:318`), but `qrexec-client.c:360-365` calls `qrexec_execute_vm()` and returns without running the `if (kill && domname) qubesd_call(..., "admin.vm.Kill", ...)` block at `:425-428`, and `qrexec_execute_vm()` only kills targets starting with `"@dispvm:"` (not `"uuid:..."`). Deprecated path not used by default `qrexec-daemon`.
4. **`qrexec-client.c:107` vs `:175` (usage text default timeout mismatch)**:
   - `usage()` states default connection timeout is `5s`, while `connection_timeout` defaults to `10` seconds at `:175`.
