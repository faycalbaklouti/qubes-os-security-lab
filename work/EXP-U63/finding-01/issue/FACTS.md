# Fact list for the finding 01 issue (D1.1), with placement

V = visible, F = fold, P = proof folder only, X = drop. Every fact below is from this lane's live runs on 15 Dec (logs named in brackets) or from reading `main`.

| # | Fact | Place | Source |
|---|---|---|---|
| 1 | Symptom: right after `qvm-prefs anon-whonix template fedora-44-xfce` on the running qube, `qvm-tags anon-whonix list` no longer shows `anon-vm` or `sdwdate-gui-client`, although the qube still runs Whonix until it shuts down. | V | 10 log, STATE A2; 11 log, A3 (`/etc/whonix_version` 18, root volume `vm-whonix-workstation-18-root`) |
| 2 | Who hits it: anyone who changes the template of a running qube between a Whonix (or Kicksecure) template and another one on R4.4; the change is an explicit administrator action, not default behavior. | V | appvm.py `template_changed()` |
| 3 | Grounds: attacker is untrusted code in that running qube; it controls its own qrexec calls; dom0 policy rules keyed on `anon-vm` and `sdwdate-gui-client` decide them; shown live: `qubes.GetDate` refused before (90-default.policy:34), answered after (90-default.policy:35). | V | 10 log, A1/A2 guest calls and policy daemon lines |
| 4 | `qubes.OpenURL`, `qubes.OpenInVM`, `qubes.StartApp` from the qube to a non-Whonix qube go from `deny` (80-whonix.policy:43, 38, 48) to `ask` (90-default.policy:53, 49, 60); a live `qubes.OpenURL` call to `personal` showed the dom0 prompt instead of being refused. | V (one sentence) | 10 log A2, screenshot `f01-A3-ask-prompt.png`, 11 log A3 |
| 5 | Limit: no Tor bypass, IP address leak or code execution was shown; the user still has to accept a prompt for the OpenURL/OpenInVM/StartApp cases. | V | scope of the runs |
| 6 | User-visible side effect: dom0 shows "Denied: sdwdate-gui.ConnectCheck from anon-whonix to sys-whonix" about once a second until shutdown. | V (Actual) | screenshot; 11 log journal lines |
| 7 | Reverse direction: a running Fedora qube moved to `whonix-workstation-18` gets both tags at once; its `sdwdate-gui.ConnectCheck` to `sys-whonix` goes from refused to answered `y`, `sdwdate-gui.Connect` connects; `gui-events-max-delay=100` stays after the change is undone. | V (one sentence in Additional information) | 12 log B1-B4 |
| 8 | Kicksecure add-on behaves the same with `sdwdate-gui-client` (tested with a Debian template marked `kicksecure=1`; no Kicksecure template was tested). | V (half sentence) | 13 log |
| 9 | After shutdown the deferred template is applied and the tags match it. | V (Expected/Actual contrast) | 11 log A4/A5 |
| 10 | Cause: `qubes.property.__set__` stores the new `template` before firing `property-set:template`; the add-on handlers are attached to `LocalVM` and run before `AppVM.on_property_set_template`, which pins `active_template`; until then `active_template` falls back to `template`, so `check_with_template()` follows the new template. | V (one sentence + permalinks) | qubes/__init__.py:267, qubes/ext/__init__.py:48, qubes/events.py:172, qubes/vm/appvm.py:61-76 |
| 11 | R4.3 is not affected: it refuses a template change on a running qube. | V | release4.3 appvm.py:131-139 |
| 12 | Design choice for the fix: skip `property-set:template` in both add-ons while the qube is not halted, or pin `active_template` in core before `property-set:template` fires. A test-only guard in the add-ons removed the symptoms and kept halted changes, shutdown-time updates, new qubes and qubesd restarts working; the revert brought the symptoms back. | V (question) / P (arms) | 20-25 logs |
| 13 | Versions: `qubes-core-dom0` 4.4.1-1.99 (`main` fb2b66d8), `qubes-core-admin-addon-whonix` 4.4.0-1.4, `qubes-core-admin-addon-kicksecure` 4.3.2-1.6, R4.4 development build. | V (release line) / F | 00, 01 logs |
| 14 | Lab: nested KVM, KSM on at L0, host names, boot IDs. | X in the issue, P | logs |
| 15 | Mention @ben-grande (deferred templates). | V | his request, 14 Dec |
| 16 | The same finding was first reported by an earlier lane; this run is an independent re-run. | X | lane history |
