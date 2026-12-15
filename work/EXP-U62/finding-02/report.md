# EXP-U62-02: `qubes-vm-update --no-progress` loses stderr on `release4.3` and duplicates stdout+stderr on `main` when a command exits non-zero (`[bug:low]`, tracker-only)

## Summary

When `qubes-vm-update` runs with `--no-progress --show-output` and the update agent exits with a non-zero status, `QubeConnection._run_command_and_wait_for_output()` corrupts the captured streams:

- On `release4.3` (`261db2ec539d`, shipped `4.3.26`), `qube_connection.py:229-231` passes `(err.output, err.output)` from `CalledProcessError` to `ProcessResult.from_untrusted_out_err()`. Because `QubesVM.run_service_for_stdio()` puts stdout in `err.output` and stderr in `err.stderr`, stderr is completely dropped and stdout is printed twice (once as `:out:` and once as `:err:`).
- On `main` (`f2120f69f8fa`), `qube_connection.py:270-286` puts `untrusted_stdout_and_stderr[0] + untrusted_stdout_and_stderr[1]` into `CalledProcessError(..., output=...)` and then still calls `ProcessResult.from_untrusted_out_err(err.output, err.output)`, printing every stdout and stderr line twice (both under `:out:` and again under `:err:`).

## Threat-model classification

- **Kind and priority:** `[bug:low]` (non-security functional bug, tracker-only under the 14 Dec non-security stop rule).
- **Affected branches:** `QubesOS/qubes-core-admin-linux` `release4.3` (`261db2ec539d`) and `main` (`f2120f69f8fa`).

## Duplicate check

Checked `/srv/qubes-lab/tracker/docs/submissions.md`, `advisories/`, `proofs/`, `JUDGE-QUEUE/`, and `GITHUB-SNAPSHOT/`. Not previously reported.

## Live bare-metal verification

- **Environment:** Bare-metal Qubes OS 4.3.2 `perf2bm`, `boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da`, KSM off (`0`), `qubes-core-dom0-linux-4.3.26-1.fc41` vs `main` `f2120f69f8fa`.
- **Stand-in agent (`error_exit`):** Writes `OUT_ON_ERROR_LINE\n` to stdout, `ERR_ON_ERROR_LINE\n` to stderr, exits `24`.
- **Command:** `qubes-vm-update --force-update --no-progress --show-output --targets e2e-exp-u62-sa`

| Version | Exit code | Observed stdout |
|---|---|---|
| Stock `4.3.26` (`261db2ec`) | 24 | `e2e-exp-u62-sa:out: OUT_ON_ERROR_LINE`, empty `:out:`, `e2e-exp-u62-sa:err: OUT_ON_ERROR_LINE`, empty `:err:` (`ERR_ON_ERROR_LINE` lost) |
| `main` (`f2120f69`) | 24 | `OUT_ON_ERROR_LINE` and `ERR_ON_ERROR_LINE` printed under `:out:`, then BOTH printed again under `:err:` |

## Evidence files

- `poc/error_exit_noprog_show__stock_4.3.26.stdout`
- `poc/error_exit_noprog_show__main_f2120f69.stdout`
- `patch/PATCH-SPEC.md`
