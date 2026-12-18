# qubes-issues#11392: install.sh of qvm-create-windows-qube with a mocked dom0

An attacker who controls the GitHub repository that the installer clones, or a spoofed copy of it, can get unsigned code into dom0 without a maintainer key ([QubesOS/qubes-issues#11392](https://github.com/QubesOS/qubes-issues/issues/11392)). The installer checks the signature of the signed 2019 root commit, but it copies the script from `HEAD` into dom0. A user who reads the output sees "Good signature" either way.

The tests ran the real `install.sh` with real git and gpg and mocked `qvm-*` commands, outside dom0, before and with an earlier version of the fix.

As of 18 December 2026 the issue and its fix, [QubesOS/qvm-create-windows-qube#102](https://github.com/QubesOS/qvm-create-windows-qube/pull/102), are open. The fix was revised to one changed argument: the check of the commit it installs. The live dom0 runs are in the [first record of #102](../QubesOS__qvm-create-windows-qube__102/README.md) and the [record of the revision](../QubesOS__qvm-create-windows-qube__102-revision/README.md).

## Result

| Case | Before the fix | With the fix |
|---|---|---|
| unsigned commit on top of the signed history | exit 0, the payload is installed | exit 1, nothing installed |
| signed `HEAD` | exit 0, installed | exit 0, installed |

Installed means the mock dom0 copy step wrote the script into the harness. On a real dom0 that step puts it in `/usr/bin`, as the [record of the revision](../QubesOS__qvm-create-windows-qube__102-revision/README.md) shows.

The tested fix also changed two error paths omitted from the revision:

| Case | Before the fix | With the fix |
|---|---|---|
| verification fails | the resources qube keeps its net qube | the net qube is removed again |
| the policy step fails | one stale allow rule is left | no rule is left |

The policy case gave the same results with the current layout and the R4.0 file. The first case before the fix, from `pre-qubes.log`:

```text
pre unsigned-head: exit=0 netvm=empty test_payload_installed=yes
```

The same case with the fix, from `post-qubes.log`:

```text
post unsigned-head: exit=1 netvm=empty test_payload_installed=no
```

The HEAD of the QubesOS repository at that time, `3da35c5`, has a good signature from Marek Marczykowski-Górecki's Qubes OS signing key, so the fixed check passes on it. A second repository, labelled `Arkenoi` in the log, fails the check at its HEAD `12900c88` (exit code 1).

## Files

The files are unchanged copies from the test run. Only lab host names, addresses and instance IDs would have been replaced.

- [`pre-qubes.log`](pre-qubes.log), 451 bytes: all cases before the fix
- [`post-qubes.log`](post-qubes.log), 456 bytes: all cases with the fix
- [`upstream-signature-checks.log`](upstream-signature-checks.log), 624 bytes: the signature check on the two real repositories
- [`test_qvm_create_windows_qube.sh`](test_qvm_create_windows_qube.sh), 7951 bytes: the test script with the mocked `qvm-*` commands

Written with AI assistance: AI agents ran these tests, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
