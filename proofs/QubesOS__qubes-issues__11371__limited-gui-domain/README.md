# What a GUI domain with read-only global permissions reaches through the stale tags of qubes-issues#11371

A disposable made from a disposable template assigned to dom0 keeps the default GUI and audio tags alongside its own. On this system those were `guivm-sys-gui` and `audiovm-sys-audio` next to `guivm-dom0` and `audiovm-dom0`. That is [QubesOS/qubes-issues#11371](https://github.com/QubesOS/qubes-issues/issues/11371), which was already open with its fix [QubesOS/qubes-core-admin#1014](https://github.com/QubesOS/qubes-core-admin/pull/1014) at the time of the 13 December 2026 run, so nothing new was filed. The run adds what the issue doesn't show: with the stale tags, a GUI domain limited to its own qubes could list, inspect and start such a disposable and take a clone token for its private volume. Copying the volume into one of the GUI domain's own qubes did not give it the data in this run.

## Setup

The same system as the [stats and volume list proof](../QubesOS__qubes-core-admin__limited-gui-domain-stats-and-volume-list/README.md): a private Qubes OS 4.3.2 system in KVM, `qubes-core-dom0` 4.3.53-1.fc41, `sys-gui` with `admin-global-permissions: ro` as the default GUI qube, `sys-audio` as the default audio qube, and only three qubes in their scope. dom0 `boot_id` `0f07d9e6-2e68-42df-b0ed-bdef465f7ae0`. KSM was on at the host; nothing here depends on timing or memory.

`other-dvm` is a disposable template assigned to dom0: `guivm=dom0`, `audiovm=dom0`, tags `audiovm-dom0 created-by-dom0 guivm-dom0`. Its private volume holds a marker file, `/home/user/u23-dvm-secret`.

## Run 1: the tags, and what the GUI domain may call

[f02_check.sh](f02_check.sh), log [check-stock.log](check-stock.log), 16:08 to 16:09 UTC. dom0 created a named disposable from that template and listed its tags, before and after a restart of qubesd:

```text
+ qvm-create -C DispVM -t other-dvm -l red other-disp
--- the named disposable right after creation:
audiovm             -  dom0
guivm               -  dom0
tags: audiovm-dom0 audiovm-sys-audio created-by-dom0 guivm-dom0 guivm-sys-gui 
--- after a qubesd restart (domain-load):
tags: audiovm-dom0 audiovm-sys-audio created-by-dom0 guivm-dom0 guivm-sys-gui 
```

Then the script called five Admin API services on the disposable from inside `sys-gui` and from inside `sys-audio`, through `qrexec-client-vm`, and checked whether `admin.vm.List` on dom0 showed it. `vault`, a non-disposable qube assigned to dom0, served as control.

| Call on the disposable | From `sys-gui` | From `sys-audio` |
|---|---|---|
| `admin.vm.property.Get+guivm` | `0` | refused |
| `admin.vm.tag.List` | `0`, five tags | refused |
| `admin.vm.volume.List` | `0`, four volumes | refused |
| `admin.vm.CurrentState` | `0` | `0` |
| `admin.vm.property.Get+audiovm` | `0` | `0` |
| listed by `admin.vm.List` on dom0 | yes | yes |
| control: `admin.vm.tag.List` on `vault` | `Request refused` | not run |

The `@tag:guivm-sys-gui` rules of the policy match the disposable because of the stale tag, so `sys-gui` may call on it everything it may call on its own qubes. `sys-audio` reaches only what its policy grants on `@tag:audiovm-sys-audio`.

## Run 2: start, clone token, clone

[f02_data.sh](f02_data.sh), log [data-path-stock.log](data-path-stock.log), 16:10 to 16:16 UTC. From inside `sys-gui`: `admin.vm.Start` on the disposable returned `0`, `admin.vm.volume.CloneFrom+private` returned a 32-character token, and `admin.vm.volume.CloneTo+private` with that token on the GUI domain's own qube `gui-app-1` returned `0`. Afterwards dom0 started `gui-app-1` to look for the marker file:

```text
Error: Cannot connect to qrexec agent for 120 seconds, see /var/log/xen/console/guest-gui-app-1.log for details
cat: /home/user/u23-dvm-secret: No such file or directory
RESULT: no data copied
```

`gui-app-1` returned the same `No such file or directory` after rebooting with a longer qrexec timeout. The run confirms three accepted calls, not a private volume transfer. The missing marker wasn't investigated because the issue and fix were already open.

## Not tested

- The fix of [QubesOS/qubes-core-admin#1014](https://github.com/QubesOS/qubes-core-admin/pull/1014). The [tests of that fix](../QubesOS__qubes-issues__11371-11372/README.md) and [a run of the issue's steps](../QubesOS__qubes-issues__11371-steps/README.md) are separate proofs.
- An unnamed disposable started with `qvm-run --dispvm`. The event streams of the [stats proof](../QubesOS__qubes-core-admin__limited-gui-domain-stats-and-volume-list/README.md) show two such disposables of the same template, `disp708` and `disp2842`, in the `admin.Events` stream of both `sys-gui` and `sys-audio`.
- Whether a clone through the two tokens can carry data at all in this setup.

## Names

The logs use role names for the test qubes and shortened paths for the audit's own files, and are otherwise as recorded. `other-disp` is the named disposable of the run, `other-dvm` its template (assigned to dom0), and `gui-app-1` one of the three qubes that `sys-gui` and `sys-audio` may manage.

Models used: finding and the two runs by Claude Opus 5.5, with Gemini 4 Neon for the audit's own report, the duplicate check against the open issue and pull request by Gemini 4 Neon, this page and the check of its claims against the logs by Claude Fable 5.1, review of this page by GPT 6.3 Astra.

Written with AI assistance: the runs, the duplicate check and this page are the work of the models named in the line above, and no person checked them.
