# EXP-U7: surfaces audited that held up

Scope: how the shipped qrexec services, policies, Salt states, preloaded disposables and delegated-management rules fit together on an installed Qubes OS 4.3.2. Evidence tier is named per section. "Source" means the installed file was read; file copies are in `shipped/` in this lane directory.

## Systems and versions inspected

| Where | What | Versions |
|---|---|---|
| perf3bm dom0 (bare metal, boot_id `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`) | every file in `/etc/qubes/policy.d/`, `include/`, `/etc/qubes-rpc/`, `/usr/libexec/qubes/`, `/usr/lib/qubes/`, `/srv/salt`, `/srv/pillar`, `/srv/formulas`, the `qubes`, `qrexec`, `qubessalt`, `qubesappmenus` Python packages | Qubes 4.3.2, `qubes-core-dom0-4.3.53-1`, `qubes-core-qrexec-dom0-4.3.15-1`, `qubes-core-dom0-linux-4.3.26-1`, `qubes-mgmt-salt-4.2.4-1`, `qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1`, `qubes-desktop-linux-common-4.3.1-1`, `qubes-core-admin-addon-whonix-4.3.7-1`, `qubes-core-admin-addon-kicksecure-4.3.2-1`, `qubes-gui-daemon-4.3.20-1`, `salt-3007.15-2`, Xen 4.19.6-7 |
| `fedora-44-xfce` on perf3bm (through a throwaway AppVM) | `/etc/qubes-rpc/` (50 services), `/etc/qubes/rpc-config/`, `/usr/lib/qubes/` | `qubes-core-agent-4.3.48-1.fc44`, `qubes-core-qrexec-vm-4.3.15-1`, `qubes-mgmt-salt-vm-connector-4.2.4-1`, `qubes-pdf-converter-2.2.1-1`, `qubes-img-converter-1.2.19-1` |
| main lab dom0 (nested, boot_id `7f0f933a-f290-4341-8a73-911408f32757`) | installer-generated policy (`50-config-input.policy`, `50-config-updates.policy`), Whonix 18 qubes and tags, live policy evaluation | `qubes-core-dom0-4.3.53-1`, `qubes-core-qrexec-dom0-4.3.15-1` |
| Upstream | `qubes-core-admin` `main` `d6f47cb4`, `release4.3` `271eeb6a` (4.3.54), tag `v4.3.53`; shipped `misc.py`, `dispvm.py`, `dvmtemplate.py` are byte-identical to `v4.3.53` | |

Not inspected: `debian-13-xfce` and `whonix-18` template file systems (the Fedora template and the lab's Whonix tags and policy were used instead). Their `/etc/qubes-rpc` comes from the same `qubes-core-agent` source, but that was not verified file by file in this lane.

## 1. The whole shipped policy, evaluated (live policy engine)

`policy-matrix/policy_matrix.py` loads a copy of the lab dom0's `/etc/qubes/policy.d` (lab-added files left out), takes `system_info` from qubesd, adds two synthetic unnamed disposables (one marked `internal`, like a waiting preload), and evaluates every service that has a policy rule or a dom0 handler (176 names, all `admin.*` and `policy.*` included) for every non-dom0 source (41) and every target (47: each qube, `dom0`, `@default`, `@dispvm`, each `@dispvm:<template>`). Result in `policy-matrix/matrix-lab.json`: 2003 allowed, 10337 ask, 319596 denied.

Everything that is not denied:

| Service | Result for a non-dom0 caller | Handler checked |
|---|---|---|
| `qubes.FeaturesRequest`, `qubes.NotifyTools` | allow to dom0 | `qubes/api/misc.py`: see finding 01 for the missing entry limit. Otherwise held: values limited to `[A-Za-z0-9-.,_= ]` (`misc.py:61`), `NotifyTools` to `[A-Za-z0-9]` (`:80`). Template-based qubes are ignored by `core_features.py:35`, `supported_features.py:39`, `services.py:229`, `windows.py:31`. Boot modes capped at 64 (`core_features.py:170`); a template can only set kernel options and the default user of its own qubes. The Whonix and Kicksecure add-ons accept `whonix-gw`, `whonix-ws`, `kicksecure` only from a TemplateVM. |
| `qubes.NotifyUpdates` | allow to dom0 | `misc.py:115` digits only; an AppVM can only set `updates-available` on its own template, only when the template is halted (`:135`) and the AppVM is not outdated (`:141`) |
| `qubes.GetDate` | allow, redirected to dom0; denied for `@tag:anon-vm` | covered by tracker advisory 61; not re-audited |
| `qubes.GetRandomizedTime` | allow to dom0 | script takes no input; uses `shuf --random-source=/dev/random` |
| `qubes.ReceiveUpdates` | allow to dom0 | `qubes-receive-updates:64` refuses any caller that is not `updatevm`; file names `:41`; `rpmcanon` then `rpmkeys -K` with an exact-output check (`:112` to `:124`) before anything reaches the repo |
| `qubes.SyncAppMenus` | allow to dom0 | `qubesappmenus/receive.py`: per-key regexes (`:62` to `:70`), category allow-list (`:114`), entry name cannot contain `/` (`:173`), runs as the dom0 user not root. A qube can only rewrite its own menu entries, and each is shown as `<qube>: <name>`. Line-count cost is already in the tracker (`audit/tcb/dom0-bom-remaining-tcb.md`), icons in advisory 21 |
| `qubes.WindowIconUpdater`, `qubes.Notifications` | allow to dom0 | covered by tracker `audit/phase1/gui-daemon.md` and advisory 35; not re-audited |
| `qubes.UpdatesProxy` | TemplateVM to `sys-net`, `@tag:whonix-updatevm` to `sys-whonix`, only with target `@default` | 9 and 4 pairs in the matrix; every explicit target is denied; AppVMs and StandaloneVMs are denied |
| `qubes.OpenInVM`, `OpenURL`, `StartApp`, `VMShell`, `VMExec`, `VMExecGUI`, `GetImageRGBA`, `PdfConvert` | allow only to `@dispvm` (the caller's own `default_dispvm`), else ask or deny | `anon-vm` sources resolve to `whonix-workstation-18-dvm` only, never to a non-Whonix template. For `OpenInVM`, `OpenURL`, `StartApp` they are ask, never allow (`80-whonix.policy`) |
| `qubes.Filecopy`, `qubes.ClipboardPaste` | ask | no allow rule |
| `qubes.InputMouse` | ask, `sys-usb` to dom0 only | `qubes.InputKeyboard`, `InputTablet`: denied |
| every `admin.*`, `policy.*`, `qubes.VMRootShell`, `qubes.ConnectTCP`, `policy.RegisterArgument`, `qubes.repos.*`, `qubes.RemoveAppMenusFor`, `qubes.UpdateAppMenusFor`, `qubes.WaitForSession` (dom0), `policy.Ask`, `policy.Notify`, `policy.EvalSimple`, `policy.EvalGUI` | denied for every non-dom0 source | the four `include/admin-*` files hold no rules on a default install |

Other points checked in the matrix:

- No allow result ends in a qube marked `internal` (the mgmt disposable template or a waiting preload). In ask rules, `collect_targets_for_ask()` drops internal qubes (`qrexec/policy/parser.py:1923`), so a waiting preload is never offered in a prompt.
- An allow rule that a user writes with a target like `@anyvm`, `@type:DispVM` or a tag could address a waiting preload by name. That gives nothing beyond addressing a running disposable by name, which such a rule already allows. The shipped policy has no such rule for an untrusted source (the Whonix legacy rules go from gateways to workstations).
- `sys-whonix` and other `anon-gateway` qubes are allowed `qubes.GetDate`; only `anon-vm` is denied. A gateway that asks dom0 for the time gets the clock qube's time. Whonix does not use this service, and a compromised gateway is already outside what the rule protects. Noted, not a finding.

## 2. dom0 service scripts (source)

| File | Held because |
|---|---|
| `/etc/qubes-rpc/admin.vm.Console` | qubesd authorises first (`qubesd-query --fail`); the path comes from qubesd, not the caller; one console client at a time (`flock -n`, line 22) |
| `/etc/qubes-rpc/admin.vm.volume.Import` | qubesd picks path and size (`internal.vm.volume.ImportBegin`), `dd` is bounded by `count=$size iflag=count_bytes`, extra input is an error, qubesd finishes the import |
| `/etc/qubes-rpc/qubes.ConnectTCP` | the port test `[[ "$PORT" -ge 1 ]]` (line 5) is a bash arithmetic context, but a qrexec argument can only contain `[A-Za-z0-9+._-]`, so no `$( )` or `[ ]` can reach it; denied by default |
| `/etc/qubes-rpc/policy.RegisterArgument` | argument limited to 64 bytes of `[A-Za-z0-9-._]` (line 70), one registration per argument, lock on the policy directory; denied by default |
| `qubes.RemoveAppMenusFor`, `qubes.UpdateAppMenusFor` | name passed after `--`; no policy rule |
| `qubes.repos.List/Enable/Disable` | no policy rule; already reviewed (tracker `frontiers/02-opus-hostile-verdict-lanes-5-6.md`) |
| `qubes.InputKeyboard/Mouse/Tablet` | fixed commands, no argument use |

## 3. Template-side services (source, `qubes-core-agent-4.3.48`)

All 50 files in `/etc/qubes-rpc/` and the 16 files in `/etc/qubes/rpc-config/` were read. Services that take input and are reachable without a prompt only from dom0: `qubes.Backup`, `qubes.Restore`, `qubes.RestoreById`, `qubes.RegisterBackupLocation` (these `eval` their first input line by design; the caller is dom0 or, for `RestoreById`, the tagged restore disposable, and the location is registered by dom0 with a PID and start-time check), `qubes.SaltLinuxVM`, `qubes.ResizeDisk` (fixed `case`), `qubes.SetDateTime`, `qubes.DetachPciDevice`, `qubes.InstallUpdatesGUI`, `qubes.PostInstall`, `qubes.Suspend*`, `qubes.ShowInTerminal` (socket path checked against `^/[/A-Za-z0-9._-]+$`), `qubes.SelectFile`, `qubes.SelectDirectory`, `qubes.GuiVMSession` (unsets the `QREXEC_*` variables before starting the session). Services reachable from other qubes (`qubes.Filecopy`, `OpenInVM`, `OpenURL`, `StartApp`, `GetImageRGBA`, `PdfConvert`, `VMShell`, `VMExec`) were audited in earlier lanes (advisories 01, 33, 41, 50); only their place in the policy was re-checked here. `qubes.OpenURL` accepts `http://`, `https://`, `ftp://` only. `qubes.Filecopy` accepts no argument or `allow-all-names`. `qubes.WaitForNetworkUplink` and `qubes.WaitForRunningSystem` (new in 4.3, used for preloading) take no input.

## 4. Preloaded disposables, whole life cycle (source, plus the live runs of finding 02)

| Step | Held because |
|---|---|
| Creation | `gen_disposable()` marks the qube as preload and `internal` before it starts; features, firewall and tags are copied from the template (`dispvm.py:396` to `:405`) |
| Hidden while waiting | `internal` feature; left out of ask prompts (see section 1); `qvm-start-daemon` returns early for preloads (`qvm_start_daemon.py:567`, `:613`, `:726`), so no GUI daemon is started for one while it waits; the audio extension does not count them as attached clients (`ext/audio.py:74`) |
| Paused | the qube is paused once `qubes.WaitForRunningSystem` returns; a paused qube sends nothing. The features that differ from the template while waiting are only `internal` and the `preload-dispvm-*` bookkeeping (live, `finding-02/poc/traces/swap-run.log`) |
| Handed to a request | `mark_preload_requested()` removes it from the list before any `await` (`dispvm.py:890`), so two requests cannot get the same qube; it is checked with `is_preload_outdated()` first |
| Network change while paused | deferred, then applied in `use_preload()` (`dispvm.py:907`), before the qube is returned to the caller; `apply_deferred_netvm()` waits for `qubes.WaitForNetworkUplink` |
| Who can ask for one | `admin.vm.CreateDisposable` accepts only an empty argument or `preload` (`api/admin.py:1323`); the bookkeeping features cannot be set through the Admin API (`ext/admin.py:30`); the caller's name is recorded in tags (`api/admin.py:1346`) |
| Same for every caller | `from_appvm()` passes nothing from the requesting qube into the disposable, with or without preloading, so a preloaded disposable is not specific to one source qube |
| Suspend, template removal, qubesd restart | preloads are discarded on suspend (`api/internal.py:270`), on template removal, and when qubesd finds one that was in progress at start-up (`dvmtemplate.py:56` to `:113`) |
| Left out by the outdated check | firewall and tags (known, #11372), features and `default_dispvm` (finding 02) |

Not found: any way for a qube to influence which preloaded disposable another qube gets, to reach one while it waits, or to leave state in one before it is handed out.

## 5. Delegated management (source)

- `sys-gui`, `sys-gui-gpu`, `sys-gui-vnc`: the shipped pillars give all three `admin-global-permissions: rwx`. Maintainers have stated that this is full administrative control by design (qubes-issues#11323, tracker retraction 19). No claim is made about what an `rwx` GUI domain can do. The policy the Salt state writes (`50-gui-<name>.policy`) was read: the only `policy.*` service granted is `policy.EvalGUI+qubes.ClipboardPaste`; none of the policy-editing services (`policy.Replace`, `policy.Remove`, `policy.include.*`) is granted, so a GUI domain cannot edit policy through qrexec.
- GUI-domain password: the pillar that reads the dom0 user's password hash is rendered in dom0 (`qubesctl --dom0-only --id=<vm> pillar.items`, `qubessalt/__init__.py:88`), not in the management disposable. The `sys-gui-vnc` pillar top bug and the `123456` fallback are already in the tracker (`qubes-mgmt-salt-dom0-virtual-machines#101`).
- `sys-audio` (`50-sys-audio.policy`): read-only `admin.Events`, `admin.vm.List`, `admin.vm.CurrentState`, five named properties (`audiovm`, `xid`, `stubdom_xid`, `virt_mode`, `is_preload`) and two named features, limited to qubes tagged `audiovm-sys-audio`.
- Backup restore (`85-admin-backup-restore.policy`): every write rule needs the target to carry `backup-restore-in-progress`; covered by advisory 02.
- Salt (`qubesctl`): source pillar files are removed before `/srv` is copied to the management disposable (`qubessalt/__init__.py:96` to `:101`), and only the pillar rendered for that one qube is sent; the ext-pillars pass only `vm-config.*` and `service.*` features, tags, type, template and netvm, none of which are re-rendered as templates in dom0. Output from the disposable is reduced to printable ASCII before it is logged or printed (`:198`), unless the user passes `--force-color`. The policy file gives the disposable `qubes.Filecopy`, `qubes.VMShell`, `qubes.VMRootShell` on its one target and the lines are removed in a `finally` block (`:361`). The 31-character name truncation is already in the tracker (advisory 03, item 5). All state files are sent to every management disposable; that is documented upstream.

## 6. Ideas tried and dropped

| Idea | Why it is not a finding |
|---|---|
| A template that claims to be Whonix (`whonix-gw` or `whonix-ws` in `qubes.FeaturesRequest`) | accepted from TemplateVMs only; a template already controls its own qubes. Its qubes would gain the Whonix tags and with them the rules in `80-whonix.policy` (sdwdate-gui, and the services that file calls legacy), which any Whonix workstation can already use; the template's updates would go through `sys-whonix`. The Whonix-side handlers were not read in this lane. The self-tagging is already noted in the tracker (`audit/phase2/whonix-leaks.md`) |
| A Linux standalone that claims to be Windows (`os=Windows` in `qubes.NotifyTools`) | only sets features on itself, and only ones not already set |
| An offline qube using `@dispvm` to reach the network | default behaviour, known and discussed upstream; unchanged by preloading |
| `boot-mode.default-user.*` skipping the `default_user` setter | a template or standalone sets it for its own qubes; the value is limited to `[A-Za-z0-9-.,_= ]` and is passed to `qrexec-daemon` after `--` |
| `supported-rpc.*` keys with `/` in them breaking `admin.Events` for a GUI domain | `Request()` does not validate the argument; nothing breaks |
| Naming a waiting preloaded disposable as a qrexec target | see section 1 |
| `disp-mgmt-*` reuse and `sys-gui-vnc` password | already in the tracker |
