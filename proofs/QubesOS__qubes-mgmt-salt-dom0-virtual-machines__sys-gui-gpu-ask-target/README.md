# sys-gui-gpu: the input ask prompt also offers dom0 as a target (tracker only)

When the sys-gui-gpu Salt state sets mouse or keyboard input from sys-usb to "ask", the rendered policy gives the prompt two targets, sys-gui-gpu and dom0. The state is `qvm.sys-gui-gpu` of `QubesOS/qubes-mgmt-salt-dom0-virtual-machines`. In "allow" mode the same lines name sys-gui-gpu as the only target. A one-commit change adds `target=sys-gui-gpu` to the two ask lines. With it, a simulated "allow dom0" answer is refused, and the regression checks pass. This was evaluated in dom0 of Qubes OS 4.3.2 on 13 December 2026, without passing a GPU through to sys-gui-gpu, so no prompt was shown.

This policy consistency change stays in the tracker and was not sent upstream, for three reasons:

- The runs only evaluate the policy. No input event was shown reaching dom0. In this setup sys-gui-gpu is the GUI domain that shows and answers the ask prompts of the qubes it serves, so no new capability was shown.
- The maintainers want an ask prompt to offer every target that the policy allows, and they limit the targets with a narrower policy ([marmarek on QubesOS/qubes-issues#11367](https://github.com/QubesOS/qubes-issues/issues/11367#issuecomment-7616750196)). This change narrows the policy by choice, not as a fix.
- No user has reported the prompt offering dom0.

The change also removes the dom0 answer, which has a use. While `45-sys-gui-gpu.policy` exists, answering dom0 in that prompt is how a USB mouse can reach a dom0 session, for example after `qvm.sys-gui-gpu-detach-gpu`. That case was not tested.

## Result

`45-sys-gui-gpu.policy` was rendered by Salt (`state.show_sls qvm.sys-gui-gpu`) from the stock package `4.3.19-1.fc41` and from the patched `4.3.19-2.u17.fc41`. Then `FilePolicy` and `qrexec-policy-exec` evaluated it live.

Each check covers `sys-usb -> dom0` for `qubes.InputMouse` and `qubes.InputKeyboard`:

| Check | Stock | Patched |
|---|---|---|
| 1. targets in the prompt | sys-gui-gpu, dom0 | sys-gui-gpu |
| 2. the answer "allow dom0" | allowed | denied |
| 3. policy evaluation with "yes" assumed | exit 0 | exit 1 |

1. `targets_for_ask` is `['sys-gui-gpu', 'dom0']` on stock and `['sys-gui-gpu']` patched. Both have `default_target='sys-gui-gpu'`.
2. The `policy.Ask` response `allow:dom0` gives `target='dom0' user='root'` on stock. Patched, it gives `AccessDenied: target dom0 is not a valid choice`.
3. `qrexec-policy-exec --assume-yes-for-ask --just-evaluate` prints `EXIT=0` on stock and `EXIT=1` patched.

Regression checks with the patched package: the answer `allow:sys-gui-gpu` gives `target='sys-gui-gpu' user='root'`, the lint prints `qubes-policy-lint: OK`, and the `allow` and `deny` pillar modes render as before. The stock log doesn't evaluate the answer `allow:sys-gui-gpu`.

The rendered policy, stock and patched ([before-stock-4.3.19-1.txt](before-stock-4.3.19-1.txt), [after-patched-4.3.19-2.u17.txt](after-patched-4.3.19-2.u17.txt)):

```text
qubes.InputMouse * sys-usb dom0 ask user=root default_target=sys-gui-gpu
qubes.InputMouse * sys-usb sys-gui-gpu ask user=root default_target=sys-gui-gpu
qubes.InputKeyboard * sys-usb dom0 ask user=root default_target=sys-gui-gpu
qubes.InputKeyboard * sys-usb sys-gui-gpu ask user=root default_target=sys-gui-gpu
```

```text
qubes.InputMouse * sys-usb dom0 ask user=root target=sys-gui-gpu default_target=sys-gui-gpu
qubes.InputMouse * sys-usb sys-gui-gpu ask user=root target=sys-gui-gpu default_target=sys-gui-gpu
qubes.InputKeyboard * sys-usb dom0 ask user=root target=sys-gui-gpu default_target=sys-gui-gpu
qubes.InputKeyboard * sys-usb sys-gui-gpu ask user=root target=sys-gui-gpu default_target=sys-gui-gpu
```

## What was tested

- Upstream `main`: `e0836d5424d984fa4e3ba69509889efd44bb7dfe`.
- The change: commit `a0751b19660513e0fc717023589aa1f1a676dc19` (tree `8e48cdd876a0e4db7fb50679eda454abd5293d8c`), unsigned. Its diff is [fix.patch](fix.patch).
- The live test used the R4.3.2 release base: `release4.3` `823040c351e1`. Stock is `qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41.noarch`, and `4.3.19-2.u17.fc41.noarch` was built from `823040c351e1` with the commit cherry-picked cleanly.
- dom0 of a Qubes OS 4.3.2 install in a KVM virtual machine, `hostname=dom0`, `boot_id=24496f04-737e-4e14-9bc8-e8e71ace04e5`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6`, `qubes-core-qrexec-4.3.15-1.fc41.x86_64`, with the shipped `/etc/qubes/policy.d/50-config-input.policy`. KSM was on in the host, and nothing here depends on timing or memory.

## Not covered

`sys-gui-gpu` requires bare-metal GPU passthrough. Without it, no prompt was shown and no input event was sent.

## Files

- [before-stock-4.3.19-1.txt](before-stock-4.3.19-1.txt): the stock render and evaluation
- [after-patched-4.3.19-2.u17.txt](after-patched-4.3.19-2.u17.txt): the patched render, the evaluation and the regression checks
- [fix.patch](fix.patch): the commit

Written with AI assistance: AI agents ran these tests, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
