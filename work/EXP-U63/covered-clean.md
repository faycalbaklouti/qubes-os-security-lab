# EXP-U63: surfaces checked that held up

All on the same lab and versions as the findings (Qubes OS 4.4.1 Rdevel, `qubes-core-dom0` 4.4.1-1.99 = qubes-core-admin `main` fb2b66d8a11b, addon-whonix cc2b3689, addon-kicksecure a889f199; nested, KSM on at L0, dom0 KSM off). "Live" means observed in the lab; "source" means read at those commits.

| Surface | What was checked | Result | Evidence |
|---|---|---|---|
| Deferred template change on a running AppVM | root volume and running system while the change is pending; application at shutdown | the root volume stays on the old template (`vm-whonix-workstation-18-root`, `vm-fedora-44-xfce-root`), xid unchanged; at shutdown `active_template` resets and the next boot uses the new template | live, logs 10, 11, 12 |
| Whonix and Kicksecure tags outside the pending window | tag changes on halted qubes; tags after the deferred template is applied at shutdown; tags of a new qube on `whonix-workstation-18`; tags after a qubesd restart | all match the template in use, in all three fix arms | live, logs 21, 23, 25 (T3-T7) |
| Changing the template back while the change is pending | `qvm-prefs ... template <old>` on the running qube | `active_template` resets to default and the add-ons re-apply the tags (`property-reset:active_template`); only `gui-events-max-delay` stays | live, logs 12, 21 (T1b, T2) |
| Other `property-set:template` handlers in core | does any core extension read the new template too early? | no core extension handles `property-set:template`; `DVMTemplateMixin`'s handler returns while the qube runs (`qubes/vm/mix/dvmtemplate.py:495-512`); `DispVM`'s handler calls the same `template_changed()` (`dispvm.py:941-958`, named disposables, not run) | source |
| R4.3 template changes | can a running qube's template be changed on `release4.3` (d092db8b)? | no: `on_property_pre_set_template` raises "Cannot change template while qube is running" (`qubes/vm/appvm.py:131-139`), so 01 and 02 cannot occur there | source |
| `qubes.Log` default policy | is the opt-in service reachable by default? | no rule in `/etc/qubes/policy.d`; a call from `work` to `logvm` is refused | live, log 70; policy evaluation after the test policy was removed, log 72 |
| `qubes.NotifyUpdates` input check | non-ASCII digits; up to 4,300 digits | `bytes.isdigit()` accepts only ASCII digits (source, `qubes/api/misc.py:140-144`); 1 and 4,300-digit payloads are handled (rc 0) | live, log 50; source |
| `vm-config` values up to 3,071 bytes | running and fresh halted qubes | set, exported to QubesDB and readable in the guest (3,071 bytes); the qube starts | live, log 40 (V1, V4) |
| Failed start after an oversized `vm-config` value | can the leftover paused domain be cleared without restarting qubesd? | yes, `qvm-kill` returns the qube to `Halted` and the Xen domain is gone | live, log 40 (V3) |
| Disposables with `clone=False` on `active_template` (test-only) | does the change remove the invalid `qubes.xml` entry and keep qubesd restartable? | yes (`NRestarts=0`); note that the new disposable then boots the deferred template's root | live, logs 33, 36 |
| Shutdowns that end before the timeout | three trials ending at 17.96-19.38 s against a 20 s timeout | qubesd reported `Halted` each time | live, log 60 |
| Installed files against upstream | SHA-256 of the scope files | all match the commits named above | logs 00, 01, 03-upstream-hashes.txt |
