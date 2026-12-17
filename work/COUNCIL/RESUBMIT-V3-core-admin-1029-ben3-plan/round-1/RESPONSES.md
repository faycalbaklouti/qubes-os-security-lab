# RESPONSES, plan round 1 (RESUBMIT-V3-core-admin-1029-ben3-plan), author Claude Opus 5.5

## Blocking

1. FIFO dump holds more than the middle qube's job. Accepted, verified in our Xen 4.19.6 checkout:
   `libxl_domain_core_dump()` (tools/libs/light/libxl_domain.c:590) starts with `AO_CREATE`, which calls
   `libxl__ctx_lock(ctx)` (libxl_internal.h:2506), and runs `xc_domain_dumpcore()` before `AO_INPROGRESS` releases
   it (line 2517). libvirt's libxl driver uses one `cfg->ctx` for every domain, so a blocked dump would stall
   libvirt for every qube on the shared host. Dropped. New method, confined to the middle qube and immediate:
   remove its vif with `xl network-detach <qube> 0` first. libvirt's record still lists the interface, so
   `libxlDomainDetachNetDevice()` fails in `libxl_mac_to_device_nic()` (libxl_nic.c:20-50, `ERROR_FAIL` or
   `ERROR_INVAL` when libxl has no such vif) for that qube only; Qubes' libvirt patch queue (0001-0020) doesn't
   touch this path. A dry check on one throwaway qube first: `virsh detach-device` fails at once and the other
   qubes' vifs are untouched. Cleanup is bounded: restart that qube. Evidence per arm: exit status and message of
   the command, the journal lines, each qube's vif backend and netvm, and default_netvm in qubes.xml.
2. "until its netvm is set again" overstates recovery. Accepted. A failed removal leaves `oldvalue` None on the
   retry, reapplying the default returns early in `on_property_reset_netvm()`, and an explicit set changes
   inheritance. With the xl method a retry fails again (libvirt's stale record). Texts claim only: the qube keeps
   its old interface until it restarts, and reapplying the default doesn't retry the detach. The PR stays a draft.
3. #1042 doesn't provide fail-closed here. Accepted: its helper uses `self.netvm` (already the new net qube in the
   set handler), runs only after a successful detach and skips shared addresses. The reply asks "Should a failed
   detach also block traffic through the old net qube?" and promises nothing about #1042.
4. "passes with commit 1" names the wrong tree. Accepted. test_212 arms: the reviewed tree ef1bd7e4 plus the test
   (fails), the revision (passes), the revision with only the catch reverted (fails). The attach-error subtest also
   runs on main plus commit 1 (passes) and on main (fails), which tests commit 1 on its own.
5. Live comparison misses ordinary use and persisted state. Accepted. Each arm records exit status, default_netvm in
   qubes.xml and in qubesd, vif backends and netvm of every test qube; state is reset between arms (qubes
   restarted, default back to the first net qube). Regression cases in the revision arm, and in the draft arm where
   they differ: an ordinary switch, reapplying the same default, a refused change (stopped target), a paused qube
   (deferred, applied on unpause), and a direct `qvm-prefs` set that fails (the error still reaches the caller).
   The packages are 4.3.53 plus the branch's commits (the dom0 runs 4.3); the unit tests run on the main-based
   branch. The proof says so.

## Non-blocking

1. Catch around `vm.fire_event()` in the set/reset loop, both exception types, traceback, one warning. Accepted.
2. Narrower wording ("a libvirt error for one qube mustn't stop later running qubes from switching"). Accepted.
3. Reject C and D; drop "No qubesd loop does this". Accepted; C's reason is the save ordering.
4. Subject. Accepted: `Continue default_netvm updates after a network error`; the body says the API call then saves
   the new default.
5. Test design. Accepted: TC_90_Qubes fixtures, autospecced mocks, the first receiver raises once, the attached
   receivers are compared with the two AppVMs that inherit the default (listed explicitly), at least one other
   receiver, the failed one not attached (detach case), the new default, one warning from that receiver's logger.
6. CI commands on base and head, attach-error case. Accepted (subtests for detach and attach errors).
7. Body. Accepted: keep ben's quoted sentence "Draft because a failed libvirt detach now leaves `netvm` changed but
   the old vif attached" verbatim (still true), keep the #1042 sentence, regenerate the rest from the final diff,
   testing in the bold spoiler, decisive folds, disclosure last, D2.6 and D6.
8. Reply. Accepted: the loop answer first, the remaining mismatch, the question; results and recovery on the proof.

CHOICE: A, with B as the open question; #1044 stays a draft.
