# PLAN: ben-grande's review of draft QubesOS/qubes-core-admin#1044 (17 Dec 21:15 UTC)

Comment 7821201640, quoting our draft note "a failed libvirt detach now leaves `netvm` changed but the old vif
attached": "Ok, I don't like how it was and neither how it is now. It also doesn't fix the original issue:
https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4947852989, because `detach_network` failure can
break the loop also." (r4947852989: a later qube's refusal in the default_netvm loop left earlier qubes
disconnected.) Asked for: a libvirt error for one qube mustn't stop later running qubes from switching.
Not asked for: changes to the direct `netvm` path, #1029, #1042.

## Problem (head 1a23f94e, tree ef1bd7e4; main fb2b66d8 unchanged)
`Qubes.on_property_set_default_netvm()` fires `property-reset:netvm` on each qube that inherits the default, in name
order; on #1044 that reaches `on_property_set_netvm()`, which calls `detach_network()`, then `attach_network()`, and
nothing catches. A `libvirtError` for one running qube leaves the loop after the value is stored: later running
qubes keep their old vif while their netvm shows the new default, and the Admin API skips `app.save()`.

## Owner note
- Owner: the loop in `Qubes.on_property_set_default_netvm()` (qubes/app.py), the only place where one qube's error
  reaches the others. Each switch stays in `on_property_set_netvm()`; direct `qvm-prefs <qube> netvm` callers keep
  getting its errors, as attach errors today.
- Idiom: `NetVMMixin.on_domain_started_net()` catches `(qubes.exc.QubesException, libvirt.libvirtError)` per qube and
  logs `vm.log.warning("Cannot attach network", exc_info=1)`; `Storage.remove()` logs per volume and goes on.
- Siblings: `on_property_pre_set_default_netvm()` keeps propagating (a refusal refuses the whole change; pre-set
  writes nothing since #1044). The `default_dispvm` and `default_allowed_reboots` loops do no libvirt work.
- Places: qubes/app.py `on_property_set_default_netvm()`; qubes/tests/app.py one new test; commit messages.
- `except (qubes.exc.QubesException, libvirt.libvirtError)`: 2 places on base (net.py), 3 on head (one per loop that
  switches qubes' network; the net.py ones sit inside other loops).

## Options
A. Catch per qube in that loop, log `vm.log.warning("Cannot update network", exc_info=1)`, go on. About 6 lines.
   If a detach fails, the old interface can stay attached; reapplying the default doesn't retry the detach.
B. A, and block traffic through the old net qube for that qube. Nothing in qubesd does that today (the ordinary
   switch in #1042 calls its helper after the detach succeeds), so it's a policy question for ben, not code here.
C. Catch, then raise one error after the loop: the Admin API would skip `app.save()` while the qubes switched.
D. Detach in pre-set again: ben, r4959664519, "pre_event handlers should really avoid writing things".
Pick A; ask B: "Should a failed detach also block traffic through the old net qube?" #1044 stays a draft.

## Commits (tests in their own commit)
1. New first commit `Continue default_netvm updates after a network error` (app.py). Body: an attach error for one
   qube stops the loop before the Admin API saves the new default, and the later qubes stay without network (on
   main, detach is still in pre-set); log the error and go on with the others.
2. The reviewed `Detach the old net qube in property-set:netvm`, unchanged.
3. The tests commit plus `test_212` with subtests for a detach error and an attach error, each from default
   netvm1 with fresh mocks: the call raises `libvirtError` for `self.appvm_alt` only (first AppVM by name);
   setting default_netvm returns; `self.appvm` is attached after it; in the detach case appvm_alt isn't attached,
   in the attach case its one attach call raised; the new default; one warning on appvm_alt's logger.
Arms (tests commit applied to every tree): test_212 on tree ef1bd7e4 (fails), on the revision (passes), with only
the catch reverted (fails); on main plus commit 1 the attach subtest passes and the detach subtest fails; on main
both fail. Full unit suite and lint on main and on the head in the CI container; style-check on 3 commit messages
and `--kind shape`; patch round; shape round on the exact tree.

## Live proof (perf3bm, KSM off, /root/e2e/LOCK, SWAP.log, `rpm -V` back to stock, boot_id recorded)
Throwaway net qubes A, B and a stopped C; three running PVH qubes on the default net qube, named so the failing one
sorts second. Guard with the loop's own predicate, before each switch: every running or paused qube outside the test
set whose netvm is at its default must be a running TemplateVM (default netvm None) with no `interface
type='ethernet'` in its live libvirt XML (`detach_network()` reads the interface from libvirt); otherwise stop
before any change. Record the default_netvm state first, require it unset, restore it from an EXIT trap.
The failure: `xl network-detach` the middle qube's vif first, so libvirt's record still lists it and its detach
fails at once. Dry check first on one qube: backend gone, `virsh domiflist` still lists it, `virsh detach-device`
raises within seconds; otherwise no arms and the method is reported inconclusive. Cleanup is a restart.
Arms, each from a reset state: stock 4.3.53, the draft's package `.r1029`, the revision built on 4.3.53, stock
again. Per arm: `qubes-prefs default_netvm B` exit status and message, journal lines, vif backend and netvm of
every test qube before and after, default_netvm in qubesd and in qubes.xml. On the draft and the revision, each
from a reset state: ordinary switch, same default again, refused change to stopped C, a paused qube (deferred,
applied on unpause), a failing direct `qvm-prefs <middle> netvm B` (non-zero exit). Stock adds the same-default
baseline. At the end `qubes-prefs -D default_netvm`, checked in qubesd and qubes.xml, before the LOCK is released.
Packages are 4.3.53 plus the commits; unit tests run on the main-based branch.

## Texts
Body regenerated from the final diff (prose_writer.py), keeps ben's quoted sentence verbatim and the #1042 sentence,
testing in the bold spoiler, decisive folds, one cut-only round. Reply, a top-level comment on #1044 after the push:
the loop answer first, the remaining mismatch, the B question; results and recovery on the proof page. Disclosure
names the writer and reviewer of each step.

## Decision (after plan rounds 1-3, GPT 6.3 Astra)
A, as the critic chose in all three rounds; B goes to ben as a question and #1044 stays a draft. Round 3's one
blocking point (the template guard of the live script) is fixed in the script; the orchestrator settles it.
