# qubes-issues#11378: policy.RegisterArgument re-run, in a container and on a live dom0

After a qube registers an argument for a service name with a plus sign, qrexec can no longer load its policy and refuses calls ([QubesOS/qubes-issues#11378](https://github.com/QubesOS/qubes-issues/issues/11378)). The name reaches the script only if policy allows that argument. The shipped policy allows only specific arguments. This record re-runs the tests of the fix in [QubesOS/qubes-core-qrexec#262](https://github.com/QubesOS/qubes-core-qrexec/pull/262), at its head of 12 December 2026, in containers and on bare-metal Qubes OS 4.3.2.

The earlier "before" run failed on `main` only because the container had no `/run/qubes/policy.d`.
This run fixes that and adds a live run on bare-metal Qubes OS 4.3.2.

The tested code is QubesOS/qubes-core-qrexec `main` at `af105736920a03d5ad1baa4c0406c67578404d20`, unchanged upstream on 12 Dec 2026, and the PR #262 head `b63afa9a2d76de296d94ea4f9cca67c1c0a33b1f`.

As of 18 December 2026, the issue and #262 are open. On 16 December #262 was revised to check each new rule with the policy parser. The revision leaves the file mode unchanged, so rows 3 and 4 apply only to the tested head. It has [its own record](../QubesOS__qubes-core-qrexec__262-v3/README.md), and the issue's steps were run as written on 14 December 2026 ([record](../QubesOS__qubes-issues__11378-steps-20261214/README.md)).

## Results

| Run | `main` or stock | PR head `b63afa9a` |
|---|---|---|
| 1. The new test | fails at the token check | passes |
| 2. The real script, five bad requests | all five written, three of them break the policy | all five refused |
| 3. The real script under `umask 0077` | file mode `0o600` | file mode `0o664` |
| 4. A live call through qrexec | `-rw------- user:user` | `-rw-rw-r-- user:qubes` |

1. Container, Fedora 41 and 44, with `/run/qubes/policy.d` present. On `main` the test fails with `Failed: DID NOT RAISE <class 'SystemExit'>` after the log line `u2f.Authenticate+injected: work → sys-usb KEYHANDLE1 argument allowed`. With the PR: `11 passed` (all of `qrexec/tests/policy/admin.py`).
2. The real script, called directly in the container with environment variables and stdin, as qrexec calls it. On `main` the service names `u2f.Authenticate+injected`, `*` and empty are written and the policy no longer parses (`PolicySyntaxError`). The targets `@anyvm` and `dom0` are written and parse. With the PR, all five are refused (`exit=1`, no file written).
3. The same script in the container, under `umask 0077`.
4. A qube calls `policy.RegisterArgument+e2e.QIfix` through qrexec on a real dom0, and the policy file is created with the mode shown.

The live 0600 comes from qrexec itself: `qrexec-daemon.c` sets `umask(0077)` and the dom0 service runs as
`user`, so the stock script creates `60-registered-arguments.policy` as `0600 user:user` with no admin
change to the umask.

## What was not tested live

The malformed-token cases were not run on the live dom0. A bad line in `/etc/qubes/policy.d` makes the whole
policy fail to parse, which would deny every qrexec call on that shared host. They were run with the real
script in the container (row 2).

In the live run, qrexec policy refused the qube's request for target `dom0` (`Request refused`, exit 126)
before the service ran. So the rule used here can't reach the `dom0`-target check in the PR.

A malformed service name only reaches the script when a policy rule allows `policy.RegisterArgument` with such an
argument. The shipped policy denies `policy.RegisterArgument *` and only allows specific arguments.

## Environment

The container runs used Fedora 41 with Python 3.13.9 and pytest 8.3.4, and Fedora 44 with Python 3.14.10 and pytest 8.4.2. They ran with `--network=none`, after `mkdir -p /run/qubes/policy.d` for the "present" runs. The commands are in `run.sh`, `probe.py` and `Containerfile.f4*`.

The live run used bare-metal Qubes OS 4.3.2 with Xen 4.19.6 (`xen-4.19.6-7.fc41`) and dom0 kernel 6.18.64. In its `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `policy.RegisterArgument` differs from `main` only in the argument length and the allowed characters. KSM was off in dom0, and nothing here depends on timing or memory.

Two throwaway qubes, a caller and a named frontend, used their own policy file `29-e2e-qifix.policy`. The qubes appear by role here and by names starting with `e2e-qifix` in the logs. For the "after" run the PR's script was installed over the stock one. The stock file was restored afterwards: its `sha256` was `e56e3267…` before and after, and `rpm -V` shows only the mtime. Script: `live-bare-metal.sh`, versions: `bare-metal-env.txt`.

## Files

- [`container-f41.log`](container-f41.log), [`container-f44.log`](container-f44.log): full container runs (sections A to E).
- [`live-bare-metal.log`](live-bare-metal.log): full live run, stock then PR, then restore.
- [`run.sh`](run.sh), [`probe.py`](probe.py), [`Containerfile.f41`](Containerfile.f41), [`Containerfile.f44`](Containerfile.f44): the container runs.
- [`live-bare-metal.sh`](live-bare-metal.sh), [`bare-metal-env.txt`](bare-metal-env.txt): the live run and its versions.

Written with AI assistance: AI agents ran these tests, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
