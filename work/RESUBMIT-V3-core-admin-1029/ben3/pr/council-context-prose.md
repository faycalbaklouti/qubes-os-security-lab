# Context for the prose round: revised body of draft PR QubesOS/qubes-core-admin#1044

The fact sheet the text was written from follows. Keep ben-grande's quoted sentence ("Draft because a failed libvirt
detach now leaves `netvm` changed but the old vif attached.") and the #1042 sentence verbatim; the four trace folds
are verbatim log excerpts (lab qube names mapped to roles) and must not be cut inside. Plan round 1 narrowed the loop
claim to libvirt errors (the catch covers QubesException and libvirtError, not every failure); keep that scope.

# Facts for the revised body of draft PR QubesOS/qubes-core-admin#1044

Input for prose_writer.py, not a text to post. Written 17 Dec 2026 by Claude Opus 5.5 from main fb2b66d8 and the
branch netvm-detach-on-set (head 3aa7b55d, tree 6ffe600d), after the shape review said ship. The PR stays a draft.

## Title, unchanged

Detach the old net qube in property-set:netvm [bug:low]

## Why the revision exists

ben-grande on #1044 (comment 7821201640, 17 Dec 21:15 UTC), quoting the body's sentence "Draft because a failed
libvirt detach now leaves `netvm` changed but the old vif attached": "Ok, I don't like how it was and neither how it
is now. It also doesn't fix the original issue: https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4947852989,
because `detach_network` failure can break the loop also." The reply to him is a separate comment.

## Keep these sentences of the posted body verbatim (visible)

K1. "Reapplying the default net qube disconnects running qubes that inherit it. `property-pre-set:netvm` detaches
    them, but `property-reset:netvm` skips reattachment because the values match."
K2. "If a pre-set handler refuses a `default_netvm` change, earlier running qubes stay disconnected and paused ones
    keep a deferred change. Today, handlers can refuse only before the first detach. ben-grande raised the later case
    in #1029."
K3. "Pre-set now only checks the new value. `property-set:netvm` detaches the old vif just before attaching the new
    net qube, or defers the change for a paused qube. Deferred removals also fire `property-set:netvm`.
    `detach_network()` now gets the interface from the libvirt domain instead of `netvm`."
K4. "Draft because a failed libvirt detach now leaves `netvm` changed but the old vif attached." (ben quoted it)
K5. "#1042 conflicts in `property-pre-set:netvm` (`qubes/vm/mix/net.py`). Once either merges, I'll rebase the other."

## New visible facts

N1 (after K3). The loop that applies a new default_netvm used to stop at the first qube whose detach or attach
    raised: the qubes after it kept their old interface (with the move) or none (on main), and the Admin API call
    failed before qubes.xml was saved. A new first commit catches that error for each qube, logs it on the qube's
    log and goes on with the others, as on_domain_started_net() does for attach errors when a net qube starts; the
    call then returns and the new default is saved. A direct `netvm` change still returns the error to its caller.
N2 (after K4, replacing the old retry sentence and the old question). That qube can keep its old interface, also on
    a change to none, and reapplying the default doesn't retry the detach. Open point, without a question mark here
    (the reply asks it): whether a failed detach should also block that qube's traffic through the old net qube.

## Testing and verification (bold spoiler, short plain paragraphs)

T1. Bare-metal Qubes OS 4.3.2 (KSM off). qubes-core-dom0 4.3.53 rebuilt three times from the repository's spec:
    stock, with the posted two commits, with all three commits. Installed each, then the signed stock package again.
T2. Setup: two running net qubes A and B; three running qubes that follow the default net qube A. The second
    qube's libvirt detach was made to fail by removing its vif with `xl network-detach` first, so libvirt still
    lists an interface libxl no longer has (`virsh detach-device` then fails at once: "An error occurred, but the
    cause is unknown"). Then `qubes-prefs default_netvm B`.
T3. Stock: refused (exit 1), default stays A, the first qube is left without a vif. Posted commits: exit 1, the
    first qube moves to B, the third keeps its vif on A while its netvm shows B, and qubes.xml keeps A. All three
    commits: exit 0, the first and third qubes move to B and reach B, one warning "Cannot update network" for the
    second, default B saved in qubes.xml. Stock again: as stock. Reapplying the same default on stock removed the vifs of all three running qubes; on the posted commits and with all three commits, none lost its vif.
T4. Also with all three commits, each from a reset state: an ordinary switch (all three reach B), the same default
    again (no qube loses its vif), a change to a halted net qube (refused, nothing changes), a paused qube (keeps its
    vif until unpaused, then moves), and a direct `qvm-prefs <qube> netvm` whose detach fails (exit 1). The same on
    the posted commits.
T5. Unit tests in the repository's CI container: test_212 (a libvirt error on detach, then on attach, for one of two
    running qubes) fails on the posted head and with the new commit reverted, and passes with it; on main with only
    the new commit its attach case passes and its detach case fails. test_210 and test_211 as before. Full unit
    suite: the same 51 failures and errors as main (storage and initial-pool tests of the container). black, pylint
    10.00/10 and mypy as on main.
T6. Not shown live: a detach that fails while the interface is still attached (the injected failure removed it
    first); in this run the second qube had no vif, and restarting it connects it to B.
T7. Proof page: PROOF_URL

## Decisive trace folds, verbatim: use these four blocks exactly, each in its own plain <details> fold below the bold spoiler

Fold summary "Stock 4.3.53: change refused, qube-1 left without a vif":
```
$ qubes-prefs default_netvm net-b
qubes-prefs: error: Failed to access 'default_netvm' property
exit code 1
ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.property.Set' dest=b'dom0' arg=b'default_netvm' len(untrusted_payload)=15
libvirt.libvirtError: An error occurred, but the cause is unknown
default_netvm in qubesd: [- net-a]; in qubes.xml: [<property name="default_netvm">net-a</property>]
domids: net-a=1212 net-b=1213
qube-1: netvm=[D net-a] state=Running vifs=[] libvirt-interfaces=0 deferred-netvm-original=[]
qube-2: netvm=[D net-a] state=Running vifs=[] libvirt-interfaces=1 deferred-netvm-original=[]
qube-3: netvm=[D net-a] state=Running vifs=[backend=1212 state=4 ] libvirt-interfaces=1 deferred-netvm-original=[]
ping 10.250.2.1 from qube-1: exit 2
ping 10.250.2.1 from qube-3: exit 1
```

Fold summary "Posted commits: the loop stops, qube-3 stays on net-a":
```
$ qubes-prefs default_netvm net-b
qubes-prefs: error: Failed to access 'default_netvm' property
exit code 1
ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.property.Set' dest=b'dom0' arg=b'default_netvm' len(untrusted_payload)=15
libvirt.libvirtError: An error occurred, but the cause is unknown
default_netvm in qubesd: [- net-b]; in qubes.xml: [<property name="default_netvm">net-a</property>]
domids: net-a=1212 net-b=1213
qube-1: netvm=[D net-b] state=Running vifs=[backend=1213 state=4 ] libvirt-interfaces=1 deferred-netvm-original=[]
qube-2: netvm=[D net-b] state=Running vifs=[] libvirt-interfaces=1 deferred-netvm-original=[]
qube-3: netvm=[D net-b] state=Running vifs=[backend=1212 state=4 ] libvirt-interfaces=1 deferred-netvm-original=[]
ping 10.250.2.1 from qube-1: exit 0
ping 10.250.2.1 from qube-3: exit 1
```

Fold summary "All three commits: the loop goes on, the default is saved":
```
$ qubes-prefs default_netvm net-b
exit code 0
WARNING: vm.qube-2: Cannot update network
libvirt.libvirtError: An error occurred, but the cause is unknown
default_netvm in qubesd: [- net-b]; in qubes.xml: [<property name="default_netvm">net-b</property>]
domids: net-a=1212 net-b=1213
qube-1: netvm=[D net-b] state=Running vifs=[backend=1213 state=4 ] libvirt-interfaces=1 deferred-netvm-original=[]
qube-2: netvm=[D net-b] state=Running vifs=[] libvirt-interfaces=1 deferred-netvm-original=[]
qube-3: netvm=[D net-b] state=Running vifs=[backend=1213 state=4 ] libvirt-interfaces=1 deferred-netvm-original=[]
ping 10.250.2.1 from qube-1: exit 0
ping 10.250.2.1 from qube-3: exit 0
```

Fold summary "Unit tests":
```
$ python3 -m pytest -v qubes/tests/app.py::TC_90_Qubes::test_208_default_netvm_change qubes/tests/app.py::TC_90_Qubes::test_209_default_netvm_reset qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_set_same qubes/tests/app.py::TC_90_Qubes::test_211_default_netvm_change_refused qubes/tests/app.py::TC_90_Qubes::test_212_default_netvm_change_network_error qubes/tests/vm/mix/net.py
== posted head + tests commit
SUBFAILED[detach_network] qubes/tests/app.py::TC_90_Qubes::test_212_default_netvm_change_network_error
SUBFAILED[attach_network] qubes/tests/app.py::TC_90_Qubes::test_212_default_netvm_change_network_error
2 failed, 18 passed, 1 skipped, 26 subtests passed in 2.84s
== this branch
18 passed, 1 skipped, 28 subtests passed in 2.58s
== this branch, first commit reverted
SUBFAILED[detach_network] qubes/tests/app.py::TC_90_Qubes::test_212_default_netvm_change_network_error
SUBFAILED[attach_network] qubes/tests/app.py::TC_90_Qubes::test_212_default_netvm_change_network_error
2 failed, 18 passed, 1 skipped, 26 subtests passed in 2.81s
== main + first commit + tests commit
SUBFAILED[detach_network] qubes/tests/app.py::TC_90_Qubes::test_212_default_netvm_change_network_error
3 failed, 16 passed, 1 skipped, 27 subtests passed in 2.82s
```

## Trailer, exactly (last lines)

For: https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519

Written with AI assistance: the changes and their tests were written by Claude Opus 5.5 and reviewed by GPT 6.3 Astra, this text was drafted by WRITER_MODEL and trimmed by GPT 6.3 Astra, and scripts ran the tests on a bare-metal Qubes OS 4.3.2 host; nothing was checked by hand.

## Leave out

#1029's HVM tests, Windows, libxl and the stubdomain, lane and host names, our earlier replies, the template's no-op
detach lookup unless the posted sentence about it is kept in the spoiler (keep it there, one sentence).
