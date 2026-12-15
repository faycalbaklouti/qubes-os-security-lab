# EXP-U36 Finding 01: First deferred template change on a running qube immediately flips Whonix and Kicksecure tags and tag-based qrexec policies (`[sec:low]`)

## Security grounds (Qubes OS threat model)

1. **Attacker and what they control:** Untrusted code executing inside a compromised running Whonix Workstation qube (for example `anon-whonix`) or inside a compromised running non-Whonix AppVM (for example a clearnet Fedora qube).
2. **Boundary crossed:** Qube-to-`dom0` and cross-qube qrexec policy boundary governed by the `anon-vm` and `sdwdate-gui-client` tags (`/etc/qubes/policy.d/90-default.policy:34` `qubes.GetDate` clock-correlation protection, `/etc/qubes/policy.d/80-whonix.policy:38,40,43` `qubes.OpenInVM`/`qubes.OpenURL` isolation from non-Whonix qubes, and `/etc/qubes/policy.d/80-whonix.policy:6,24` `sdwdate-gui.Connect`/`whonix.NewStatus` access to `sys-whonix`).
3. **Precondition:** Default Qubes OS R4.4 (devel) installation with `qubes-core-admin-addon-whonix` 4.4.0 (`main` `cc2b3689`) and `qubes-core-dom0` 4.4.1 (`main` `e4f81ba169bc`). While the qube is running, the `dom0` user (or a management qube permitted `admin.vm.property.Set+template`) changes the qube's `template` between a Whonix and a non-Whonix template, relying on R4.4's deferred-template contract (`active_template` keeps the old template until shutdown).
4. **What was shown:** Live in R4.4 nested lab `u36` (`logs/w1_whonix.py.log`, dom0 `boot_id=dd0eb0cf-7552-4e84-ad92-4d162043bd03`):
   - **Running Whonix Workstation switched to Fedora (`W2`, `anon-whonix`, `template: whonix-workstation-18 -> fedora-44-xfce`):** `active_template` stays `whonix-workstation-18` and the guest remains booted on Whonix (`/etc/os-release` `ID=whonix`, `/qubes-base-template = whonix-workstation-18`, `netvm = sys-whonix`), yet `qubesd` strips `anon-vm` and `sdwdate-gui-client` immediately. Inside the running Whonix qube, `qrexec-client-vm @default qubes.GetDate` changes from `Request refused` to returning `dom0`'s exact unrandomized clock (`2026-12-14T17:28:24+00:00`), and `qubes.OpenURL` / `qubes.OpenInVM` to non-Whonix qubes (`personal`) change from hard `deny` (`80-whonix.policy:38,43`) to `ask` (`90-default.policy:49,53`).
   - **Running Fedora AppVM switched to Whonix (`W1`, `work-test`, `template: fedora-44-xfce -> whonix-workstation-18`):** `active_template` stays `fedora-44-xfce` and the guest remains booted on Fedora (`ID=fedora`), yet `qubesd` adds `anon-vm` and `sdwdate-gui-client` immediately (`whonix.NewStatus` and `sdwdate-gui.Connect` to `sys-whonix` flip from `deny` to `allow`) and permanently sets `gui-events-max-delay=100` on the qube even if the deferred template change is reverted before shutdown.

Priority is rated `low` (`sec:low`) because exploitation requires an administrator or management qube to initiate a deferred template switch across the Whonix/non-Whonix boundary while the qube is running, and Qubes OS 4.3 (`release4.3`) is unaffected because it forbids changing `template` on a running qube.

## Root cause

Commit `d37c4d1` in `QubesOS/qubes-core-admin-addon-whonix` ("Query active template instead of deferred one", mirrored by `a889f19` in `QubesOS/qubes-core-admin-addon-kicksecure`) listens to `("property-set:template", "property-reset:active_template")` and calls `vm.features.check_with_template("whonix-ws", None)` (which queries `active_template` by default).

However, on the **first** `template` change of a running qube (`active_template` still at its default `lambda self: self.template`):
1. `qubes.property.__set__` (`qubes/__init__.py:267-275`) writes `instance._property_init(self, value)` (`_qubesprop_template = newvalue`) **before** firing `property-set:template`.
2. For post-events (`pre_event=False`), `Emitter._get_ordered_mro` (`qubes/events.py:172-176`) reverses the MRO (`BaseVM -> LocalVM -> QubesVM -> DVMTemplateMixin -> AppVM -> DispVM`), and `_get_handler_funcs` (`qubes/events.py:194-198`) sorts `ha_bound` extension handlers first.
3. Consequently, `QubesWhonixExtension.on_property_set_template` and `QubesKicksecureExtension.on_property_set_template` (registered on `BaseVM`) execute **before** `AppVM.on_property_set_template` (`qubes/vm/appvm.py:70-72`, `template_changed()`) sets `vm.active_template = oldvalue`.
4. At the moment the add-on handlers run, `vm.active_template` evaluates its default lambda `self.template`, returning `newvalue` (the deferred template) instead of `oldvalue` (the active template). After `AppVM.on_property_set_template` subsequently sets `vm.active_template = oldvalue`, `property-set:active_template` fires, which neither add-on handles. (A *second* template change while still running sees the already-pinned `vm.active_template` and restores the original tags — verified in `logs/d1_appvm.py.log` `S2b`.)

## Duplicate check

Checked `/srv/qubes-lab/tracker/docs/submissions.md`, `JUDGE-QUEUE/{items,claimed,done,held}`, `GITHUB-SNAPSHOT/INDEX.json` (240 items at `2026-12-14T18:11:55Z`), and upstream GitHub search (`logs/gh-search-dup-whonix-tags.json`): no existing issue or PR covers this bug. Our only open PR on `qubes-core-admin-addon-whonix` is `#32` (`anon-timezone`).

## Evidence & reproduction

- Evidence tier: **live nested Qubes OS R4.4 lab** (`u36` on `aws4`, KSM on at L0, dom0 `boot_id=dd0eb0cf-7552-4e84-ad92-4d162043bd03`).
- Scripts and verbatim trace: `poc/w1_whonix.py`, `poc/u36pol.py`, `poc/w1_whonix.py.log`.
- Fix design and verification requirements for the Fable 5.2 writer step: `patch/PATCH-SPEC.md`.
