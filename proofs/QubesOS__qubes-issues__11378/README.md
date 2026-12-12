# qubes-issues#11378: policy.RegisterArgument re-run (container with /run/qubes/policy.d, and a live dom0)

The earlier "before" run failed on `main` only because the container had no `/run/qubes/policy.d`.
This run fixes that and adds a live run on bare-metal Qubes OS 4.3.2.

Tested code: `QubesOS/qubes-core-qrexec` `main` at `af105736920a03d5ad1baa4c0406c67578404d20`
(unchanged upstream on 12 Dec 2026) and PR #262 head `b63afa9a2d76de296d94ea4f9cca67c1c0a33b1f`.

## Results

| Run | main / stock | PR #262 |
|---|---|---|
| New test, container, `/run/qubes/policy.d` present (Fedora 41 and 44) | fails at the token check: `Failed: DID NOT RAISE <class 'SystemExit'>` after the log line `u2f.Authenticate+injected: work → sys-usb KEYHANDLE1 argument allowed` | `11 passed` (all of `qrexec/tests/policy/admin.py`) |
| Real script called directly in the container (env vars + stdin, like qrexec) | service `u2f.Authenticate+injected`, `*` and empty are written and the policy no longer parses (`PolicySyntaxError`); targets `@anyvm` and `dom0` are written and parse | all five refused (`exit=1`, no file written) |
| Real script under `umask 0077`, container | file mode `0o600` | file mode `0o664` |
| Live: a qube calls `policy.RegisterArgument+e2e.QIfix` through qrexec on a real dom0 | file created `-rw------- user:user` | file created `-rw-rw-r-- user:qubes` |

The live 0600 comes from qrexec itself: `qrexec-daemon.c` sets `umask(0077)` and the dom0 service runs as
`user`, so the stock script creates `60-registered-arguments.policy` as `0600 user:user` with no admin
change to the umask.

## What was not tested live

The malformed-token cases were not run on the live dom0: a bad line in `/etc/qubes/policy.d` makes the whole
policy fail to parse, which would deny every qrexec call on that shared host. They were run with the real
script in the container (table row 2). In the live run, the qube's request for target `dom0` was refused by
qrexec policy (`Request refused`, exit 126) before the service ran, so the `dom0`-target check in the PR is
not reachable with the rule used here. A malformed service name only reaches the script when a policy rule
allows `policy.RegisterArgument` with such an argument; the shipped policy denies `policy.RegisterArgument *`
and only allows specific arguments.

## Environment

- Container: Fedora 41 (Python 3.13.9, pytest 8.3.4) and Fedora 44 (Python 3.14.10, pytest 8.4.2), `--network=none`,
  `mkdir -p /run/qubes/policy.d` before the "present" runs. Commands: `run.sh`, `probe.py`, `Containerfile.f4*`.
- Live: bare-metal Qubes OS 4.3.2, Xen 4.19.6 (`xen-4.19.6-7.fc41`), dom0 kernel 6.18.64, `qubes-core-qrexec-dom0-4.3.15-1.fc41`
  (its `policy.RegisterArgument` differs from `main` only in the argument length and allowed characters).
  KSM off. Throwaway qubes `e2e-qifix-be` (caller) and `e2e-qifix-fe` (named frontend), own policy file
  `29-e2e-qifix.policy`. The PR's script was installed over the stock one for the "after" run and the stock
  file restored afterwards (`sha256` `e56e3267…` before and after, `rpm -V` shows only the mtime).
  Script: `live-bare-metal.sh`; versions: `bare-metal-env.txt`.

## Files

- `container-f41.log`, `container-f44.log`: full container runs (sections A to E).
- `live-bare-metal.log`: full live run, stock then PR, then restore.
