# Audit Summary: Chunk Q44-G-0039

- **Chunk**: `Q44-G-0039` (`tree: r44`, `class: G`, 611 lines)
- **Files audited**:
  - `qubes-core-qrexec/libqrexec/process_io.c:1-407` (identical in `r43`)
  - `qubes-core-qrexec/libqrexec/qrexec.h:1-204` (identical in `r43`)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (`PI_PROVIDER=ai-gateway`, `PI_MODEL=gemini/gemini-4-neon`, `PI_REASONING_LEVEL=xhigh`)

## Function Counts (`LEDGER.tsv`)
- **Total functions / blocks**: 6
- **clean**: 4 (`close_stdio`, `close_stderr`, `process_io`, `qrexec.h:<header-defs>`)
- **lead**: 2 (`handle_vchan_error`, `qrexec_process_io`)
- **unreachable**: 0
- **not-built**: 0
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0039 LEDGER.tsv` -> `OK Q44-G-0039 rows=6` (exit 0)

## Leads by Confidence (`FINDINGS.md`, 4 leads total: 3 new, 1 known unfixed duplicate)

### High confidence (1)
- **LEAD Q44-G-0039-01** (`qubes-core-qrexec/libqrexec/process_io.c:404`, **new**, affects `r44` & `r43`): Unvalidated 32-bit `remote_status` from `MSG_DATA_EXIT_CODE` masks non-zero `local_status` failures into exit status `0` via non-zero multiples of 256 (e.g., `256` -> `256 & 0xff == 0`), allowing a compromised target qube to trigger `rm -rf` of source files in `qvm-move` / `qvm-move-to-vm.gnome` even when `qfile-agent` fails or the user cancels, and breaking exit/early-close logic on negative 32-bit values.

### Medium confidence (2)
- **LEAD Q44-G-0039-02** (`qubes-core-qrexec/libqrexec/process_io.c:37`, **new**, affects `r44` & `r43`): Peer-triggerable `handle_vchan_error()` calls `exit(1)` directly on any malformed 8-byte vchan header, bypassing `qrexec-client -k` domain kill (`admin.vm.Kill`), skipping `waitpid(local_pid)` (orphaning local children), and leaving inherited dom0/VM stdio descriptors (`fd 0`/`fd 1`) stuck in `O_NONBLOCK`.
- **LEAD Q44-G-0039-03** (`qubes-core-qrexec/libqrexec/process_io.c:349`, **new**, affects `r44` & `r43`): Early `MSG_DATA_EXIT_CODE` when a caller passes `-p`/`--prefix-data` closes `stdout_fd` (`-1`) without clearing `prefix.len`, causing `handle_input_v2(vchan, -1, ...)` to send `prefix` after EOF and then fail `read(-1)` with `EBADF`, aborting via `handle_vchan_error` (`exit(1)`).

### Low confidence (1)
- **LEAD Q44-G-0039-04** (`qubes-core-qrexec/libqrexec/process_io.c:171`, **known duplicate of EXP-U21**, still unfixed in `r44` & `r43`): `close_stdin()` omits `buffer_free(stdin_buf)`, leaving `buffer_len(stdin_buf) > 0` permanently after `stdin_fd` closes, disabling vchan-disconnect exit at line 246 and hanging `qrexec_process_io()` indefinitely in 10 s `ppoll()` loops.
