Title: sys-gui-gpu: restrict ask input policy target to sys-gui-gpu [sec:low]

In `qvm/sys-gui-gpu.sls`, the `allow` branches set `target=sys-gui-gpu`, whereas the `ask` branches only set `default_target=sys-gui-gpu`. Without `target=sys-gui-gpu`, `Ask.evaluate()` includes `dom0` in `targets_for_ask`, allowing `policy.Ask` responses from a restricted `sys-gui-gpu` (`admin-global-permissions: 'ro'` or unset) to route `sys-usb`'s root `qubes.InputMouse` or `qubes.InputKeyboard` stream to `dom0`.

Add `target=sys-gui-gpu` to the `ask` branches in `45-sys-gui-gpu.policy` so `targets_for_ask` contains only `sys-gui-gpu` while keeping `default_target=sys-gui-gpu` pre-selected.

### Verification
- Policy evaluation tests (`finding-03/poc/test_finding_03.py` against `qrexec.policy.parser.StringPolicy` on `e0836d54`).
- Pending before opening PR (Rule 6a): live Qubes OS 4.3.2 `dom0` `qubesctl` state render & `qrexec-policy-exec` end-to-end run (`EXP-U17-ver`) + tracker proof permalink.

Written with AI assistance.
