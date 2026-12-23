# Audit Summary — Chunk Q44-G-0026

- **Chunk:** `Q44-G-0026` (`r44`, class `G`, 565 lines)
- **Files reviewed:**
  - `qubes-core-qrexec/agent/qrexec-agent.h:1-60` (1 block)
  - `qubes-core-qrexec/agent/qrexec-client-vm.c:1-348` (7 functions)
  - `qubes-core-qrexec/agent/qrexec-fork-server.c:1-157` (4 functions)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0026 LEDGER.tsv` -> `OK Q44-G-0026 rows=12` (exit 0)

## Verdict Counts

- **Total functions:** 12
- **clean:** 10
- **lead:** 0
- **unreachable:** 2 (`qubes-core-qrexec/agent/qrexec-client-vm.c:handle_vchan_error`, `qubes-core-qrexec/agent/qrexec-client-vm.c:do_exec`)
- **not-built:** 0

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

## Non-Security / Local-Only Reliability Notes (Not Leads)

1. `qubes-core-qrexec/agent/qrexec-client-vm.c:63-65` (`connect_unix_socket`): `struct sockaddr_un remote` is uninitialized on the stack and `strncpy(remote.sun_path, path, sizeof(remote.sun_path) - 1)` does not guarantee NUL termination if a local caller passes `-a`/`--agent-socket` >= 107 bytes, leading to a stack OOB read in `strlen(remote.sun_path)`. Also `socket()` failure returns `-1` unchecked by `main()`. Local-only (no production caller passes untrusted cross-boundary data to `-a` or unguarded `target_vmname`).
2. `qubes-core-qrexec/agent/qrexec-client-vm.c:248-250` (`main`): checks `isatty(1)` instead of `isatty(stdout_fd)` when `--use-stdin-socket` sets `stdout_fd = 0`.
3. `qubes-core-qrexec/agent/qrexec-client-vm.c:131` (`usage`): prints the `-s`/`--source-qube` option line to `stderr` instead of `stream`.
4. `qubes-core-qrexec/agent/qrexec-client-vm.c:328` (`main`): `strdup(argv[optind + 2])` return value is not checked before `execv()`.
5. `qubes-core-qrexec/agent/qrexec-fork-server.c:120,145-147` (`main`): `getenv("USER")` is not checked for `NULL` before `asprintf()`, and `accept() < 0` breaks out of the daemon loop without retrying on `EINTR`/`ECONNABORTED`.
