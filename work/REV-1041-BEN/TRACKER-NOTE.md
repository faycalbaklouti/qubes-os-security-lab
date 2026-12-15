# Tracker note (not for posting): two tag gaps next to QubesOS/qubes-core-admin#1041

Both are non-security (tags only make policy stricter or looser for a qube the administrator already chose to move) and in code we didn't write, so they stay in the tracker (user decision of 14 Dec; few unsolicited reviews). Neither was run on a live system.

## 1. A Whonix-Workstation qube moved to a Kicksecure template keeps `anon-vm`

What breaks: after `qvm-prefs <qube> template <kicksecure-template>` on a halted Whonix-Workstation qube, the qube keeps the `anon-vm` tag and gains `sdwdate-gui-client`, so the Whonix policy (for example the deny of `qubes.GetDate` and the Whonix-only `qubes.OpenURL` targets) keeps applying to a Kicksecure qube.

Why: `QubesWhonixExtension.apply_tags_and_features()` returns early when `vm.features.check_with_template("kicksecure", None)` is true, before the branch that discards `anon-vm` (qubes-core-admin-addon-whonix main cc2b3689, `qubeswhonix/__init__.py`, `apply_tags_and_features`). The Kicksecure add-on then adds `sdwdate-gui-client`.

How it was seen: unit level only, with the real add-on handlers on qubes-core-admin's `TC_90_AppVM` fixtures (evidence/scratch/result.txt, case `ws->kick halted`: `before=['anon-vm', 'sdwdate-gui-client'] after-change=['anon-vm', 'sdwdate-gui-client']`). It is the "Whonix to non-Whonix" case ben-grande asked the Whonix developers about on #1041, so it waits for their answer.

## 2. Qubes based on a template whose own template changes keep their tags

What may break (code reading only, raised by the GPT 6.3 Astra critic in COUNCIL/REV-1041-BEN-reply round 1): the add-ons re-tag a qube only on its own `property-set:template`, `property-reset:active_template`, `domain-add` and `domain-load` events. When the template of a disposable template changes, nothing fires on the disposables based on it: `apply_deferred_template()` (DispVM branch in `qubes/vm/appvm.py`) updates a disposable's storage at its next shutdown without resetting its own `active_template`. So those disposables keep the tags of the old template until qubesd restarts, and the `domain-load` at that restart recomputes them through the changed disposable template, also for a disposable that still runs the old volumes. This is older than deferred templates: changing a halted disposable template's template never re-tagged the disposables based on it.

Status: unverified. #1041 doesn't change this path, and the add-on change proposed on #1041 doesn't either (it covers a qube whose own template changes). Section G of the #1041 live runs used a Debian template without Whonix or Kicksecure features, so tags couldn't show it. Verify with a live run (disposable template moved between a Whonix-Workstation and a Fedora template, with a named disposable based on it) before anyone files it.
