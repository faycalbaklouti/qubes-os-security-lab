# Updates tray: mixing qube objects and qube names in its sets is not a bug

The claim was that the updates tray of qubes-desktop-linux-manager mixes qube objects and names, so deleted or up-to-date qubes stay in its lists. In qubesadmin, a `QubesVM` and its name compare equal and have the same hash, so either matches the other in a set. A live check against a real qube, with the 4.3.26 and the `main` tray code, showed every add paired with a remove.

Status: refuted, not a bug. The [audit notes](../../docs/audits/exp-u62-2026-12-15.md) list the other results.

## What the claim said

In `qui/tray/updates.py`, on both branches, two handlers add a `QubesVM` object to one set and the qube name to the other. The handler for a new qube does the reverse, and the event for a deleted qube passes a name. Without running the code, the first run inferred that membership tests and removals fail across types.

## Result

In qubesadmin, `QubesVM.__eq__()` compares the qube name with a string it is given, and `__hash__()` returns the hash of the name ([source][eqhash], the same on the release4.3 branch). The second run changed TemplateVM features and called the tray handlers with qubesadmin objects from qubesd (`logs/05-extra-checks.log`):

```text
-- tray handlers, installed 4.3.26 module
tray module: /usr/lib/python3.13/site-packages/qui/tray/updates.py
qubesadmin: /usr/lib/python3.13/site-packages/qubesadmin/__init__.py
hash(vm) == hash(name): True
name in {vm}: True | vm in {name}: True
{vm}.remove(name) -> set() | {name}.remove(vm) -> set()
1 feature_change (updates-available=1, os-eol past): vms_needing_update=['<qubesadmin.vm.QubesVM object at 0x74f1d262cf50>'] obsolete_vms=["'test-template-tmpl'"]
2 feature_change (updates-available unset, os-eol future): vms_needing_update=[] obsolete_vms=[]
3 feature_change again (needs update, EOL): vms_needing_update=['<qubesadmin.vm.QubesVM object at 0x74f1d28cb5c0>'] obsolete_vms=["'test-template-tmpl'"]
4 domain_removed(vm=<str name>): vms_needing_update=[] obsolete_vms=[]
5 domain_added(vm=<str name>): vms_needing_update=["'test-template-tmpl'"] obsolete_vms=['<qubesadmin.vm.QubesVM object at 0x74f1d28cba80>']
6 domain_removed(vm=<str name>): vms_needing_update=[] obsolete_vms=[]
```

On `main`, only the module paths and object addresses differed. Steps 1 and 3 store an object in one set and a name in the other, and steps 2, 4 and 6 still empty both sets.

## Setup

The second run used Qubes OS 4.3.2 in a KVM guest with KSM off in dom0 on 15 December 2026. The tray code came from the installed qubes-desktop-linux-manager-4.3.26-1.fc41 and from its main branch at `364dc8a94d3d`. qubesadmin came from qubes-core-admin-client 4.3.36 and from its main branch at `1fa992e94c71`. The TemplateVM `test-template-tmpl` was a throwaway clone of fedora-44-xfce. The files use a same-length substitute for the lab's qube name.

`poc/tray_check.py` calls three handlers of the tray class directly: the ones for feature changes, removed qubes and added qubes. It passes a small stand-in object with the two sets and no-op callbacks instead of a running tray, so no tray icon or notification was involved. It sets and clears the features `updates-available` and `os-eol` on the template and unsets both at the end. `poc/extra_checks.sh` runs it once for each version.

## Files

| Path | Content |
|---|---|
| [`logs/05-extra-checks.log`](logs/05-extra-checks.log) | the output for both versions, next to the other extra checks of that run |
| [`poc/`](poc/) | `tray_check.py` and `extra_checks.sh` |

[eqhash]: https://github.com/QubesOS/qubes-core-admin-client/blob/1fa992e94c714f9e32c9ca99d9c3c8ba6578ba4d/qubesadmin/vm/__init__.py#L108-L116

Models used: finding by Gemini 4 Neon, verification and text by Claude Opus 5.5.

Written with AI assistance.
