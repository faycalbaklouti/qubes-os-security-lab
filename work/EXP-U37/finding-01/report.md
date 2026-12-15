# EXP-U37-01: non-SecureDrop qubes can start and use sd-viewer disposables

Any qube that is not part of SecureDrop Workstation can ask for a disposable with `@dispvm`. On a default install that disposable is an sd-viewer disposable, tagged `sd-journalist` and `sd-workstation`. The calling qube can run commands in it, and from there write lines into sd-log. The deny rules in `32-securedrop-*.policy` (`@anyvm @tag:sd-journalist deny`) were written to stop exactly this kind of entry from outside qubes, but `@tag:` never matches `@dispvm` targets, so the request falls through to Qubes' `90-default.policy` (`@anyvm @dispvm allow`).

## Why it happens

- `securedrop_salt/sd-viewer.sls` runs `qubes-prefs default_dispvm sd-viewer` ("a better default than the stock fedora-XX-dvm in case someone creates their own VMs").
- Every stock qube without its own `default_dispvm` inherits it. In the lab that is sys-net, sys-whonix, the default AppVMs and the templates (`poc/default-dispvm-listing.log`: `qubes-prefs default_dispvm` is `sd-viewer`, and the `qvm-ls` listing shows who inherits it).
- qrexec resolves `@dispvm` from the caller's `default_dispvm`, and `@tag:sd-journalist` only matches named qubes, so none of the SecureDrop deny rules apply to the request.

## Attacker and impact

- Attacker: code execution in any non-SecureDrop qube, for example sys-net. An unprivileged user is enough.
- Gained: code execution in a fresh sd-viewer disposable, which has no network and holds no submissions or keys. The policy matrix shows that the only right a viewer disposable has beyond a stock qube's is `securedrop.Log` to sd-log (`poc/matrix-diff.txt`).
- Net effect: an outside qube can forge or flood sd-log entries and spend memory and CPU on disposables. A malicious document opened in sd-viewer already has the same rights, so this is a policy-intent bypass, not a new path to submissions or keys. Suggested tag `[bug:low]`.

## Evidence (live, nested Qubes OS 4.3.2, private lab u37 on aws3, KSM on at L0, dom0 boot_id 1f6c21dd-06de-44a9-ad55-9ae76486add6)

From `poc/03-attacker-non-sdw-dispvm.log` (throwaway AppVM `e2e-u37-nonsdw`, template fedora-44-xfce, no network):

```
default_dispvm of e2e-u37-nonsdw: sd-viewer
Direct e2e-u37-nonsdw -> sd-log securedrop.Log: rc=126 out='' err='Request refused\n'
Pivot e2e-u37-nonsdw -> @dispvm qubes.VMShell -> sd-log: rc=0
PIVOT_HOST=disp1217 UID=1000
VM_CONFIG_MIME=sd-viewer
SD_LOG_RC=0
```

The marker line reached sd-log at `/home/user/QubesIncomingLogs/disp1217/syslog.log:27`, and qrexec-policy-daemon logged `qubes.VMShell+: e2e-u37-nonsdw -> @dispvm: allowed to @dispvm:sd-viewer`.

## Patch (prototype)

`patch/01-dispvm-tag-policy-denies.patch` adds `@anyvm @dispvm:@tag:<tag> deny` next to each existing `@anyvm @tag:<tag> deny` line in the three `32-` policies, with a test in `tests/test_rpc_policy.py`. A smaller alternative for the maintainers is to stop setting the global `default_dispvm` to sd-viewer (sd-app already sets its own). That changes behaviour for users' own qubes, so it is their call.

## Verification of the patch (live, same lab, `poc/verify-finding-01.log`)

| Arm | `e2e-u37-f01-atk` -> `@dispvm` qubes.VMShell | marker in sd-log | matrix: non-SDW VMShell entries to sd-viewer |
|---|---|---|---|
| before (stock policy) | rc=0, ran in disp8544 | found (`QubesIncomingLogs/disp8544/syslog.log:614`) | 21 |
| patched | rc=126 `Request refused` | not found | 0 |

Must keep working with the patch: sd-app's `qvm-open-in-vm --view-only @dispvm:sd-viewer` was accepted (`OPEN_RC=124`, meaning the viewer opened and the 20-second timeout ended the wait). `rpm -V securedrop-workstation-dom0-config securedrop-admin-dom0-config` was clean after the stock files were restored.

Not run: the reverted arm and the sd-devices open check. sd-devices didn't finish booting in the nested lab within the 900-second limit (the same boot problem the USB daemon logged), and the script stopped there. The before arm ran on the same stock files that the restore put back, and `rpm -V` confirms them.

## Reporting

SecureDrop's `SECURITY.md` asks for private reports to security@freedom.press and forbids public vulnerability issues. This is hardening, so it stays tracker-only unless the orchestrator sends it there. The patch was written in this lane by Gemini 4 Neon and Claude Opus 5.5, not by Fable, so it needs a Fable rewrite and a cross-family review before any submission.
