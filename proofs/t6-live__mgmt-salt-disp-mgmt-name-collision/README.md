# qubesctl `disp-mgmt-*` name truncation and the Whonix names (live, bare metal)

The default Whonix qubes are not affected, and the impact is low otherwise, so nothing was sent upstream. Two `qubesctl` targets whose names share their first 21 characters get the same management disposable name. For the default Whonix pair, `qubesctl` never runs those disposables at the same time. For two targets of the same class, the second one fails cleanly, and no Salt state is mixed up.

## The question

`qubessalt.ManageVM.salt_call()` names the management disposable `disp-mgmt-<target>`, cut to 31 characters. `whonix-workstation-18` (21 characters) and `whonix-workstation-18-dvm` both give `disp-mgmt-whonix-workstation-18`. The open question in the [not-sent accounting](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission) was whether a `qubesctl` run that targets both mixes up their Salt runs.

`qubesctl` runs all TemplateVM targets first and the other targets in a second pool (`/usr/bin/qubesctl`, "templates first"), and the first disposable is killed and removed before the second pool starts. `whonix-workstation-18` is a TemplateVM and `whonix-workstation-18-dvm` an AppVM, so their disposables never overlap.

Two targets of the same class with a common 21-character prefix do collide when run in parallel (default `--max-concurrency 4`). The second one fails cleanly with `ERROR (exception VM disp-mgmt-... already exists)`, and `qubesctl` exits 1. The first target's state applies correctly, nothing is mixed up, and no disposable or policy line is left behind. Re-running with `--max-concurrency 1` works.

## Results

`<tpl>` stands for the test TemplateVM, whose name has 21 characters like `whonix-workstation-18` (see [Environment](#environment)).

| Run | Result |
|---|---|
| control A: the template alone | rc 0, marker `grains_id=<tpl>`, `pillar_type=template` |
| control B: `<tpl>-dvm` alone | rc 0, marker `grains_id=<tpl>-dvm`, `pillar_type=app` |
| Whonix-like pair, 3 runs | rc 0 each time; the runs are sequential; both markers correct |
| Whonix-like pair, one at a time | rc 0, both markers correct |
| same-class pair, 3 runs | rc 1 each time; `<tpl>-dvm` applied and its marker is correct; no `disp-mgmt-*` qube or policy file left |

- Control A: `qubesctl --skip-dom0 --targets=<tpl> state.sls e2e-t6l.marker`. Control B: the same with `<tpl>-dvm`.
- Whonix-like pair: `--targets=<tpl>,<tpl>-dvm` with the default concurrency of 4, and once more with `--max-concurrency 1`. In the first run (`both-1`), the template ran 15:25:06-15:25:21 and the AppVM 15:25:22-15:25:38.
- Same-class pair: `--targets=<tpl>-dvm,<tpl>-dvm2`. Each run printed `<tpl>-dvm2: ERROR (exception VM disp-mgmt-<tpl> already exists)`.

## Environment

Bare-metal Qubes OS 4.3.2, with KSM (Linux memory page merging) off in dom0: `qubes-mgmt-salt-4.2.4-1.fc41`, `qubes-mgmt-salt-dom0-4.2.4-1.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `fedora-44-xfce` with `qubes-mgmt-salt-vm-connector-4.2.4-1.fc44`, `salt-ssh-3007.15-2.fc44`. Upstream `qubes-mgmt-salt` `main` (`f3619c8`) has the same truncation and the same templates-first order.

Throwaway qubes with Whonix-length names. The logs show their full names:

- `<tpl>`: TemplateVM clone of `fedora-44-xfce`, with a 21-character name.
- `<tpl>-dvm`: AppVM on it, `template_for_dispvms`.
- `<tpl>-dvm2`: AppVM, for the same-class case.

All three truncate to `disp-mgmt-<tpl>`. Their `management_dispvm` was a throwaway disposable template (the host has no global one). The state writes `/root/t6l-marker` with `grains['id']` and the `qubes:type` / `qubes:template` pillar values, so a mix-up would show the wrong name or type.

## Files

`salt-run.log` (controls and the Whonix-like pair), `salt-run2.log` (same-class pair), `t6l-salt.sh`, `t6l-salt2.sh`.

## Verdict

The only failure needs two non-template targets whose names share the first 21 characters, run in the same `qubesctl` call, and it fails loudly. A Qubes maintainer asked for no minor PRs on `QubesOS/*`, so this is not worth a submission and is kept here as a record.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
