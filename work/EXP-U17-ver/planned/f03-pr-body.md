In `qvm/sys-gui-gpu.sls`, the `allow` branches set `target=sys-gui-gpu`, while the `ask` branches (`mouse-action: ask` is the default) set only `default_target=sys-gui-gpu`. Without `target=sys-gui-gpu`, qrexec includes `dom0` in `targets_for_ask`, so a `policy.Ask` response of `allow:dom0` from `sys-gui-gpu` lets `sys-usb` invoke `qubes.InputMouse` or `qubes.InputKeyboard` (`user=root`) in `dom0`.

Add `target=sys-gui-gpu` alongside `default_target=sys-gui-gpu` on both `ask` rules so `targets_for_ask` contains only `sys-gui-gpu` while keeping `sys-gui-gpu` pre-selected.

Observed on Qubes OS 4.3.2 (`qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1` vs rebuilt `4.3.19-2.u17` from `release4.3` `823040c` + clean cherry-pick, nested lab, KSM on at L0) using Salt `state.show_sls qvm.sys-gui-gpu`, `qubes-policy-lint`, `FilePolicy`, and `qrexec-policy-exec`:

```text
# Before (stock 4.3.19-1):
qubes.InputMouse: targets_for_ask=['sys-gui-gpu', 'dom0'] default_target='sys-gui-gpu'
qubes.InputMouse: handle_user_response(True, 'dom0') -> target='dom0' user='root'

# After (patched 4.3.19-2.u17):
qubes.InputMouse: targets_for_ask=['sys-gui-gpu'] default_target='sys-gui-gpu'
qubes.InputMouse: handle_user_response(True, 'dom0') -> AccessDenied: target dom0 is not a valid choice
qubes.InputMouse: handle_user_response(True, 'sys-gui-gpu') -> target='sys-gui-gpu' user='root'
```

Same result for `qubes.InputKeyboard`; `qubes-policy-lint` passed, and `allow`/`deny` pillar modes rendered unchanged.

Untested scope: tested with real Salt rendering and qrexec policy evaluation in a nested Qubes 4.3.2 dom0 without physical GPU passthrough to `sys-gui-gpu`.

Raw proof files: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/566eec355e9d133cd48085387285a02fb73a6b02/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__sys-gui-gpu-ask-target/README.md

<details>
<summary>Before: stock qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41</summary>

```text
# host=dom0 boot_id=24496f04-737e-4e14-9bc8-e8e71ace04e5 date=2026-12-13T00:46:03Z
# package: qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41.noarch
qubes-core-qrexec-4.3.15-1.fc41.x86_64
# sha256 sys-gui-gpu.sls: 5c987e2c24d3a0ad71873e63c783077db48e80e46ed984756d3065d523bcc61f  /srv/formulas/base/virtual-machines-formula/qvm/sys-gui-gpu.sls
=== Rendered 45-sys-gui-gpu.policy (BEFORE) ===
qubes.InputMouse * sys-usb dom0 ask user=root default_target=sys-gui-gpu
qubes.InputMouse * sys-usb sys-gui-gpu ask user=root default_target=sys-gui-gpu
qubes.InputKeyboard * sys-usb dom0 ask user=root default_target=sys-gui-gpu
qubes.InputKeyboard * sys-usb sys-gui-gpu ask user=root default_target=sys-gui-gpu
# not configurable by this state
qubes.InputTablet * sys-usb dom0 deny

qubes-policy-lint: OK
qubes.InputMouse: targets_for_ask=['sys-gui-gpu', 'dom0'] default_target='sys-gui-gpu'
qubes.InputMouse: handle_user_response(True, 'dom0') -> target='dom0' user='root'
qubes.InputKeyboard: targets_for_ask=['sys-gui-gpu', 'dom0'] default_target='sys-gui-gpu'
qubes.InputKeyboard: handle_user_response(True, 'dom0') -> target='dom0' user='root'
--- qrexec-policy-exec --assume-yes-for-ask --just-evaluate sys-usb dom0 qubes.InputMouse+ ---
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
EXIT=0
--- qrexec-policy-exec --assume-yes-for-ask --just-evaluate sys-usb dom0 qubes.InputKeyboard+ ---
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
EXIT=0
```

</details>

<details>
<summary>After + regression: patched qubes-mgmt-salt-dom0-virtual-machines-4.3.19-2.u17.fc41</summary>

```text
# host=dom0 boot_id=24496f04-737e-4e14-9bc8-e8e71ace04e5 date=2026-12-13T01:05:19Z
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-mgmt-salt-dom0-virtual-machines-########################################
Cleaning up / removing...
qubes-mgmt-salt-dom0-virtual-machines-########################################
# installed: qubes-mgmt-salt-dom0-virtual-machines-4.3.19-2.u17.fc41.noarch
# sha256 sys-gui-gpu.sls: d15fb8e427a674202307383fb92115d17f50734e4edfd1c0dc309c214c59a52d  /srv/formulas/base/virtual-machines-formula/qvm/sys-gui-gpu.sls
=== Rendered 45-sys-gui-gpu.policy (AFTER) ===
qubes.InputMouse * sys-usb dom0 ask user=root target=sys-gui-gpu default_target=sys-gui-gpu
qubes.InputMouse * sys-usb sys-gui-gpu ask user=root target=sys-gui-gpu default_target=sys-gui-gpu
qubes.InputKeyboard * sys-usb dom0 ask user=root target=sys-gui-gpu default_target=sys-gui-gpu
qubes.InputKeyboard * sys-usb sys-gui-gpu ask user=root target=sys-gui-gpu default_target=sys-gui-gpu
# not configurable by this state
qubes.InputTablet * sys-usb dom0 deny

qubes-policy-lint: OK
qubes.InputMouse: targets_for_ask=['sys-gui-gpu'] default_target='sys-gui-gpu'
qubes.InputMouse: handle_user_response(True, 'dom0') -> AccessDenied: target dom0 is not a valid choice
qubes.InputMouse: handle_user_response(True, 'sys-gui-gpu') -> target='sys-gui-gpu' user='root'
qubes.InputKeyboard: targets_for_ask=['sys-gui-gpu'] default_target='sys-gui-gpu'
qubes.InputKeyboard: handle_user_response(True, 'dom0') -> AccessDenied: target dom0 is not a valid choice
qubes.InputKeyboard: handle_user_response(True, 'sys-gui-gpu') -> target='sys-gui-gpu' user='root'
--- qrexec-policy-exec --assume-yes-for-ask --just-evaluate sys-usb dom0 qubes.InputMouse+ ---
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
INFO:policy:qrexec: qubes.InputMouse+: sys-usb -> dom0: denied: target dom0 is not a valid choice
EXIT=1
--- qrexec-policy-exec --assume-yes-for-ask --just-evaluate sys-usb dom0 qubes.InputKeyboard+ ---
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
INFO:policy:qrexec: qubes.InputKeyboard+: sys-usb -> dom0: denied: target dom0 is not a valid choice
EXIT=1
--- REGRESSION: mouse-action=allow and mouse-action=deny render cleanly ---
=== mode=allow ===
qubes.InputMouse * sys-usb dom0 allow user=root target=sys-gui-gpu
qubes.InputMouse * sys-usb sys-gui-gpu allow user=root target=sys-gui-gpu
qubes.InputKeyboard * sys-usb dom0 allow user=root target=sys-gui-gpu
qubes.InputKeyboard * sys-usb sys-gui-gpu allow user=root target=sys-gui-gpu
# not configurable by this state
qubes.InputTablet * sys-usb dom0 deny

=== mode=deny ===
qubes.InputMouse * sys-usb dom0 deny
qubes.InputMouse * sys-usb sys-gui-gpu deny
qubes.InputKeyboard * sys-usb dom0 deny
qubes.InputKeyboard * sys-usb sys-gui-gpu deny
# not configurable by this state
qubes.InputTablet * sys-usb dom0 deny
```

</details>

Written with AI assistance.
