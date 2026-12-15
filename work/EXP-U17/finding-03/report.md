# EXP-U17-03: `qvm/sys-gui-gpu.sls` omits `target=sys-gui-gpu` on `ask` input rules, leaving `dom0` as an allowed `policy.Ask` input target

When `qvm.sys-gui-gpu` generates `/etc/qubes/policy.d/45-sys-gui-gpu.policy` with `mouse-action: ask` (the default) or `keyboard-action: ask`, it writes `ask user=root default_target=sys-gui-gpu` without `target=sys-gui-gpu`. Because `target=` is omitted, `Ask.evaluate()` offers `targets_for_ask = ['dom0', 'sys-gui-gpu']`, allowing a compromised `sys-gui-gpu` answering `policy.Ask` in a restricted (`admin-global-permissions: 'ro'` or unset) configuration to return `allow:dom0` and route `sys-usb`'s root `uinput` mouse or keyboard stream into `dom0`.

| Field | Value |
|---|---|
| Repository | `QubesOS/qubes-mgmt-salt-dom0-virtual-machines` (`main` `e0836d5424d984fa4e3ba69509889efd44bb7dfe`) |
| Shipped R4.3.2 package | `qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41.noarch` (`qvm/sys-gui-gpu.sls:55-82`) |
| Boundary crossed | Opt-in restricted `sys-gui-gpu` (`policy.Ask` agent) + `sys-usb` -> `dom0` root `qubes.InputMouse` / `qubes.InputKeyboard` |
| Configuration | Opt-in (`qvm.sys-gui-gpu` with non-`rwx` `admin-global-permissions` and `mouse-action: ask` [default] or `keyboard-action: ask`) |
| Severity / proposed tag | **LOW** (`[sec:low]`, opt-in GUI domain policy tightening) |
| Upstream disposition | Security/hardening finding (opt-in `sys-gui-gpu` boundary; needs live Qubes E2E verification lane before PR/issue submission) |
| Evidence | `poc/test_finding_03.py`, `poc/before.txt`, `poc/after.txt`, `patch/0001-sys-gui-gpu-restrict-ask-input-policy-target-to-sys-.patch` |

## Mechanics & Fix

In `qvm/sys-gui-gpu.sls`, the `allow` branches (`lines 58, 66`) already force `allow user=root target=sys-gui-gpu` so `dom0` never receives USB input events when the physical GPU belongs to `sys-gui-gpu`. In contrast, the `ask` branches (`lines 56, 64`, modified during `#9980`) only set `default_target=sys-gui-gpu`. Adding `target=sys-gui-gpu` (`ask user=root target=sys-gui-gpu default_target=sys-gui-gpu`) makes `Ask.evaluate()` set `targets_for_ask = ['sys-gui-gpu']` (satisfying `default_target in targets_for_ask` so `#9980` cannot recur) while rejecting `allow:dom0` with `AccessDenied`.

- Pre-fix (`poc/before.txt`): `test_finding_03.py` FAILS (`qubes.InputMouse ask targets still include dom0: ['dom0', 'sys-gui-gpu']`, and `handle_user_response(True, 'dom0')` succeeds).
- Post-fix (`poc/after.txt`): `1 passed in 0.05s` (`targets_for_ask == ['sys-gui-gpu']`, `dom0` raises `AccessDenied`), `git apply --check --whitespace=error` exit `0`.
