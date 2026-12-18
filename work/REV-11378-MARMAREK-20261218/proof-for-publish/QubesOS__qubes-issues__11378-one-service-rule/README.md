# qubes-issues#11378: the documented one-service rule, run on 18 Dec 2026

A registration rule for one service doesn't let a qube register an argument for a service name with a plus sign. The
wildcard rule does, and then the policy stops loading. This folder holds one run of both rules in dom0 of a bare-metal
Qubes OS 4.3.2 system, for [QubesOS/qubes-issues#11378](https://github.com/QubesOS/qubes-issues/issues/11378).

## Result

| Rule in place | Register for `test.Service+x` | `qubes.GetDate` from the backend afterwards |
|---|---|---|
| `policy.RegisterArgument +test.Service backend @anyvm allow target=dom0` | `Request refused`, `exit=126`, nothing written | `exit=0`, the policy parses |
| `policy.RegisterArgument * backend @anyvm allow target=dom0` | `exit=0`, line 2 `test.Service+x +KEY2 ...` written | `Request refused`, `exit=126` |
| both policy files removed | | `exit=0` |

Under the one-service rule, the policy daemon logs the plus-sign registration as denied by the default policy:

```
qrexec: policy.RegisterArgument+test.Service+x: backend -> frontend: denied: denied by policy /etc/qubes/policy.d/90-default.policy:14
```

Under the wildcard rule, the registration goes through and the next call fails to load the policy:

```
qrexec: policy.RegisterArgument+test.Service+x: backend -> frontend: allowed to dom0
qrexec: qubes.GetDate: backend -> @default: error loading policy: /etc/qubes/policy.d/60-registered-arguments.policy:2: service 'test.Service+x' contains invalid characters: ('+',)
```

On this system the global `clockvm` setting is empty, so the dom0 `qubes.GetDate` service returns without printing a date.
An allowed call shows only `exit=0`.

## What ran

`run.sh` runs as root in dom0. It holds the test system's lock and runs `steps.txt` as the dom0 user through
`runsteps.sh`, which prints each command and then its output. Afterwards it removes the two qubes and both policy files,
whatever the steps did. The qubes on the test system had longer throwaway names. The published files use the names from the issue, backend and
frontend, and call the first policy file `30-test.policy`. They had no network qube, so no system qube started. Step 6 swaps in the wildcard rule from step 4 of the issue, and
step 7 removes both files and checks that calls work again.

## Environment

- Qubes OS 4.3.2 (R4.3) on bare metal, AMD. No other qube was running.
- dom0: `qubes-core-qrexec-dom0` 4.3.15-1.fc41, `qubes-core-dom0` 4.3.53-1.fc41, Xen 4.19.6, kernel 6.18.66-2.qubes.fc41.
- Two new AppVMs on the default template `fedora-44-xfce`.

## Not covered

- An empty service name. I checked it against the source only.
- Other rules that match any argument, such as `* *` or a legacy 4.0 policy file. I checked them against the source only.
- The fix, [QubesOS/qubes-core-qrexec#262](https://github.com/QubesOS/qubes-core-qrexec/pull/262), which has its own test record.
- What else the wildcard rule lets a qube register.

## Files

- `steps.txt`: the commands.
- `run.sh`, `runsteps.sh`: the wrapper and the runner.
- `run.log`: the commands and their output. I removed eight journal lines that came from other qubes before this run,
  and changed nothing else apart from the qube names.

Written with AI assistance: Claude Opus 5.5 ran these steps on a Qubes OS 4.3.2 test system and wrote this page, and nobody checked it by hand.
