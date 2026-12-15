# QubesOS/qubes-core-qrexec#262: policy.RegisterArgument token checks and 0664 mode

PR head: `b63afa9a`. Tested code: the PR head's `qubes-rpc-dom0/policy.RegisterArgument`, byte for byte, in a `v4.3.15` build (`qubes-core-qrexec-dom0-4.3.15-1.fc41.l3pr262`; the PR's test-file change does not apply to 4.3 and is not part of the installed package). The installed file differs from the git blob only in the first line, which Fedora's rpmbuild rewrites from `#!/usr/bin/env python3` to `#!/usr/bin/python3` (the stock package has the same rewrite). Stock: the official `qubes-core-qrexec-dom0-4.3.15-1.fc41`. See `BUILD.md`.

Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 qrexec 4.3.15, Fedora 44 qubes. Date: 2026-12-12.

KSM: off (dom0 `/sys/kernel/mm/ksm/run` = 0 during the runs; Xen does not merge guest pages).

## What was run

Script `t262.sh`, raw output `run.log`. dom0 policy for the test (only the test qubes):

```
policy.RegisterArgument +test.L3Reg e2e-l3-reg @anyvm allow target=dom0
test.L3RegStock * e2e-l3-reg dom0 allow
test.L3RegStock * e2e-l3-reg @default allow target=dom0
test.L3RegStock * e2e-l3-reg @anyvm allow target=dom0
(same three lines for test.L3RegPR)
```

1. Real path (`t262.sh real`): from `e2e-l3-reg`, `printf L3ARG | qrexec-client-vm e2e-l3-b policy.RegisterArgument+test.L3Reg`, once with the stock package and once with the PR package installed in dom0 (the PR package was in place only for this call, under the host lock; stock reinstalled, `rpm -V` clean). The resulting `/etc/qubes/policy.d/60-registered-arguments.policy` was inspected and removed (it did not exist before).
2. Malformed tokens (`t262.sh sandbox`): writing a broken line into the real policy directory would make every qrexec call on the shared host fail until it is removed, so the stock and PR scripts (extracted from the two RPMs) were run by real qrexec calls through two dom0 services, `test.L3RegStock` and `test.L3RegPR`, that set `qrexec.POLICYPATH` to a scratch directory and then execute the unmodified script. The environment variables are the ones qrexec sets. The written file was then parsed with qrexec's own `FilePolicy` as root and as the dom0 user.

## Result

| Call from `e2e-l3-reg` (argument `L3ARG`) | Stock 4.3.15 | PR |
|---|---|---|
| real service, target `e2e-l3-b` | rule written; file `-rw------- user:user` | rule written; file `-rw-rw-r-- user:qubes` |
| target `e2e-l3-b`, service argument `test.L3Reg+X` | writes `test.L3Reg+X +L3ARG e2e-l3-b e2e-l3-reg allow`; loading the policy then fails with `PolicySyntaxError: ... service 'test.L3Reg+X' contains invalid characters: ('+',)` | refused (`invalid service name`), nothing written |
| target `dom0` | writes `test.L3Reg +L3ARG dom0 e2e-l3-reg allow` (a rule with dom0 as the source) | refused (`invalid frontend domain`) |
| target `@default` | not written (exit 1) | refused (`invalid frontend domain`) |
| valid target `e2e-l3-b` | written, parses | written, parses |

In the real policy directory a `PolicySyntaxError` stops `qrexec-policy-daemon` from loading any policy, so every qrexec call is denied until the line is removed. A qube can only cause that if a policy rule lets it call `policy.RegisterArgument` with an arbitrary argument.

On the file mode: on this system dom0 services run as `user`, so the stock file is `user:user 0600` (not root-only, as the PR text says); `user` can still read it and `qrexec-policy-graph` as `user` works with both versions. With the PR the file is `0664` and group `qubes`, like the other files in `/etc/qubes/policy.d`.

Not covered: the PR's unit tests (`qrexec/tests/policy/admin.py`) run in CI only; dom0 setups where services run as another account were not tried.
