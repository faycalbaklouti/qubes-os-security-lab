# finding-03: `qubes-fwupdmgr update`, `downgrade` and `update-heads` fail when their output is not a terminal

Status: tracker-only, non-security, low (shipped R4.3.2 and upstream `main`).

`FwupdUpdate.download_firmware_updates()` runs
`qvm-run --pass-io --quiet --autostart --no-shell --color-output=31 --color-stderr=31 -- <updatevm> ...` without
`--filter-escape-chars`. R4.3.2's `qvm-run` (`python3-qubesadmin-4.3.36`, `qubesadmin/tools/qvm_run.py:335-336`)
rejects `--color-output` unless escape filtering is on, and filtering only defaults to on when stdout is a terminal.
So the firmware download aborts with `qvm-run: error: --color-output must be used with --filter-escape-chars`
whenever the command's output goes to a pipe or a file (scripts, logging, Salt). Run from a terminal it works.
The metadata step is not affected: `run_cmd` in the same file already passes `--filter-escape-chars`.

Evidence (`poc/qvm-run-arms.txt`, live on a nested R4.3.2 dom0, halted template, `--no-autostart` so nothing starts):

| Arm | Result |
|---|---|
| shipped flags, output to a pipe | `qvm-run: error: --color-output must be used with --filter-escape-chars`, rc 2 |
| + `--filter-escape-chars`, output to a pipe | passes the option check (rc 1 only because the template is halted) |
| shipped flags, output to a terminal | passes the option check |

The same failure inside the real download step (upstream `main`, pipe): `../finding-01/poc/matrix-run2.log`, `Firmware download failed.`

Fix: add `"--filter-escape-chars"` to `cmd_firmware_download` (one line, same in the shipped and upstream file).
No user report found on qubes-issues or fwupd.
