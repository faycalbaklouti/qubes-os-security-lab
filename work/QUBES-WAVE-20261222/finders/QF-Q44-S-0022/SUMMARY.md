# Audit Summary — Chunk Q44-S-0022

- **Chunk:** `Q44-S-0022` (`r44`, class `S`, `qubes-core-admin/qvm-tools/qubes-bug-report:1-228`, identical to `r43`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`thinking=xhigh`), fallback mid-session to `ai-gateway/gemini/gemini-4-carbon`

## Function Verdict Counts

| Category | Count |
|---|---:|
| Total functions | 15 |
| `clean` | 15 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **High (`0`):** none
- **Medium (`0`):** none
- **Low (`0`):** none

## Key Notes

- `qubes-bug-report` is an interactive dom0 CLI script (`/usr/bin/qubes-bug-report`) with no automatic callers in dom0.
- `get_qube_packages()` (`qubes-bug-report:53`) invokes `['qvm-run', qube_name, '--pass-io', '--no-color-output', pkg_list_cmd]` without `--filter-escape-chars`, which would expose piped guest stdout to dom0 if executed; however, placing `qube_name` before `--pass-io` causes `qvm-run`'s `argparse.REMAINDER` parser to parse `VMNAME=None, cmd=qube_name` and exit `2` locally in dom0 before contacting `qubesd` or the guest (silently caught at `:57`).
- Per-qube log files read from `/var/log/qubes/{guid,pacat,qubesdb,qrexec}.<qube_name>.log` (`:94-107,:157-164`) contain only daemon-generated messages where guest-supplied strings are sanitized to printable ASCII by `qubes-guid`, `qubesdb-daemon`, and `qrexec-daemon`.
- Three non-security functional bugs were noted in `FINDINGS.md`: `get_qube_packages()` broken `qvm-run` option order (`:53`), `get_log_file()` uncaught `FileNotFoundError` (`:161`), and `send_report()` calling non-existent dom0 `qvm-move-to-vm` with misspelled `subprocess.calledProcessError` (`:152-153`).
