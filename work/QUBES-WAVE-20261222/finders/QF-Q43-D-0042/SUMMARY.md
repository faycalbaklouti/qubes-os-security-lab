# Audit Summary — Chunk `Q43-D-0042` (`r43`)

- **Chunk**: `Q43-D-0042` (`r43`, class `R43D`, `qubes-core-admin/qubes/backup.py:831-1029`, 199 lines)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Counts

| Metric | Count |
|---|---:|
| Total functions | 2 |
| `clean` | 1 |
| `lead` | 1 |
| `unreachable` | 0 |
| `not-built` | 0 |

*(Note: 1 function marked `lead` in `LEDGER.tsv` (`Backup.backup_do`) contains 2 distinct leads in `FINDINGS.md`.)*

## Leads Grouped by Confidence

### High confidence (2)
- **`Q43-D-0042-01`** (`qubes-core-admin/qubes/backup.py:883`, `Backup.backup_do`): Untrusted backup `target_vm` (`sys-usb` / backup AppVM) can deadlock dom0 `qrexec-client` and wedge `Backup.backup_do` by writing >=~192-256 KiB to `stderr` (`stderr=subprocess.PIPE` is never drained before `await proc.wait()` in `_monitor_process`, and `MAX_STDERR_BYTES = 1024` is never enforced). **New**; also present in `r44`.
- **`Q43-D-0042-02`** (`qubes-core-admin/qubes/backup.py:958`, `Backup.backup_do`): Untrusted backup `target_vm` stalling `stdin` or ignoring EOF defeats `admin.backup.Cancel` (even with open PR `QubesOS/qubes-core-admin#1024` applied), pinning up to ~1 GiB of temp chunk files in dom0 `/tmp` (`self.tmpdir`) and locking `api_admin_running_backups[profile]` indefinitely; additionally, early target exit raises unhandled `BrokenPipeError` at `os.write(write_fd, ...)` (`:887-892`) outside `try/finally`, leaking `write_fd`, `self.tmpdir` (`qubes.xml`), and `vmproc`. **Partial overlap with `#1024`/`#6537` (unfixed adversarial residual + new leak)**; also present in `r44`.

### Medium confidence (0)
- None.

### Low confidence (0)
- None.

## Non-security Functional / Reliability Note
- `handle_streams` (`qubes-core-admin/qubes/backup.py:993-1026`, verdict `clean`): omits `await stream_out.drain()` after `stream_out.write(buf)` (`:1024`), buffering up to `size_limit` (`100 MiB`) in `qubesd` RAM while `scrypt` runs its KDF and delaying `BrokenPipeError` detection until `scrypt.wait()`. Not cross-boundary exploitable because both endpoints are dom0 processes and `size_limit` is dom0-controlled.
