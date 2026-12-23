# QSC-02 independent correctness spot check

GPT 6.2 Sol reviewed all 32 entries against the local `r44` source: 22 agree, 6 clean-with-note, and 4 missed-defect. One of the four defects was already described in the first-pass note but left classified as clean.

`SPOTCHECK.tsv` preserves the manifest order, labels, and line ranges. The verdicts cover ordinary software behavior only. The CLI and shell findings were checked locally; the other findings are from source review. No live Qubes, GTK, or QubesDB tests were run.

## Missed defects

- `Q44-G-0050`, `<module-top>`: `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:233` gives `--path` two default entries. An explicit `--path` appends to the namespace list and takes the branch at `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:246`. The next line, `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:247`, reads `.path` on the raw `args` parameter instead. The local check reached `AttributeError` both with explicit `argv` and with `args=None`, before policy evaluation.
- `Q44-G-0051`, `main`: `qubes-core-qrexec/qubes-rpc-base/qubes.WaitForSession:38` prints “No argument is allowed” but leaves the successful `echo` as the script status. Local `/bin/sh` confirmed exit `0`. The first-pass note already identified the missing failure exit.
- `Q44-G-0051`, `wait_self_session`: `qubes-core-qrexec/qubes-rpc-base/qubes.WaitForSession:21` runs `systemctl --failed` under `set -e` without guarding its status. With stubbed commands, the script returned the saved status `3` when diagnostics succeeded and returned the diagnostic status `7` when they failed.
- `Q44-G-0061`, `qdbpy_multiread`: `qubes-core-qubesdb/python/qubesdb.c:254` treats `ENOENT` as a successful `None` return. The C client can return `NULL` for an invalid path without setting `errno` (`qubes-core-qubesdb/client/qdb-client.c:544`). If `ENOENT` is left over from an earlier operation, the binding can return `None` instead of raising. An ordinary no-match response produces an empty dictionary, not `None`. The allocation and reference cleanup paths checked out.

## Clean with notes

- `Q44-G-0043`, `PolicyAdmin._common_get`: If a non-locking editor removes the file after the regular-file check, `qubes-core-qrexec/qrexec/policy/admin.py:215` raises plain `FileNotFoundError`. The RPC wrapper takes the generic internal-error branch at `qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:68`, not the normal policy not-found branch.
- `Q44-G-0048`, `RPCConfirmationWindow._set_initial_target`: `qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:441` reports “doesn't exist” for a target absent from the filtered combo model. An existing but nonselectable domain can produce the same message. The selection itself still stays within the supplied list.
- `Q44-G-0048`, `VMListModeler.__init__`: The default `None` at `qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:59` cannot reach a usable object. Initialization calls `_create_entries`, which requires `.items()` at `qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:87`. The normal caller supplies a mapping.
- `Q44-G-0053`, `connect_to_daemon`: The Linux client ignores `snprintf` truncation at `qubes-core-qubesdb/client/qdb-client.c:117` and `qubes-core-qubesdb/client/qdb-client.c:139`. An overlength name therefore gets a socket lookup with a shortened pathname rather than a length error. The Linux daemon checks the corresponding formatting results at `qubes-core-qubesdb/daemon/db-daemon.c:614` and `qubes-core-qubesdb/daemon/db-daemon.c:621`.
- `Q44-G-0053`, `verify_path`: The Boolean validation is correct, but the early returns at `qubes-core-qubesdb/client/qdb-client.c:367` and `qubes-core-qubesdb/client/qdb-client.c:369` leave `errno` unchanged. This is the client-side condition behind the `qdbpy_multiread` finding, not a second independent defect.
- `Q44-G-0061`, `qdbpy_close`: `qubes-core-qubesdb/python/qubesdb.c:405` closes the handle without coordinating with in-flight operations on the same object. Clearing the pointer protects subsequent sequential calls. Callers must serialize close with I/O; the close docstring does not state that requirement.
