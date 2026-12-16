# qubes-vm-update doesn't restart service qubes, although the update page says it has the same effect as the Qubes Update tool

The update page says that updating from a dom0 terminal has "the same effect as updating via the Qubes Update tool", and that isn't so. The Qubes Update tool restarts an updated template's service qubes by default. The recommended `qubes-vm-update -T` restarts nothing without `--restart`. Service qubes keep using the template's old root filesystem until they restart. No security impact is claimed.

## What the page says

[how-to-update.rst, lines 113-117](https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/user/how-to-guides/how-to-update.rst#L113-L117), in the section "Command-line interface":

```text
$ qubes-vm-update -T
...
Using either of these methods has the same effect as updating via the Qubes Update tool.
```

## What the code does

The first two rows come from the installed code in [60-vmupdate-src.log](60-vmupdate-src.log):

| Way to update | Restarts the service qubes of an updated template? |
|---|---|
| The Qubes Update tool | yes by default: `DEFAULT_RESTART_SERVICEVMS = True` in `qui/updater/updater_settings.py` |
| `qubes-vm-update` | no: `--no-apply` is the default ("DEFAULT. Do not restart/shutdown any AppVMs."), and `--restart` restarts them |
| The Salt state `update.qubes-vm` | no: it updates packages inside the template and has no step for other qubes, see [`update/qubes-vm.sls`][sls] |

## Result

Each arm records the service qube's Xen domain ID and root volume status. A changed ID shows a restart.

| Arm | Command | Template update | Service qube afterwards |
|---|---|---|---|
| 1: the page as written, on the first lab, [80-vmupdate.log][l80] | `qubes-vm-update -T` | `fedora-44-xfce (success)`, exit code 0 after 246 s | `sys-net`, `sys-firewall` and `sys-usb` still running with `is_outdated=True` |
| B: the page as written, on the shared lab, [87-vmupdate-restart-clean.log][l87] | `qubes-vm-update --targets <template>` | `tzdata 2026a-1.fc44 -> 2026f-1.fc44` | not restarted: domid 40 before and after, `is_outdated=True` |
| P: the patch, `--restart` added, [87b-vmupdate-restart-clean.log][l87b] | `qubes-vm-update --targets <template> --restart` | the same | restarted: domid 40 -> 53, `is_outdated=False` |
| R: the patch reverted (same log) | `qubes-vm-update --targets <template>` | the same | not restarted: domid 53 before and after, `is_outdated=True` |

```text
##### ARM P: patched page (--restart)
before: test-svc2 domid=40 state=Running root is_outdated=True
+ qubes-vm-update --targets test-tpl2 --restart
rc=0 after 199s
after:  test-svc2 domid=53 state=Running root is_outdated=False
##### ARM R: patch reverted (no --restart again)
before: test-svc2 domid=53 state=Running root is_outdated=True
+ qubes-vm-update --targets test-tpl2
rc=0 after 157s
after:  test-svc2 domid=53 state=Running root is_outdated=True
```

The shared lab used `--targets` instead of `-T` to avoid updating every template and restarting other users' service qubes. Both options only choose the targets, and `--restart` works the same with either. Arms B, P and R used a throwaway clone of `fedora-44-xfce`, with one update made pending by downgrading `tzdata`. A throwaway qube based on it, with the `servicevm` feature, stood in for the net qube.

Two runs in [80-vmupdate.log](80-vmupdate.log) are not used. Its arm 2 updated nothing ("No qube eligible for update"), and its arm 3 never finished and was stopped, so the log ends there. Arm P of [87-vmupdate-restart-clean.log](87-vmupdate-restart-clean.log) never started, because the template was still shutting down. [87b-vmupdate-restart-clean.log](87b-vmupdate-restart-clean.log) continues from there.

## A crash that is already reported

With `--restart` and `--no-progress` together, the command crashes after the update, and nothing is restarted. This is [QubesOS/qubes-issues#9449](https://github.com/QubesOS/qubes-issues/issues/9449), reported on Qubes OS 4.2 and still open. It also happens on 4.3 with `qubes-core-dom0-linux` 4.3.26-1 ([84-vmupdate-isolated.log](84-vmupdate-isolated.log), arm 2):

```text
+ qubes-vm-update --targets test-tpl --restart --no-progress
  File "/usr/lib/python3.13/site-packages/vmupdate/vmupdate.py", line 93, in main
    ret_code_restart = apply_updates_to_appvm(
        args, independent, templ_statuses, app_statuses, log
    )
  File "/usr/lib/python3.13/site-packages/vmupdate/vmupdate.py", line 395, in apply_updates_to_appvm
    if bool(template_statuses[vm.name]) and vm.klass == "TemplateVM"
            ~~~~~~~~~~~~~~~~~^^^^^^^^^
KeyError: 'test-tpl'
rc=1 after 98s
```

## The patch

[0004-how-to-update-qubes-vm-update-restarts-nothing-unles.patch](0004-how-to-update-qubes-vm-update-restarts-nothing-unles.patch) changes three lines. The example becomes `qubes-vm-update -T --restart`, one sentence says what `--restart` does, and the "same effect" sentence names the difference. The patch applies to qubes-doc `43dfee9c` and builds without new warnings ([sphinx-check.log](../QubesOS__qubes-doc__recipes-that-held/sphinx-check.log)). It stayed in the tracker because the documentation error has no security impact.

## Setup

- First lab: a private Qubes OS 4.3.2 system in a KVM virtual machine, dom0 boot_id `c23bb9db-a6e7-4fe0-ac53-279b693b9ebc`, with `qubes-desktop-linux-manager` 4.3.26 for the Qubes Update tool. The net qube and the disposable firewall and USB qubes were based on `fedora-44-xfce`.
- Shared lab: a shared Qubes OS 4.3.2 system in a KVM virtual machine, dom0 boot_id `bc0c5942-3438-4f30-a797-90a308f0e0b7`. Only throwaway qubes were updated or restarted, and all of them were removed.
- Both had `qubes-core-dom0-linux` 4.3.26-1, which provides `qubes-vm-update`. KSM was on at the host of both. The arms compare domain IDs, which don't depend on timing.

## Files

- [60-vmupdate-src.log](60-vmupdate-src.log): the options and defaults read from the installed code.
- [80-vmupdate.sh](80-vmupdate.sh), [80-vmupdate.log](80-vmupdate.log): the page as written on the first lab.
- [84-vmupdate-isolated.sh](84-vmupdate-isolated.sh), [84-vmupdate-isolated.log](84-vmupdate-isolated.log): the crash of #9449.
- [87-vmupdate-restart-clean.sh](87-vmupdate-restart-clean.sh), [87-vmupdate-restart-clean.log](87-vmupdate-restart-clean.log), [87b-vmupdate-restart-clean.sh](87b-vmupdate-restart-clean.sh), [87b-vmupdate-restart-clean.log](87b-vmupdate-restart-clean.log): arms B, P and R.

The scripts change dom0 and templates. Run them only on a scratch installation. Test qube names were replaced with neutral ones. Nothing else was changed.

[sls]: https://github.com/QubesOS/qubes-mgmt-salt-dom0-update/blob/320420b88ee3da50b62e37408c65cb2aa8135a1b/update/qubes-vm.sls
[l80]: 80-vmupdate.log
[l87]: 87-vmupdate-restart-clean.log
[l87b]: 87b-vmupdate-restart-clean.log

Models used: finding and patch by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5, review of the text by GPT 6.3 Astra.

Written with AI assistance.
