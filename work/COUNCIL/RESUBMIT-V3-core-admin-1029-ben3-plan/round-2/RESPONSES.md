# RESPONSES, plan round 2 (RESUBMIT-V3-core-admin-1029-ben3-plan), author Claude Opus 5.5

## Blocking

1. "keeps its old interface until it restarts" overstates. Accepted. Texts say: "If the detach fails, the old
   interface can stay attached. Reapplying the default doesn't retry the detach." Ben's quoted sentence stays
   verbatim and is followed by that qualification. The proof says the live failure was made by removing the vif
   with `xl network-detach` first, so in that run the failed qube has a stale libvirt record and no vif; it shows
   the loop going on, not a retained interface. No recovery claim beyond that.
2. The isolation check excluded templates. Accepted. The guard now applies the loop's own predicate: every running
   or paused qube outside the test set whose `netvm` is at its default (`qvm-prefs` flag `D`) is listed. The run
   aborts (or waits for a quiet host) if any of them is paused, or is anything but a TemplateVM whose default netvm
   is None (`TemplateVM.netvm` has `default=None`, qubes/vm/templatevm.py:60-68). For such a running template the
   loop fires `property-set:netvm` with newvalue None; the set handler's `detach_network()` finds no interface and
   returns, and its netvm stays None. The run records that template's vif list and netvm before and after each
   switch. The original default_netvm (unset on the host) is restored with `qubes-prefs -D default_netvm` and
   checked in qubesd (`qubes-prefs`, flag `D`) and in qubes.xml (no `default_netvm` property) before the LOCK is
   released.

## Non-blocking

1. Warning text. Accepted: `vm.log.warning("Cannot update network", exc_info=1)`.
2. Commit 1 body. Accepted: "An attach error for one of them stops the loop before the Admin API saves the new
   default"; the fix paragraph only says it logs and goes on.
3. Test arms and subtests. Accepted: the tests commit (with `_add_netvm`) is applied to both main-based trees; each
   subtest resets the default to the first net qube and uses fresh mocks; the attach case asserts that the failed
   receiver's attach was attempted once and raised and that the other AppVM's attach was called after it.
4. Dry check. Accepted: before the arms, on one throwaway qube, the run checks that after `xl network-detach` the
   backend is gone (`xl network-list` empty), libvirt still lists the interface (`virsh domiflist`), and a real
   `virsh detach-device` with that interface raises within seconds. If any fails, the arms are not run and the
   proof says the method was inconclusive. The first and last qubes' backends are recorded before and after each
   switch.
5. Regression cases on both packages. Accepted: ordinary switch, same default again, refused change to a stopped net
   qube, paused qube, failing direct set; on the draft's package and on the revision, each from a reset state; the
   stock arm adds the same-default baseline. The direct-set check asserts a non-zero exit, not a message. Suite and
   lint on main and on the head.
6. #1042 wording. Accepted: "The ordinary switch in #1042 calls the helper after the detach succeeds."
7. Texts. Accepted as planned.

CHOICE: A; B stays a question for ben; #1044 stays a draft.
