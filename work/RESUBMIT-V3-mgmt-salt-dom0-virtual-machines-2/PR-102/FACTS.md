# Facts for the description of QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102

Written by Claude Opus 5.5 on 16 Dec 2026, after the shape round said ship. The sources are the final diff (one commit, unchanged since 14 Dec, tree af8ca7f5), the published proof page and its logs, and the repository at `main` e0836d5. Nobody has commented on or reviewed the PR.

PR title (unchanged): `Remove stale global permissions of interface qubes [sec:low]`

Proof page (all logs, commands and the full check list): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9bd0b3a83206efc010a06de472701941d034ebd0/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/README.md

Logs quoted below:
- main: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9bd0b3a83206efc010a06de472701941d034ebd0/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/run-main-4.4.0.log
- this commit: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9bd0b3a83206efc010a06de472701941d034ebd0/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/run-fix-4.4.0.log

Placement: V = visible description, T = the bold "Testing and verification" fold, F = the plain folds with the decisive lines below it, P = proof page only (leave out of the text).

## What breaks (V, first)

- An interface qube (`sys-gui`, `sys-gui-gpu` or `sys-gui-vnc`) keeps global write access to the Admin API after you lower its global permissions in pillar and apply the state again. This happens after a change from `rwx` to `ro`, and after removing the key. Salt reports success, and the old `rwx` entries stay in dom0.
- This affects users who set up an interface qube with this formula and later lower its global permissions. The pillar shipped by the formula sets `rwx`. It also happens when you remove the qube as the setup's revert steps say (`qvm-remove`) and set it up again with `ro`: the old `rwx` entries are still there (proof page, "Reverting as documented" row).

## Security grounds (V, in the first lines; the PR is tagged `sec`)

- Attacker: whoever controls the interface qube.
- What they keep: the global write services of the Admin API in dom0. They can create qubes and set global properties after the user lowered the permission.
- Boundary: interface qube to dom0. The user's lowered setting doesn't take effect, while the state run says it did.
- Precondition: the opt-in GUI domain formula, with the permission lowered or removed after the first setup. With `ro` in pillar before the first setup, the same calls are refused.
- What was shown, and on what (one clause): on Qubes OS 4.3.2 with the stock package (4.3.19-1), `sys-gui` created a qube and set a global property after the change to `ro`.

## Cause and change (V)

- Cause: the state only appends the qube's entries for the configured value to `/etc/qubes/policy.d/include/admin-global-ro` or `admin-global-rwx`. Nothing removes the entries for the other value.
- Change: the state appends the entries for the value that pillar sets, and removes the qube's entries from the other file. If pillar sets neither `ro` nor `rwx` (no key, another value, or a disabled pillar top), both sets of entries are removed. A new setup gets no global permissions in that case either, as on `main`.
- Limit a maintainer needs (V, one sentence): the state removes only lines in the exact form it writes, whoever added them. A hand-written line identical to one of them is removed too; other lines stay.
- Upgrade (V, one sentence, the commit's wording): if you already lowered the permission, apply the state once more after updating, with its pillar enabled.
- Why this way (only if it reads better with it, at most one clause): the two include files are shared configuration files from qubes-core-dom0, which hold other qubes' entries and the user's own rules. So the state removes its own lines instead of managing the whole file.

## Commit message (the text may reuse it; it is unchanged)

```
Remove stale global permissions of interface qubes

An interface qube (sys-gui and its variants) keeps global write access
to the Admin API after admin-global-permissions is lowered to 'ro' or
removed in pillar. The state only appends the qube's policy entries,
so the 'rwx' entries stay while the state run reports success. A
compromised interface qube can then still create qubes and set global
properties.

Append the entries for the value that pillar sets and remove those for
the other value. The state removes only lines in the exact form it
writes, whoever added them.

If pillar sets neither 'ro' nor 'rwx' (no key, a disabled pillar top
or another value), both sets of entries are removed. A new setup gets
no global permissions in that case either.

If you already lowered the permission, apply the state once more after
updating, with its pillar enabled.

Fixes QubesOS/qubes-issues#11416
```

## Testing and verification (T, three to five plain sentences)

- Where: Qubes OS 4.3.2 dom0, on a test system running in a virtual machine. RPMs were built from `main` (4.4.0), from this commit, and from this commit reverted, and installed one after another. The signed stock 4.3.19-1 package and this commit cherry-picked onto `release4.3` ran the same script. The state was applied with `qubesctl --dom0-only state.highstate`, the dom0 part of the documented setup.
- Before and after: the script sets up `sys-gui` with `rwx`, lowers it to `ro`, applies the state, and calls dom0 from `sys-gui`. With `main`, the stock package and the revert, the three `rwx` lines stayed, and `sys-gui` created a qube and set a global property. With this commit, and with the release4.3 build, the `rwx` lines were removed. The read calls still worked, and dom0 refused both write calls (`Request refused`).
- Normal use: all 15 checks of the script pass with this commit, and 11 fail without it. They cover a new `rwx` setup, a dry run that writes nothing, a second run with the pillar unchanged that changes nothing, removing the key, another value, a disabled pillar top, and `ro` back to `rwx`. They also cover other lines, owner and mode of the include files, the policy linter, and a qube named `sys.gui` next to `sys-gui`.
- Not tested: `sys-gui-gpu` and `sys-gui-vnc` were only rendered (they use the same macro), not set up. The in-qube part of the formula and a login to the `sys-gui` session weren't run. The 4.4.0 package ran on Qubes OS 4.3.2, not on a 4.4 system.
- Proof link: the proof page above.

## Decisive lines (F: one plain fold per run, below the testing fold)

Each block is verbatim from the log named in its fold; `[...]` marks skipped lines. The `entries for sys-gui:` lines are the test script's own count.

Fold "Before: main (4.4.0 RPM), after the change from rwx to ro" (from run-main-4.4.0.log):

```
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.highstate 2>&1 | tee /root/gui-permissions-test/2-rwx-to-ro.log; echo "exit code: ${PIPESTATUS[0]}"
[...]
Succeeded: 7 (changed=1)
Failed:    0
------------
Total states run:     7
Total run time: 879.694 ms
exit code: 0
$ qubesctl top.disable qvm.sys-gui > /dev/null
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-rwx:11:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:12:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:13:sys-gui sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:14:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:15:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:16:sys-gui sys-gui allow target=dom0
entries for sys-gui: admin-global-rwx 3, admin-global-ro 3, admin-local-rwx 2
[...]
$ printf '%s' 'name=created-from-gui label=red' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' 2>&1 | tr '\0' ' ' | sed -n 1p
0 exit code of the call: 0
dom0: qube created-from-gui exists
$ printf '%s' '6' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Set+stats_interval' 2>&1 | tr '\0' ' ' | sed -n 1p
0 exit code of the call: 0
dom0: stats_interval is 6 (was 3)
[...]
checks: 15, failed: 11
```

Fold "After: this commit (4.4.0 RPM), the same step" (from run-fix-4.4.0.log):

```
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.highstate 2>&1 | tee /root/gui-permissions-test/2-rwx-to-ro.log; echo "exit code: ${PIPESTATUS[0]}"
[...]
Succeeded: 8 (changed=2)
Failed:    0
------------
Total states run:     8
Total run time: 884.451 ms
exit code: 0
$ qubesctl top.disable qvm.sys-gui > /dev/null
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-ro:14:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:15:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:16:sys-gui sys-gui allow target=dom0
entries for sys-gui: admin-global-rwx 0, admin-global-ro 3, admin-local-rwx 2
$ printf '%s' '' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.List' 2>&1 | tr '\0' ' ' | sed -n 1p
0 dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000
exit code of the call: 0
$ printf '%s' '' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Get+default_kernel' 2>&1 | tr '\0' ' ' | sed -n 1p
0 default=False type=str 6.18.64-1.fc41exit code of the call: 0
$ printf '%s' 'name=created-from-gui label=red' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' 2>&1 | tr '\0' ' ' | sed -n 1p
Request refused
exit code of the call: 126
dom0: no qube created-from-gui
$ printf '%s' '6' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Set+stats_interval' 2>&1 | tr '\0' ' ' | sed -n 1p
Request refused
exit code of the call: 126
dom0: stats_interval is 3 (was 3)
```

Fold "Regression: this commit, the state applied again with the pillar unchanged" (from run-fix-4.4.0.log; the last line is the end of the script's result list):

```
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.highstate 2>&1 | tee /root/gui-permissions-test/3-unchanged.log; echo "exit code: ${PIPESTATUS[0]}"
[...]
Succeeded: 8
Failed:    0
------------
Total states run:     8
Total run time: 928.506 ms
exit code: 0
$ qubesctl top.disable qvm.sys-gui > /dev/null
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-ro:14:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:15:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:16:sys-gui sys-gui allow target=dom0
entries for sys-gui: admin-global-rwx 0, admin-global-ro 3, admin-local-rwx 2
[...]
checks: 15, failed: 0
```

## References (last lines, V)

- `Fixes QubesOS/qubes-issues#11416`, after the folds.

## Leave out (P or nowhere)

- How the bug was found, earlier reviews, and the history of this PR and its body.
- The stock and reverted transcripts and the release4.3 transcript: the proof page has them, and they match the main and fix runs.
- The 15 check lines, the 492 policy decisions, file hashes, build details, host details and KSM: on the proof page.
- The `DeprecationWarning` lines that Salt 3007.15 prints for its own `re.subn` call: not related to the change.
- Don't write the AI disclosure sentence: it is added after the text.
