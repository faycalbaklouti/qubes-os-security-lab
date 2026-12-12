# qubesctl `disp-mgmt-*` name truncation: Whonix name collision (live, bare metal)

**Result: does not affect the default Whonix qubes; low impact otherwise. Not sent.**

`qubessalt.ManageVM.salt_call()` names the management disposable `disp-mgmt-<target>` cut to 31 characters. `whonix-workstation-18` (21 characters) and `whonix-workstation-18-dvm` both give `disp-mgmt-whonix-workstation-18`. The open question from the T6 accounting was whether a `qubesctl` run that targets both mixes up their Salt runs.

It can't, for the default pair: `qubesctl` runs all TemplateVM targets first and the other targets in a second pool (`/usr/bin/qubesctl`, "templates first"), and the first disposable is killed and removed before the second pool starts. `whonix-workstation-18` is a TemplateVM and `whonix-workstation-18-dvm` an AppVM, so their disposables never overlap.

Two targets of the same class with a common 21-character prefix do collide when run in parallel (default `--max-concurrency 4`). The second one fails cleanly with `ERROR (exception VM disp-mgmt-... already exists)` and `qubesctl` exits 1. The first target's state applies correctly, nothing is mixed up, and no disposable or policy line is left behind. Re-running with `--max-concurrency 1` works.

## Environment

Bare-metal Qubes OS 4.3.2 (KSM off in dom0), `qubes-mgmt-salt-4.2.4-1.fc41`, `qubes-mgmt-salt-dom0-4.2.4-1.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `fedora-44-xfce` with `qubes-mgmt-salt-vm-connector-4.2.4-1.fc44`, `salt-ssh-3007.15-2.fc44`. Upstream `qubes-mgmt-salt` `main` (`f3619c8`) has the same truncation and the same templates-first order.

Throwaway qubes with Whonix-length names: `e2e-t6l-workstation18` (TemplateVM clone of `fedora-44-xfce`, 21 characters), `e2e-t6l-workstation18-dvm` (AppVM on it, `template_for_dispvms`), and for the same-class case `e2e-t6l-workstation18-dvm2` (AppVM). All three truncate to `disp-mgmt-e2e-t6l-workstation18`. Their `management_dispvm` was a throwaway `e2e-t6l-mgmt-dvm` (the host has no global one). The state writes `/root/t6l-marker` with `grains['id']` and the `qubes:type` / `qubes:template` pillar values, so a mix-up would show the wrong name or type.

## Results

| Run | Command | Result |
|---|---|---|
| control A | `qubesctl --skip-dom0 --targets=<tpl> state.sls e2e-t6l.marker` | rc 0, marker `grains_id=<tpl>`, `pillar_type=template` |
| control B | same with `<tpl>-dvm` | rc 0, marker `grains_id=<tpl>-dvm`, `pillar_type=app` |
| Whonix-like pair x3 | `--targets=<tpl>,<tpl>-dvm` (default concurrency 4) | rc 0 each time; runs are sequential (template 15:25:06-15:25:21, AppVM 15:25:22-15:25:38); both markers correct |
| Whonix-like pair, `--max-concurrency 1` | same | rc 0, both markers correct |
| same-class pair x3 | `--targets=<tpl>-dvm,<tpl>-dvm2` | rc 1 each time: `<tpl>-dvm2: ERROR (exception VM disp-mgmt-e2e-t6l-workstation18 already exists)`; `<tpl>-dvm` applied and its marker is correct; no `disp-mgmt-*` qube or policy file left |

## Files

`salt-run.log` (controls and the Whonix-like pair), `salt-run2.log` (same-class pair), `t6l-salt.sh`, `t6l-salt2.sh`.

## Verdict

Closes T6 open question 5. No mixed-up states in any run. The only failure needs two non-template targets whose names share the first 21 characters, run in the same `qubesctl` call, and it fails loudly. Not worth a `QubesOS/*` submission under the "no minor PRs" request; kept here as a record.
