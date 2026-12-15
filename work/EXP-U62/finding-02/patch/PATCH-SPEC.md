# PATCH-SPEC: EXP-U62-02 (`QubeConnection._run_command_and_wait_for_output` preserve separate stdout and stderr on error)

Author note: This lane ran on Gemini 4 Neon, so no submitted patch was generated.

## Owner note (`qubes-code-quality` C1.2)

1. **Owner:** `QubeConnection._run_command_and_wait_for_output()` in `QubesOS/qubes-core-admin-linux` (`vmupdate/qube_connection.py:253-289` on `main` `f2120f69`).
2. **Existing helpers and fixtures:** `ProcessResult.from_untrusted_out_err()` (`vmupdate/agent/source/common/process_result.py:62`), `vmupdate/tests/test_qube_connection.py`. Follow `qubes-code-quality/references/repos/qubes-core-admin-linux.md` (`black -l80`, `pylint-3 vmupdate`, `mypy`, `PYTHONPATH=~/core-admin-client ./run-tests.sh`).
3. **Sibling entry points:** `_copy_file_from_dom0()` (`:189-191`) already passes `CalledProcessError(proc.returncode, command, *untrusted_stdout_and_stderr)` (keeping `output` and `stderr` separate).
4. **Places to change:** `vmupdate/qube_connection.py` (`_run_command_and_wait_for_output`) and `vmupdate/tests/test_qube_connection.py`.

## Required change

In `QubeConnection._run_command_and_wait_for_output()`:
- On `main`: pass `output=untrusted_stdout_and_stderr[0], stderr=untrusted_stdout_and_stderr[1]` to `CalledProcessError(...)`, and in `except CalledProcessError as err:` call `ProcessResult.from_untrusted_out_err(err.output, err.stderr)` (instead of concatenating both into `output` and passing `(err.output, err.output)`).
- On `release4.3`: in `except CalledProcessError as err:` call `ProcessResult.from_untrusted_out_err(err.output, err.stderr)`.

## Must-keep-working list (`qubes-code-quality` C1.5)

- Exit code `100` (`EXIT.OK_NO_UPDATES`) still sets `self.status = FinalStatus.NO_UPDATES` and `result.code = 0`.
- Non-zero return codes still log `self.logger.error(str(err))` and preserve `result.code = err.returncode`.
- Both `stdout` and `stderr` remain sanitized by `ProcessResult.from_untrusted_out_err()` and bounded by `_communicate_limited()`.
