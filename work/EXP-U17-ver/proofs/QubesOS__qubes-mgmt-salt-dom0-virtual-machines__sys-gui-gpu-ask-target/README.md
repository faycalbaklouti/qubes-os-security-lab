# End-to-End Proof: `QubesOS/qubes-mgmt-salt-dom0-virtual-machines` `sys-gui-gpu` ask input target

- **Upstream base (`main`)**: `e0836d5424d984fa4e3ba69509889efd44bb7dfe`
- **Patch commit (unsigned, ready to sign)**: `a0751b19660513e0fc717023589aa1f1a676dc19` (tree `8e48cdd876a0e4db7fb50679eda454abd5293d8c`)
- **R4.3.2 release base tested live**: `release4.3` `823040c351e1` (`qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41.noarch` stock vs `4.3.19-2.u17.fc41.noarch` built from `823040c351e1` + clean cherry-pick)
- **Environment**: Nested Qubes OS 4.3.2 lab (`KSM on at L0`; `hostname=dom0`, `boot_id=24496f04-737e-4e14-9bc8-e8e71ace04e5`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6`, `qubes-core-qrexec-4.3.15-1.fc41.x86_64`, shipped `/etc/qubes/policy.d/50-config-input.policy`).

## Summary of Results

| Check (Salt `state.show_sls qvm.sys-gui-gpu` rendered `45-sys-gui-gpu.policy` + live `FilePolicy` & `qrexec-policy-exec`) | Stock (`4.3.19-1.fc41`) | Patched (`4.3.19-2.u17.fc41`) | Raw Log |
|---|---|---|---|
| `targets_for_ask` for `sys-usb -> dom0` (`qubes.InputMouse` and `qubes.InputKeyboard`) | `['sys-gui-gpu', 'dom0']`, `default_target='sys-gui-gpu'` | `['sys-gui-gpu']`, `default_target='sys-gui-gpu'` | [before-stock-4.3.19-1.txt](before-stock-4.3.19-1.txt), [after-patched-4.3.19-2.u17.txt](after-patched-4.3.19-2.u17.txt) |
| `policy.Ask` response `allow:dom0` | Allowed: `target='dom0' user='root'` (`qrexec-policy-exec --assume-yes-for-ask`: `EXIT=0`) | Denied: `AccessDenied: target dom0 is not a valid choice` (`EXIT=1`) | [before-stock-4.3.19-1.txt](before-stock-4.3.19-1.txt), [after-patched-4.3.19-2.u17.txt](after-patched-4.3.19-2.u17.txt) |
| Regression: `allow:sys-gui-gpu`, `qubes-policy-lint`, `allow`/`deny` pillar modes | Allowed `sys-gui-gpu` | Allowed `target='sys-gui-gpu' user='root'`, `qubes-policy-lint: OK`, `allow`/`deny` unchanged | [after-patched-4.3.19-2.u17.txt](after-patched-4.3.19-2.u17.txt) |

## Untested Scope

- Tested with real Salt state rendering, `qubes-policy-lint`, `FilePolicy`, and `qrexec-policy-exec` on live Qubes OS 4.3.2 `dom0` (without passing through a physical GPU to `sys-gui-gpu`, which requires bare-metal GPU passthrough).
