# EXP-U1b-02: `qubes-vm-update` reads unbounded guest logs and stdout/stderr into `dom0` memory and `/var/log/qubes/` and leaks temporary archives in `dom0` `/tmp`

When `qubes-vm-update` updates a qube, `dom0` reads `/var/log/qubes/qubes-update/update-agent.log` and the agent's stdout/stderr from the target VM without any byte or line-length cap, writing the entire log output to `/var/log/qubes/update-<vm>.log` on `dom0`'s root filesystem. Every update run also leaks a `tempfile.mkdtemp()` directory containing `agent.tar.gz` in `dom0` `/tmp`.

## Threat Model & Scope

- Component: `qubes-core-dom0-linux` `4.3.26-1.fc41` (`vmupdate/qube_connection.py`, `vmupdate/agent/source/common/process_result.py`, `vmupdate/agent/source/log_config.py`)
- Boundary: Updated target VM -> `dom0` (`qubes-vm-update`)
- Attacker & configuration:
  - Default Qubes OS 4.3.2 updater (`qubes-vm-update`, used by both the CLI and `qui-updates`).
  - Compromised target VM being updated (TemplateVM, StandaloneVM, or running AppVM under default `--all` / `--apps`). In addition, `log_config.py:72-73` sets `/var/log/qubes/qubes-update/update-agent.log` to mode `0664` owned by group `qubes` inside the guest, allowing even an unprivileged non-root `qubes`-group user in a `user-sysmaint-split` VM to write arbitrary volume into `update-agent.log`.
- Severity: Low (`dom0` memory and root-disk exhaustion / `/tmp` tmpfs leak; no code execution in `dom0`; terminal escape sequences are already stripped by `ProcessResult.sanitize_output()`).

## Root Cause

1. `QubeConnection.transfer_agent()` (`vmupdate/qube_connection.py:140`) calls `arch_dir = tempfile.mkdtemp()` in `dom0` `/tmp` to build `agent.tar.gz` and never removes `arch_dir`.
2. `QubeConnection.read_logs()` (`qube_connection.py:208-215`) runs `["cat", "/var/log/qubes/qubes-update/update-agent.log"]` via `target.run_with_args()`, reading all bytes into `dom0` RAM, filtering them character-by-character in a Python list comprehension (`ProcessResult.sanitize_output()`, `process_result.py:86-94`), and writing every line to `/var/log/qubes/update-<vm>.log` (`update_manager.py:366-369`, `truncate_file=False`).
3. `_collect_stderr()` and `_collect_stdout()` (`qube_connection.py:281, 309`) call `readline()` without a byte bound and forward unlimited lines into `self.status_notifier`.
4. `init_logs()` (`vmupdate/agent/source/log_config.py:70-75`) applies `chmod(log_path, 0o664)` unconditionally, even inside the guest VM (`qname=None`) where only `root` runs the update agent.

## Verification (Before vs After)

Tested in a Fedora 41 container against shipped `qubes-core-admin-linux` `4.3.26` (`finding-02/poc/verify_finding_02.py`).

Before patch (`finding-02/poc/before.log`):
```text
=== EXP-U1b-02 defensive regression check (PRE-FIX) ===
[check 1] transfer_agent() leaked temp dirs=1
[check 2] read_logs() command=('cat', '/var/log/qubes/qubes-update/update-agent.log'), bounded_cmd=False
[check 3] sanitize_output(4 MiB) output_len=4194304, bounded=False
[check 4] _collect_stdout(3 MiB) queued_bytes=3158016, bounded=False
[check 5] guest update-agent.log mode=0o644, private=False
DEFENSIVE_INVARIANT_HELD=False
```

After patch (`finding-02/poc/after.log`):
```text
=== EXP-U1b-02 defensive regression check (POST-FIX) ===
[check 1] transfer_agent() leaked temp dirs=0
[check 2] read_logs() command=('head', '-c', '1048576', '--', '/var/log/qubes/qubes-update/update-agent.log'), bounded_cmd=True
[check 3] sanitize_output(4 MiB) output_len=1048576, bounded=True
[check 4] _collect_stdout(3 MiB) queued_bytes=1048560, bounded=True
[check 5] guest update-agent.log mode=0o600, private=True
DEFENSIVE_INVARIANT_HELD=True
```

Upstream regression suite (`work/pytest-vmupdate-post.log`): `24 passed` across `vmupdate/tests/`. Not tested end-to-end on a live Qubes host.

## Patch

`finding-02/patch/0001-vmupdate-bound-guest-log-stream-output-and-clean-up-.patch` wraps `transfer_agent()`'s archive build in `tempfile.TemporaryDirectory()`, caps `read_logs()`, `sanitize_output()`, and `_collect_stdout`/`_collect_stderr` at 1 MiB (64 KiB per `readline()`), and sets guest `update-agent.log` permissions to `0600` while preserving `0664 root:qubes` on `dom0` logs (`qname is not None`).
