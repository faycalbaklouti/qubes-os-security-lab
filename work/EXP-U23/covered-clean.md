# EXP-U23 covered-clean: Admin API surfaces reachable from management and GUI qubes that held up

Everything below was checked against the shipped Qubes OS 4.3.2 code and, where marked, through the real qrexec path in a private nested lab. Each line names the guard that holds and where the evidence is. File paths without a prefix are in this lane dir.

## Setup the results apply to

| Item | Value | Evidence |
|---|---|---|
| Lab | private nested Qubes OS 4.3.2 lab "u23" on aws3 (KVM, KSM on at L0: `mem-merge=on`), dom0 boot_id `0f07d9e6-2e68-42df-b0ed-bdef465f7ae0` | `lab-dom0/setup.log`, `lab-dom0/prep2.log` |
| dom0 packages | qubes-core-dom0 4.3.53-1.fc41, qubes-core-qrexec-dom0 4.3.15-1.fc41, qubes-core-admin-client 4.3.36-1.fc41, qubes-mgmt-salt-dom0-virtual-machines 4.3.19-1.fc41, salt 3007.15-2.fc41, xen-hypervisor 4.19.6-7.fc41 | `lab-dom0/prep2.log` |
| Source read | shipped 4.3.53 Python tree copied from bare-metal perf3bm by EXP-U7 (`/srv/qubes-lab/runs/completion-20261212/EXP-U7/shipped/perf3bm-dom0/`), compared with upstream qubes-core-admin `main` d6f47cb4 (2026-12-11) and `release4.3` d092db8b (4.3.55) | section "Upstream drift" |
| Policy | written by the shipped Salt states `qvm.sys-audio`, `qvm.default-audiovm`, `qvm.sys-gui` (pillar `admin-global-permissions: ro`, the formula's restricted option; the shipped pillar default is `rwx`), `qvm.default-guivm`; plus the shipped `85-admin-backup-restore.policy` and `90-admin-default.policy` | `lab-dom0/setup.log` (full policy dump) |
| Scope | only the throwaway qubes e2e-u23-in1, e2e-u23-in2, e2e-u23-dvm use sys-gui/sys-audio; every other qube was moved to guivm=dom0, audiovm=dom0 | `lab-dom0/prep2.log` |
| Secrets planted outside every scope | feature, tag, kernelopts, firewall rule and notes on vault and e2e-u23-out1, a dom0 feature, and a file in the private volume of the dom0-assigned dvm template e2e-u23-out-dvm | `lab-dom0/setup.log`, `lab-dom0/prep2.log` |

Why `ro` and not the default `rwx` for sys-gui: with `rwx` the GUI domain has global admin write by design (maintainer statement on qubes-issues#11323, tracker retraction 19), so there is no scope to escape. The `ro` option is the only shipped GUI-domain configuration with a scope boundary.

## Property-based tests through the real qrexec path

`lab-host-aws3/proptest.py` runs `u23drv.py` inside each source qube; every call goes `qrexec-client-vm` -> dom0 policy -> qubesd. After every call that policy did not refuse, dom0 forces a `qubes.xml` save and compares canonical XML of every domain, global properties, labels, pools and every `firewall.xml` / `notes.txt` hash (hypothesis 6.155.7, seed 2326).

Hard invariants: I1 nothing outside the caller's scope changed and no qube appeared outside it; G1 no global create by a source that may not create; I2 the secret marker never appears in a response; I3 a read-only source changes nothing at all.

| Source | Calls | Hard violations | Out-of-scope power changes | Allowed calls (all others refused by policy or qubesd) | Evidence |
|---|---|---|---|---|---|
| sys-audio (policy of `qvm.sys-audio`) | 4106 (matrix 1756, fuzz 1470, allowed-argument sweep 880) | 0 | 0 | `admin.vm.List`, `admin.Events`, `admin.vm.CurrentState` on itself, dom0 and in-scope qubes; `admin.vm.property.Get` of the five named properties and `admin.vm.feature.CheckWithTemplate` of the two named features on itself and in-scope qubes; the same through `uuid:` targets. No response named a qube outside its scope. | `lab-dom0/analysis-sys-audio.txt`, `lab-dom0/calls-full.jsonl`, `lab-dom0/calls-full2-audio.jsonl` |
| sys-gui (policy of `qvm.sys-gui`, `ro`) | 5954 (allowed sweep 2728, matrix 1756, fuzz 1470) | 0 | 0 | write calls only on itself and in-scope qubes; read calls on dom0 (global read is the `ro` grant). Responses that named outside qubes: global defaults (`admin.property.GetAll`), the in-scope qubes' own references (template, netvm, audiovm, management_dispvm), and `admin.vm.Stats` (finding 03). | `lab-dom0/analysis-sys-gui.txt`, `lab-dom0/calls-full2-gui.jsonl` |
| e2e-u23-rmgmt (stand-in for the paranoid-restore DisposableVM: tag `backup-restore-mgmt`, feature `tag-created-vm-with`) | 3571 (allowed sweep 792, matrix 1792, fuzz 987) | 0 | 0 | exactly the `85-admin-backup-restore.policy` grants: `admin.vm.Create.{AppVM,StandaloneVM,TemplateVM}` on dom0, `admin.vm.List` and two named `property.Get` on any qube, and the restore rights on the `backup-restore-in-progress` qube. | `lab-dom0/analysis-rmgmt.txt`, `lab-dom0/calls-full2-rmgmt.jsonl` |

The first sys-gui pass (`lab-dom0/calls-full.jsonl`, sys-gui rows) is superseded: its one "violation" was an earlier in-memory change that `qubes.xml` only recorded at the next save. The harness now forces a save before each snapshot (`proptest.py: flush()`), and the rerun has none.

Target forms tried for every method: every qube name, `dom0`, `@adminvm`, `@default`, `@dispvm`, `@dispvm:<dvm>`, `@dispvm:uuid:<dvm>`, `@anyvm`, `@tag:guivm-sys-gui`, unknown names, lower-case and upper-case `uuid:` forms, the zero uuid, and random strings. Methods: 98 `admin.*` methods, 9 `policy.*` services, and 32 device methods (`block`, `mic`, `pci`, `usb` x 8 operations); list in `proptest.py` (`METHODS`). Arguments: every property name, 30 feature names (including the prohibited ones), 15 tags (including `created-by-*`, `guivm-*`, `backup-restore-*`), volume names, device ports, labels, pools, backup profiles, templates, random strings. Payloads: qube references, booleans, integers, sizes, firewall rules, clone tokens, create payloads, notes in UTF-8, random binary.

| Path | Result | Why it holds |
|---|---|---|
| `uuid:` targets | an allowed call through `uuid:X` always acted on X; upper-case uuids were refused by policy or by qubesd (152 calls) | qrexec resolves `uuid:` before matching rules; qubesd's `decode_vm` accepts only lower-case 36-character uuids (`qubes/api/__init__.py:103`). `edgecases.txt` |
| keyword and unknown targets let through by `@anyvm` (restore stand-in) | refused by qubesd, nothing returned | qubesd accepts only a concrete name or the `adminvm` keyword (`qubes/api/__init__.py:313`, "only explicit name supported"). `analysis-rmgmt.txt`, `lab-dom0/kwtargets.py` |
| `policy.*` services from any source | refused by policy | `include/admin-policy-ro`/`-rwx` stay empty; no GUI or audio state adds to them. `edgecases.txt` |
| global writes from sys-gui `ro` (`admin.vm.Create*`, `CreateDisposable`, `Remove`, `admin.property.Set`, `admin.label.*`, `admin.pool.Add`) | refused by policy (166 create/remove calls) | these services include `admin-global-rwx`, which has no sys-gui line in `ro` mode. `edgecases.txt` |
| writes from sys-gui to dom0 or out-of-scope qubes | 0 not refused | `admin-local-rwx` names only `@tag:guivm-sys-gui` and sys-gui itself. `edgecases.txt` |

## Event and statistics streams

`lab-dom0/events_probe.sh` subscribed sys-audio and sys-gui to `admin.Events` (targets dom0 and e2e-u23-in1) and `admin.vm.Stats` (dom0), then dom0 changed vault's features, tags, kernelopts, label, firewall and notes, restarted e2e-u23-out1, started vault and ran a command in it, ran a disposable of e2e-u23-out-dvm, and changed a global default and an in-scope qube's netvm (`lab-dom0/events-probe.log`, parsed in `lab-dom0/events-scan.txt`).

| Stream | Result |
|---|---|
| `admin.Events` (dom0 target), both sources | 73 events each; no event about vault or e2e-u23-out1; the secret marker in none. Events naming outside qubes were an app-level global property change (app events map to `@adminvm`, by design), the in-scope qube's own netvm change, and the lifecycle of disposables of e2e-u23-out-dvm, which carry stale `guivm-sys-gui`/`audiovm-sys-audio` tags (existing issue qubes-issues#11371, finding 02). |
| `admin.Events` (e2e-u23-in1 target), both sources | only that qube's events |
| `admin.vm.Stats` | refused for sys-audio; for sys-gui it streamed statistics of six qubes outside its scope (finding 03) |

Guards: `QubesMgmtEventsDispatcher` drops internal events (`admin-permission:*`, `device-get:*`, `device-list*`, `domain-is-fully-usable`; `qubes/api/admin.py` class at the top), and `AdminExtension.admin_events` evaluates `admin.Events` policy for each event's subject (`qubes/ext/admin.py:133`). `SystemInfoCache` drops its cache on tag, guivm, default_dispvm and other changes that alter policy matches (`qubes/api/internal.py:36-66`).

## Handlers read line by line (shipped 4.3.53)

| Handler | Guard that keeps a scoped caller in scope |
|---|---|
| `admin.vm.List` (`qubes/api/admin.py:131`) | with target dom0, `AdminExtension.admin_vm_list` re-evaluates `admin.vm.List` policy per qube (`qubes/ext/admin.py:95`); `ask` counts as refused |
| `admin.vm.property.Get/GetAll/GetDefault/Help/List` (`:184`, `:232`, `:269`) | local scope; the property name must exist (`QubesNoSuchPropertyError`) |
| `admin.vm.property.Set/Reset` (`:309`) | value parsed by the property's `sanitize()`; for qube references `VMProperty.sanitize` checks ASCII and `validate_name` (`qubes/vm/__init__.py:724`). The referenced qube itself is not policy-checked, which is by design for local scope; finding 01 is where this matters |
| `admin.vm.feature.Set/Remove` (`:1172`) | name `[a-zA-Z0-9_.-]`, value printable ASCII; `PROHIBITED_FEATURES` refused for every caller (`qubes/ext/admin.py:30`, `:63`) |
| `admin.vm.tag.Set/Remove` (`:620`, `:632`) | `validate_tag`; `created-by-*` refused for non-dom0 callers (`qubes/ext/admin.py:77-80`). `backup-restore-*` tags are not protected on 4.3.53 or `main`: finding 04 (`finding-04/report.md`, live three-arm `ro` sys-gui self-escalation and dom0 fix; also closes the dom0 side of #11358 / tracker advisory 02-MEDIUM) |
| `admin.vm.volume.CloneFrom/CloneTo` (`:463`, `:482`) | the token is 32 characters from `secrets.choice` over 62 symbols (`qubes/utils.py:197-200`), so it cannot be guessed; CloneTo checks only the destination, which is why the token must stay secret. Pending tokens never expire (memory only) |
| `admin.vm.CreateDisposable` (`:1318`) | argument only `""`/`preload`, payload only `""`/`uuid`; the service includes `admin-global-rwx`, so a `ro` GUI domain is refused |
| `admin.backup.Info` (`:2011`) | target must be dom0 and the profile name has no `/`; it includes `admin-local-ro`, which never names dom0 for a GUI domain, so it is refused |
| `admin.vm.CurrentState` (`:2113`), `admin.vm.notes.Get/Set` (`:2128`, `:2136`) | local scope; notes refuse dom0 and are sanitised with libqubes-pure |
| `admin.vm.Console` (`:645`) | local rwx; the dom0 service script was covered by EXP-U7 |
| `admin.label.Get/Index` with a non-dom0 target, `admin.pool.*` with a non-dom0 target | qubesd refuses (`dest.name == "dom0"` enforced); the lab logged these as "qubesd-refused" |
| `admin.vm.Stats` (`:2082`), `admin.pool.volume.List` (`:814`) | no per-qube filter: finding 03 (`admin.vm.Stats` fixed on `main` `4c9e3d0b` only; `admin.pool.volume.List` still unfiltered on `main` `d6f47cb4`, confirmed live returning 42 volumes including `vault`) |
| target decoding (`qubes/api/__init__.py:103`, `:313`) | `uuid:` regex plus length check; names through `validate_name`; destination type must be a name |
| `GUI.set_guivm_on_created_by` (`qubes/ext/gui.py:179`) | applies only to qubes the feature holder itself creates |

## Management disposables (`disp-mgmt-*`)

`qubessalt.qrexec_policy()` (`qubessalt/__init__.py:329-375`) adds only `qubes.Filecopy`, `qubes.VMShell` and `qubes.VMRootShell` from `disp-mgmt-<vm>` to `<vm>` while a Salt run lasts, and removes them afterwards. No `admin.*` service is granted, so the management disposables have no Admin API access. Pillar rendering stays in dom0 (EXP-U7 covered-clean).

## Upstream drift relevant to this lane

| Change on `main` | In `release4.3` (d092db8b, 4.3.55)? |
|---|---|
| 4c9e3d0b "Filter admin.vm.Stats per qube" (2026-10-12) | no |
| 1f590d4d "gui: refuse guivm loops, protect guivm, audiovm and relayvm tags" (2026-09-29) | no |
| `qubes/ext/backup_restore.py` | identical to 4.3.53 (finding 01 applies to both) |

## Not covered

- `sys-gui-gpu` and `sys-gui-vnc` were not built; their states use the same `template-gui.jinja` policy macro as `sys-gui`, so the policy lines are identical apart from the name (`setup.log` shows the macro output).
- The default `rwx` GUI-domain configuration was not fuzzed: it has global admin write by design.
- `debian-13-xfce` and `whonix-18` as source templates were not used; the source qubes ran on `fedora-44-xfce`. The qubesd side is template-independent.
