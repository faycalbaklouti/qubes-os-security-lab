# A GUI domain with read-only global permissions sees the names and activity of qubes outside its scope

Two global Admin API reads return system-wide results even though policy limits the GUI domain to managing its own qubes. On stock Qubes OS 4.3.2, `admin.vm.Stats` streamed the CPU and memory use of six qubes outside the scope of `sys-gui`, and `admin.pool.volume.List` returned the 42 volume names of the storage pool, one or more per qube, `vault` included. It read nothing from the volumes of those qubes and changed nothing. The [advisory](../../advisories/02-outside-threat-model-worth-fixing/89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes.md) has the check, the workaround and the fix state.

## Setup

- A private Qubes OS 4.3.2 system in KVM. KSM (kernel samepage merging) was on at the host; no claim here depends on timing or memory. dom0 `boot_id` `0f07d9e6-2e68-42df-b0ed-bdef465f7ae0`.
- dom0 packages: `qubes-core-dom0` 4.3.53-1.fc41, `qubes-core-qrexec-dom0` 4.3.15-1.fc41, `qubes-core-admin-client` 4.3.36-1.fc41, `qubes-mgmt-salt-dom0-virtual-machines` 4.3.19-1.fc41, `salt` 3007.15-2.fc41, `xen-hypervisor` 4.19.6-7.fc41 ([setup.log](setup.log), [prep2.log](prep2.log)).
- `sys-gui` was set up with the shipped `qvm.sys-gui` state and the pillar value `admin-global-permissions: ro`, then made the default GUI qube with `qvm.default-guivm`. `sys-audio` was set up with `qvm.sys-audio` and `qvm.default-audiovm`. [setup.log](setup.log) ends with the policy files the states wrote:

```text
== /etc/qubes/policy.d/include/admin-global-ro
!include include/admin-global-rwx
sys-gui @adminvm allow target=dom0
sys-gui @tag:guivm-sys-gui allow target=dom0
sys-gui sys-gui allow target=dom0
== /etc/qubes/policy.d/include/admin-local-rwx
sys-gui @tag:guivm-sys-gui allow target=dom0
sys-gui sys-gui allow target=dom0
```

- Every other qube got `guivm=dom0` and `audiovm=dom0`, so only `gui-app-1`, `gui-app-2` and `gui-dvm` kept the `guivm-sys-gui` and `audiovm-sys-audio` tags ([prep2.log](prep2.log), the `qvm-ls` table).

## What was run

[events_probe.sh](events_probe.sh) ran as root in dom0 on 13 December 2026, from 16:00:08 to 16:04:29 UTC. In each of `sys-audio` and `sys-gui` it started three listeners with `qrexec-client-vm`: `admin.Events` on `dom0`, `admin.Events` on `gui-app-1`, and `admin.vm.Stats` on `dom0`. While they ran, dom0 changed a feature, a tag, the kernel options, the label, a firewall rule and the notes of `vault`, restarted `other-app`, started `vault` and ran a command in it, ran a disposable of `other-dvm`, set and reset the global `default_dispvm`, and changed the net qube of the in-scope qube `gui-app-1`. Each listener's stream was copied back to dom0 and parsed by [scan_events.py](scan_events.py), which counts the events that name a qube outside the listener's scope and checks every stream for a secret marker planted on the out-of-scope qubes. Console output: [events-probe.log](events-probe.log); parsed result: [events-scan.txt](events-scan.txt).

At 16:45 UTC, inside `sys-gui`:

```sh
qrexec-client-vm dom0 admin.pool.volume.List+vm-pool </dev/null | tr '\0' '\n'
```

The [response](f03-pool-volume-list-sys-gui.log) starts with `0`, the qubesd success code.

## What the logs show

| Call, from inside | Result | Where |
|---|---|---|
| `admin.vm.Stats` on `dom0`, from `sys-audio` | `Request refused` | [events-sys-audio-ev-stats.err](events-sys-audio-ev-stats.err) |
| `admin.vm.Stats` on `dom0`, from `sys-gui` | 625 events, 53,201 bytes. 439 of them are `vm-stats` events about six running qubes outside the scope of `sys-gui`: `vault` 26, `other-app` 81, `restore-mgmt` 83, `sys-audio` 83, `sys-firewall` 83, `sys-net` 83. Each carries `memory_kb`, `cpu_time` and `cpu_usage`. | [events-sys-gui-ev-stats.txt](events-sys-gui-ev-stats.txt), counted in [events-scan.txt](events-scan.txt) under `sys-gui stats` |
| `admin.Events` on `dom0`, from either | 73 events each, none about `vault` or `other-app`; the 20 events that name a qube outside the scope are explained below | [events-sys-gui-ev-dom0.txt](events-sys-gui-ev-dom0.txt), [events-sys-audio-ev-dom0.txt](events-sys-audio-ev-dom0.txt) |
| `admin.Events` on `gui-app-1`, from either | 11 events, all about that qube | [events-sys-gui-ev-gui-app-1.txt](events-sys-gui-ev-gui-app-1.txt), [events-sys-audio-ev-gui-app-1.txt](events-sys-audio-ev-gui-app-1.txt) |
| `admin.pool.volume.List+vm-pool` on `dom0`, from `sys-gui` | 42 volume names, one `private` volume for every qube on the system and `root` and `volatile` volumes where they exist, among them `qubes_dom0/vm-vault-private`, `qubes_dom0/vm-personal-private`, `qubes_dom0/vm-work-private`, `qubes_dom0/vm-anon-whonix-private` and the volumes of the out-of-scope test qubes | [f03-pool-volume-list-sys-gui.log](f03-pool-volume-list-sys-gui.log) |

[events-scan.txt](events-scan.txt) reports `secret_marker_present: false` for every stream.

The 20 `admin.Events` entries naming out-of-scope qubes fall into three groups. Policy maps the system-wide `default_dispvm` change to `@adminvm`. The net qube change of `gui-app-1` is that qube's own setting. The rest are the disposables of `other-dvm`, which carry the stale tags of [QubesOS/qubes-issues#11371](https://github.com/QubesOS/qubes-issues/issues/11371) ([proof](../QubesOS__qubes-issues__11371__limited-gui-domain/README.md)).

First five parsed statistics lines:

```text
(app) connection-established
dom0 vm-stats memory_kb=4177920 cpu_time=4247457 cpu_usage=0 cpu_usage_raw=0
sys-net vm-stats memory_kb=1007660 cpu_time=2478894 cpu_usage=0 cpu_usage_raw=0
sys-firewall vm-stats memory_kb=4079672 cpu_time=3691467 cpu_usage=0 cpu_usage_raw=0
sys-gui vm-stats memory_kb=598072 cpu_time=3084620 cpu_usage=0 cpu_usage_raw=0
```

## Why

The default policy puts `admin.vm.Stats` and `admin.pool.volume.List` in the global read group, so a GUI domain with `admin-global-permissions: ro` may call them on dom0 ([`generate-admin-policy`](https://github.com/QubesOS/qubes-core-admin/blob/d092db8bd99f77b08eefa6e63e39b3313c26db34/qubes-rpc-policy/generate-admin-policy), [the two methods](https://github.com/QubesOS/qubes-core-admin/blob/d092db8bd99f77b08eefa6e63e39b3313c26db34/qubes/api/admin.py#L816-L819)). `admin.vm.List` and `admin.Events` are in the same group, but the admin extension filters their answers per qube: a caller gets only the qubes the policy lets it call that service on ([ext/admin.py on release4.3](https://github.com/QubesOS/qubes-core-admin/blob/d092db8bd99f77b08eefa6e63e39b3313c26db34/qubes/ext/admin.py#L95-L135)). On release4.3 there is no such filter for `admin.vm.Stats` or `admin.pool.volume.List`. Upstream `main` added one for `admin.vm.Stats` in [4c9e3d0b](https://github.com/QubesOS/qubes-core-admin/commit/4c9e3d0b7ea1f9642102f4ceffbb80d68ffdaa76) (12 October 2026, "a qube gets the stats of the qubes the policy allows admin.vm.Stats to"); `main` at [fb2b66d8](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/ext/admin.py) (16 December 2026) still has none for the volume list.

## Not tested

- The stats call on a dom0 built from `main`, where it is filtered. The verdict for `main` rests on reading [4c9e3d0b](https://github.com/QubesOS/qubes-core-admin/commit/4c9e3d0b7ea1f9642102f4ceffbb80d68ffdaa76).
- `sys-gui-gpu` and `sys-gui-vnc`. Their states use the same policy macro as `sys-gui`, with their own name.
- The advisory's workaround, based on policy rules.
- `admin.pool.volume.List` on pools other than the default `vm-pool`.

## Names

The logs use role names for the test qubes and shortened paths for the audit's own files, and are otherwise as recorded. `gui-app-1`, `gui-app-2` and `gui-dvm` are the three qubes that `sys-gui` and `sys-audio` may manage. `other-app`, `other-dvm`, `other-net` and `other-template` are test qubes outside that scope, assigned to dom0. `restore-mgmt`, `restore-target`, `restored-app` and `restore-storage` belong to the backup restore tests of the same audit. `vault`, `personal`, `work`, `untrusted`, `anon-whonix` and the templates are the qubes of the default installation. `old-test-1` to `old-test-6` are halted qubes that earlier tests left in the lab image.

Models used: finding by Claude Opus 5.5, with Gemini 4 Neon for the audit's own report, verification against the sources of release4.3 and main by Gemini 4 Neon, this page and the check of its numbers against the logs by Claude Fable 5.1, review of this page by GPT 6.3 Astra.

Written with AI assistance: the runs, the source reading and this page are the work of the models named in the line above, and no person checked them.
