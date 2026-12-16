# A vm-config value of 3,072 bytes or more makes the qube fail to start and leaves a paused domain

On Qubes OS 4.4 (development), qubesd accepts qube configuration values that QubesDB can't store. These are the `vm-config.*` features. On a halted qube, a 4,096-byte value was accepted. The next start failed with an unhandled QubesDB error. It left a paused Xen domain behind, which `qvm-ls` showed as Transient until `xl destroy` removed it. On a running qube, setting 3,072 bytes returned an error but left the feature set. A 3,071-byte value worked in both cases.

Only dom0, or a management qube allowed to set that qube's features, can set `vm-config.*`. The qube itself can't: its own `qubes.FeaturesRequest` call doesn't change `vm-config.*` (section 4c of [v1_vm_config.py.log](logs/first-run/v1_vm_config.py.log)). The tests showed no security impact: the failure stays with the qube whose configuration was set, and nothing crosses to another qube.

The error message for a config name that is too long also gives the wrong limit. It says "must not exceed 46 bytes", while the check allows 52 ([vm_config.py, lines 54-57][name]). Checking the config name only after the feature is stored is already in this tracker: [patch 1/7 of advisory 42][a42p].

## Result

| Qube | Value | Setting it | Starting the qube |
|---|---|---|---|
| running | 3,071 bytes | works, the qube reads it | (already running) |
| running | 3,072 bytes | error, but the value stays set | not tried |
| halted | 4,096 bytes | works | fails, leaves a paused domain shown as Transient |
| fresh, halted | 3,071 bytes | works | works |
| fresh, halted | none, with a 1-second qrexec timeout as a start failure | (no value) | fails, and the domain is removed |

## The decisive lines

From [the second run](logs/verification/f04.log), lines 22-42 and 69-78:

```text
>>> 3. Set 4096-byte vm-config.oversize on HALTED ver-f04 -> qvm-start crash + cancel_start orphan:
[...]
  OUT: halted_set_rc= 0 err=
[...]
$ qvm-start ver-f04  [rc=1]
  ERR: Error: Starting qube failed: ver-f04: Got empty response from qubesd. See journalctl in dom0 for details.
[...]
  OUT: ver-f04  Transient  AppVM  purple  fedora-44-xfce   fedora-44-xfce  -
[...]
  OUT: ver-f04                                     30   400     1     --p---       0.0
[...]
  OUT: Dec 14 20:13:07 dom0 qubesd[18615]: qubesdb.Error: (0, 'Error')
[...]
  OUT: Dec 14 20:13:07 dom0 qubesd[18615]:     cancelled_start = await self.cancel_start()
[...]
  OUT: Dec 14 20:13:07 dom0 qubesd[18615]:     await self.startup_task
  OUT: Dec 14 20:13:07 dom0 qubesd[18615]: qubesdb.Error: (0, 'Error')
```

The running-qube case is in lines 9-16 of the same log. `qvm-features` returned 1 for the 3,072-byte value, and reading the feature back still gave 3,073 characters with the newline.

The control on a fresh qube is in part A of [the follow-up log](logs/verification/followup.log), lines 7-45. An ordinary start failure, a 1-second qrexec timeout, ended with "Cancelling domain startup", "Complete kill" and no Xen domain. A 3,071-byte value then booted normally. Part B contains the second run's checks described in the [qubes.Log proof][log].

In the second run, the failed qube's next start with a 1-second qrexec timeout also left a paused domain (lines 88-97). Cleanup ignored return codes, so that start can't establish the cause. The control used a fresh qube.

## Cause

This is a reading of the source on `main` [fb2b66d8][main], and it matches the tracebacks above. When the qube starts, the extension writes each `vm-config.*` feature to QubesDB with no size check ([vm_config.py, lines 35-43][write]). The QubesDB daemon refuses a value of 3,072 bytes or more ([qubesdb.h, line 93][qdbmax] and [db-cmds.c, line 127][qdb] in qubes-core-qubesdb). The failed start then calls `kill()`, which waits for the startup task in `cancel_start()`. That wait raises the QubesDB error again. `cancel_start()` catches only `QubesVMError` and cancellation ([qubesvm.py, lines 1516-1529][cancel]). So `kill()` stops before it destroys the domain. `cancel_start()` came with commit [9bb1f6d8] ("Cancel startup on request for domain to stop"), which is on `main` only.

## What ran where

Qubes OS 4.4.1 (development) ran in a KVM virtual machine with `qubes-core-dom0` 4.4.1-1.96, from the 14 December 2026 image. The installed files involved here match qubes-core-admin `main` at e4f81ba1. On `main` at fb2b66d8 they are the same, except one renamed call in `qubesvm.py` (54618967) outside these lines. KSM was on in the host and off in dom0, and no result depends on timing or memory. The [lab record][lab] has the versions and hashes.

## How to reproduce

These dom0 commands are lines 6, 27, 31, 35 and 39 of [the second run](logs/verification/f04.log). Between the first two, the run started the qube, set other values and shut it down again.

```sh
qvm-create --class AppVM --template fedora-44-xfce --label purple --property netvm= --property memory=400 --property maxmem=500 --property vcpus=1 ver-f04
python3 -c 'import subprocess; p=subprocess.run(["qvm-features", "ver-f04", "vm-config.oversize", "C"*4096], text=True, capture_output=True); print("halted_set_rc=", p.returncode, "err=", p.stderr.strip())'
qvm-start ver-f04
qvm-ls ver-f04
xl list | grep ver-f04 || echo NO_XL_DOMAIN
```

The start fails. `qvm-ls` then shows Transient, and `xl list` shows a paused domain. The run cleaned up with `xl destroy ver-f04` and `qvm-features --unset ver-f04 vm-config.oversize` (lines 81-86).

## The first run

[v1_vm_config.py.log](logs/first-run/v1_vm_config.py.log) has the same size limits: 3,071 bytes worked and 3,072 failed on a running qube. It also has a 5,000-byte value on a halted qube that broke the start. [v1b_template_noninherit.log](logs/first-run/v1b_template_noninherit.log) shows that qube still Transient before the clean-up. The [audit notes][audit] list the passing `vm-config` checks in both logs.

## Not covered

- Starting a halted qube with a value of 3,072 to 4,095 bytes. The failed starts used 4,096 and 5,000 bytes, and the 3,072-byte limit comes from the running qube and the QubesDB source.
- Qubes OS 4.3. The same extension code is on `release4.3`, but no 4.3 system was run.
- Real hardware.
- A fix.

## Files

- [logs/verification/f04.log](logs/verification/f04.log): the second run.
- [logs/verification/followup.log](logs/verification/followup.log): the fresh-qube control (part A) and the qubes.Log checks (part B).
- [logs/first-run/](logs/first-run/): the first run.

The logs shorten test qube, feature and file names and omit private host names and paths. No other edits were made. The scripts aren't included. The logs show commands, return codes and output. Steps performed directly by the scripts show only a result or nothing. Lines starting with `$` ran in dom0, and `IN <qube> $` lines ran inside that qube.

[main]: https://github.com/QubesOS/qubes-core-admin/tree/fb2b66d8a11b8d11ded97decce978ce9b18c6f28
[write]: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/ext/vm_config.py#L35-L43
[name]: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/ext/vm_config.py#L54-L57
[cancel]: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/qubesvm.py#L1516-L1529
[qdbmax]: https://github.com/QubesOS/qubes-core-qubesdb/blob/ec6e82998c4a86d99ad7bd0ba1173a75c0029ba9/include/qubesdb.h#L93
[qdb]: https://github.com/QubesOS/qubes-core-qubesdb/blob/ec6e82998c4a86d99ad7bd0ba1173a75c0029ba9/daemon/db-cmds.c#L127
[9bb1f6d8]: https://github.com/QubesOS/qubes-core-admin/commit/9bb1f6d8
[a42p]: ../../patches/verified/saturation/s5-admin-salt-ansible-aem/qubes-core-admin-s5b-main.patch
[lab]: ../QubesOS__qubes-core-admin__r4.4-live-checks-2026-12-14/README.md
[log]: ../QubesOS__qubes-core-agent-linux__qubes-log-service/README.md
[audit]: ../../docs/audits/exp-u36-2026-12-14.md

Nothing on this page was checked by hand.

Models used: the finding by Gemini 4 Carbon, the second run by Gemini 4 Neon and Gemini 4 Carbon, its review by GPT 6.3 Astra, the source check, log clean-up and this page by Claude Opus 5.5, the review of the plan for these pages by GPT 6.3 Astra, and the review of this page by Gemini 4 Neon and GPT 6.3 Astra.

Written with AI assistance.
