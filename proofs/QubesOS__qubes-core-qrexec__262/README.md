# qubes-core-qrexec#262, earlier head `b63afa9a`: policy.RegisterArgument refuses malformed requests and writes its file 0664

A qube that may register policy arguments can make dom0 write a policy line that the policy parser then rejects. The service is `policy.RegisterArgument`, and its stock script doesn't check the tokens it writes. In the real policy directory such a line would stop the policy daemon from loading the rules until the line is removed. With head `b63afa9a` of [the pull request](https://github.com/QubesOS/qubes-core-qrexec/pull/262), the malformed requests are refused and nothing is written, and the file gets the mode and group of the other policy files. The malformed requests were tested in a scratch policy directory, so that the shared test host kept working.

This is a bug, not a security issue. The expected effect is that qrexec calls are denied, and only a qube that a policy rule lets call this service with an arbitrary argument can cause it. In the default policy no qube may call `policy.RegisterArgument`. Users of the U2F proxy can allow it for sys-usb, as [QSB-099](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-099-2024.txt) describes.

[QubesOS/qubes-core-qrexec#262](https://github.com/QubesOS/qubes-core-qrexec/pull/262) is open on 18 December 2026. It was revised on 16 December 2026 to head `683dcd65`, which checks each new rule with the policy parser before writing it and no longer changes the file mode. The [record of that revision](../QubesOS__qubes-core-qrexec__262-v3/README.md), which the PR description links, has its own run on bare-metal Qubes OS 4.3.2.

## Result

Every call passes the argument `L3ARG`.

| Call | Stock 4.3.15 | PR |
|---|---|---|
| 1. real policy directory, valid target qube | rule written; file mode `0600` | rule written; file mode `0664` |
| 2. valid target qube, service argument with a `+` | **broken rule written**; loading the policy then fails | refused (`invalid service name`), nothing written |
| 3. target `dom0` | **rule with dom0 as the source written** | refused (`invalid frontend domain`) |
| 4. target `@default` | not written (exit 1) | refused (`invalid frontend domain`) |
| 5. scratch directory, valid target qube (regression) | written, parses | written, parses |

In row 1 the file was `-rw------- user:user` with stock and `-rw-rw-r-- user:qubes` with the PR. The service argument of row 2 is `test.L3Reg+X`, and stock wrote `test.L3Reg+X +L3ARG <TARGET_QUBE> <CALLER_QUBE> allow`. Loading the policy then failed with `PolicySyntaxError: ... service 'test.L3Reg+X' contains invalid characters: ('+',)`. In row 3 stock wrote `test.L3Reg +L3ARG dom0 <CALLER_QUBE> allow`.

Rows 2 to 5 used a scratch policy directory.

Raw logs: [`run.log`](run.log). [`traces.md`](traces.md) holds the same traces as folded blocks.

## What was run

The test script is [`t262.sh`](t262.sh). The dom0 policy names only the test qubes. The caller's name is a placeholder:

```text
policy.RegisterArgument +test.L3Reg <CALLER_QUBE> @anyvm allow target=dom0
test.L3RegStock * <CALLER_QUBE> dom0 allow
test.L3RegStock * <CALLER_QUBE> @default allow target=dom0
test.L3RegStock * <CALLER_QUBE> @anyvm allow target=dom0
(same three lines for test.L3RegPR)
```

In the logs the name of the calling qube ends in `-reg` and that of the target qube in `-b`.

1. Real path (`t262.sh real`). The calling qube runs `printf L3ARG | qrexec-client-vm <TARGET_QUBE> policy.RegisterArgument+test.L3Reg`, once with the stock package and once with the PR package installed in dom0. The PR package was in place only for this call. Then stock was reinstalled, with `rpm -V` clean. The resulting `/etc/qubes/policy.d/60-registered-arguments.policy` was inspected and removed. It did not exist before.
2. Malformed tokens (`t262.sh sandbox`). The stock and PR scripts, extracted from the two RPMs, were run by real qrexec calls through two dom0 services, `test.L3RegStock` and `test.L3RegPR`. These set `qrexec.POLICYPATH` to a scratch directory and then execute the unmodified script. The environment variables are the ones qrexec sets. The written file was then parsed with the `FilePolicy` class of qrexec, as root and as the dom0 user.

## The file mode

On this system dom0 services run as `user`. So the stock file is `user:user 0600`, not root-only as the PR text of that head said. `user` can still read it, and `qrexec-policy-graph` as `user` works with both versions. With the PR the file is `0664` and group `qubes`, like the other files in `/etc/qubes/policy.d`.

## Versions and builds

- PR head: `b63afa9a`.
- Tested code: the `v4.3.15` build `qubes-core-qrexec-dom0-4.3.15-1.fc41.l3pr262` took `qubes-rpc-dom0/policy.RegisterArgument` from the PR head byte for byte. The change to the test file in the PR does not apply to 4.3 and is not part of the installed package.
- rpmbuild on Fedora then rewrote the first line of the script from `#!/usr/bin/env python3` to `#!/usr/bin/python3`, as it does in the stock package. So the installed file differs from the git blob only in that line.
- Stock: the official `qubes-core-qrexec-dom0-4.3.15-1.fc41`. The build is described in [`BUILD.md`](BUILD.md).
- Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 qrexec 4.3.15, Fedora 44 qubes. Date: 2026-12-12.
- KSM was off: dom0 `/sys/kernel/mm/ksm/run` was 0 during the runs, and Xen does not merge guest pages. The test measures pass or fail, not a timing or memory figure.

## Not covered

- The unit tests of the PR (`qrexec/tests/policy/admin.py`). They run in CI only.
- dom0 setups where services run as another account.

Models used: tests by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
