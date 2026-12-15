# Finding 03: the GUI domain recipe's `qubesctl --all state.highstate` resets the USB input settings saved in Qubes Global Config

**Pages:** `user/advanced-topics/gui-domain.rst` (all three GUI domain sections run `sudo qubesctl --all state.highstate`); the same applies to any highstate described in `user/advanced-topics/salt.rst`. QubesOS/qubes-doc `main` at `43dfee9c`.
**Tested on:** private nested Qubes OS 4.3.2 lab, dom0 boot_id `c23bb9db-a6e7-4fe0-ac53-279b693b9ebc`, `qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41`, `qubes-desktop-linux-manager-4.3.26-1.fc41` (Global Config). Nested lab, KSM on at L0.

No security impact is claimed: the reset goes back to the installer's defaults (mouse `ask`, keyboard `deny`). It undoes a user's own choice without telling them, which can lock a USB-keyboard user out or turn a hardened `deny` back into a prompt.

## What happens

On a default install the installer enables the `qvm.sys-usb` top file. A highstate applies every enabled top file, and `qvm/sys-usb.sls` manages `/etc/qubes/policy.d/50-config-input.policy` with `file.managed`, which rewrites the whole file from pillar defaults. Qubes Global Config stores its "USB input devices" choices in the same file (`qubes_config/global_config/usb_devices.py`: `policy_file_name = "50-config-input"`).

Run (`logs/21-guiBC.log`, `logs/21-guiB-highstate.log`):

| Step | `qubes.InputMouse` from `sys-usb` to dom0 |
|---|---|
| user saves "mouse: deny" through Global Config's own save code (`PolicyManager.save_rules`) | DENY `[50-config-input.policy:6]` |
| the page's commands (`top.enable qvm.sys-gui`, its pillar, `qubesctl state.highstate`, the dom0 half of `--all`) | ASK `[50-config-input.policy:1]` |

The file after the highstate holds the state's own lines (`qubes.InputMouse * sys-usb dom0 ask default_target=dom0`, `qubes.InputKeyboard * sys-usb dom0 deny`, `qubes.InputTablet * sys-usb dom0 deny`) instead of Global Config's `@adminvm` lines.

Salt's own report for the state:

```
          ID: sys-usb-input-proxy
    Function: file.managed
        Name: /etc/qubes/policy.d/50-config-input.policy
      Result: True
     Comment: File /etc/qubes/policy.d/50-config-input.policy updated
                  -# THIS IS AN AUTOMATICALLY GENERATED POLICY FILE.
                  -# Any changes made manually may be overwritten by Qubes Configuration Tools.
                  -qubes.InputKeyboard	*	sys-usb	@adminvm	deny
                  -qubes.InputMouse	*	sys-usb	@adminvm	deny
```

The other enabled tops (`qvm.sys-net`, `qvm.sys-firewall`, `qvm.vault`, `qvm.work` and so on) were re-applied too; on this lab they changed nothing because the qubes still had installer settings.

## Suggested fix (not tested as a patch)

A note in `gui-domain.rst` next to each `qubesctl --all state.highstate`: "This applies every enabled formula, including `qvm.sys-usb`, which resets the USB input settings of Qubes Global Config to the installer defaults. Check them in Qubes Global Config afterwards." A code fix in `qvm/sys-usb.sls` (leave an existing `50-config-input.policy` alone) would conflict with the documented `qvm.usb-keyboard` route in `usb-qubes.rst`, which relies on the state rewriting the file, so it needs a maintainer decision. No patch is proposed for upstream from this lane.

## Status

Tracker-only: non-security, found by running the recipe. No report of the reset itself (GitHub search `highstate "input" sys-usb policy overwritten`: 0 results). Related user reports: qubes-issues#10550 (open, "incorrect handling for USB Device policy", seen on fresh 4.3 installs) and #9433 (open) show Global Config rejecting exactly the lines this state writes (`Unexpected policy rule: qubes.InputMouse * sys-usb dom0 ask default_target=dom0`), so after a highstate the user also gets that warning back. Linking those two issues is the natural place for this note if the user wants it posted. The anaconda USB-keyboard proof in the tracker (`proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/`, our qubes-issues#11408) is about initial setup ignoring the checkbox, a different problem.

---

Lab host names, internal paths and test-qube names in this folder were replaced with neutral ones (`test-...`, `<workdir>`, `other-lab-qube`); nothing else in the logs was changed.
