# A highstate can reset the USB input choices of Qubes Global Config, but only with a leftover top file

While the Salt top file of the USB qube remains enabled, every highstate overwrites the USB input choices saved by Qubes Global Config in dom0. That top file is `qvm.sys-usb`. In the test, a USB mouse set to "deny" was back to "ask" after the highstate of the GUI domain page. With the USB keyboard pillar also enabled, a keyboard set to "deny" was back to "allow". No security impact is claimed because the user's own command resets their choice.

**Corrected by the verifier.** The first report said that a default install leaves `qvm.sys-usb` enabled, so that any highstate does this. Initial setup disables every top file it enabled once its highstate succeeds, and two bare-metal Qubes OS 4.3.2 installs had none enabled. The first lab had ten top files left over in its base image. With those removed, the highstate of the GUI domain page left the Global Config file alone in the verifier's lab.

## When it happens

The top stays enabled when:

- Initial setup failed. Then it skips the step that disables the top files, and its error message suggests running `sudo qubesctl --all state.highstate` again.
- The user enabled `qvm.sys-usb` by hand, for example to create or change `sys-usb` with Salt.

To check a system, list the enabled top files in dom0:

```sh
ls /srv/salt/_tops/base/
```

If `qvm.sys-usb.top` is there, the next highstate rewrites `/etc/qubes/policy.d/50-config-input.policy`. To keep the Global Config choices, disable it with `sudo qubesctl top.disable qvm.sys-usb`.

## Result

The first lab, with the leftover top files ([21-guiBC.log](21-guiBC.log), [21-guiB-highstate.log](21-guiB-highstate.log)):

| Step | `qubes.InputMouse` from `sys-usb` to dom0 |
|---|---|
| The user saves "USB mouse: deny" with the save code of Global Config | denied, by line 6 of `50-config-input.policy` |
| The page's commands run again, after `admin-global-permissions` was changed to `ro` | ask, by line 1 of the rewritten file |

Salt's report for the state:

```text
          ID: sys-usb-input-proxy
    Function: file.managed
        Name: /etc/qubes/policy.d/50-config-input.policy
      Result: True
     Comment: File /etc/qubes/policy.d/50-config-input.policy updated
```

The verifier's lab ([second-lab-1.log](../QubesOS__qubes-doc__recipe-verification-runs/second-lab-1.log), part 0):

| Case | `50-config-input.policy` after the highstate |
|---|---|
| 0a: the leftover tops, the file in the format of Global Config with all three devices denied | rewritten: mouse `ask`, keyboard `deny` |
| 0b: the same, with the `qvm.usb-keyboard` pillar also enabled | rewritten: mouse `ask`, keyboard `allow` |
| 0c: the leftover tops disabled, then the GUI domain page's highstate | unchanged: all three devices still denied |

The corrected precondition follows from [`tasks.py` of qubes-anaconda-addon, lines 284-293](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/service/tasks.py#L284-L293). After a successful highstate, it disables each state it enabled, but it leaves pillar tops such as `qvm.usb-keyboard` enabled. The two bare-metal systems are in [source-and-repo-checks-excerpt.log](../QubesOS__qubes-doc__recipe-verification-runs/source-and-repo-checks-excerpt.log).

## Why a code fix needs a maintainer decision

`qvm/sys-usb.sls` manages the whole file with `file.managed`, and Qubes Global Config saves its choices in the same file. Leaving an existing file alone would break the documented `qvm.usb-keyboard` route, which relies on the state rewriting it. No patch was written.

Related reports: [QubesOS/qubes-issues#10550](https://github.com/QubesOS/qubes-issues/issues/10550) and [#9433](https://github.com/QubesOS/qubes-issues/issues/9433), both open, show Global Config rejecting the lines that this state writes. Nothing was sent upstream.

## Setup

- First lab: a private Qubes OS 4.3.2 system in a KVM virtual machine, dom0 boot_id `c23bb9db-a6e7-4fe0-ac53-279b693b9ebc`. It had `qubes-mgmt-salt-dom0-virtual-machines` 4.3.19-1, and Global Config came from `qubes-desktop-linux-manager` 4.3.26-1.
- Verifier's lab: another private Qubes OS 4.3.2 system in a KVM virtual machine, dom0 boot_id `aab5f20d-b801-4e36-ba25-5314e6b8789c`, with the same Salt formula package.
- Two bare-metal Qubes OS 4.3.2 systems, read only. KSM was off on them, and on at the host of both virtual machines. Nothing here depends on timing or memory.

## Files

- [21-guiBC.sh](21-guiBC.sh), [21-guiBC.log](21-guiBC.log): the Global Config save, the highstate and the result. The last part of the log, C and C2, belongs to the revert record in [QubesOS__qubes-doc__gui-domain-revert-leaves-policy](../QubesOS__qubes-doc__gui-domain-revert-leaves-policy/README.md).
- [21-guiB-highstate.log](21-guiB-highstate.log): the full Salt output of that highstate.
- The verifier's runs and the bare-metal check are in [QubesOS__qubes-doc__recipe-verification-runs](../QubesOS__qubes-doc__recipe-verification-runs/README.md).

The scripts change dom0. Run them only on a scratch installation. Test qube names and work paths were replaced with neutral ones, such as `test-...` and `<workdir>`. Nothing else was changed.

Models used: finding by Claude Opus 5.5, verification and correction by Gemini 4 Neon, text by Claude Opus 5.5, review of the text by GPT 6.3 Astra.

Written with AI assistance.
