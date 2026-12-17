# RESPONSES, patch round 1 (RESUBMIT-V3-core-admin-1029-ben3-patch), author Claude Opus 5.5

`git diff --shortstat fb2b66d8`: before the round 3 files changed, 130 insertions(+), 33 deletions(-); after the
round the same (only commit 1's message changed; tree 6ffe600d050a9c3662df6133b439c9e4a441a8e8 before and after).

## Blocking

1. Commit 2 calls `detach_network()` on a running template that follows its own default (None). Rejected for this
   revision (C3.8 (d) for the change, (c) for the loop's selection), with this evidence:
   - Commit 2 is the move commit ben-grande reviewed, unchanged in content; the posted #1044 body already says
     "Changing `default_netvm` gives running templates that inherit it one extra `detach_network()` call, which
     returns without detaching."
   - For such a template the call is a no-op: `detach_network()` reads the interface from the libvirt XML and
     returns when there is none (net.py, `if eth is None: return`). A template whose netvm is at its default
     (None) has no interface in normal use: `netvm` set explicitly takes it out of the loop, and a reset to the
     default detaches it. Only a template given an interface by hand (xl or virsh) would differ, and then the
     detach makes it match its netvm. The live run records the host's running template (fedora-44-xfce, netvm
     default None) before every switch: no ethernet interface in its libvirt XML, nothing changes.
   - The loops counting templates as followers is also on main: main's `on_property_pre_set_netvm()` runs the
     stopped-target check for every qube the loop selects, so a running template already refuses a default_netvm
     change to a stopped net qube although its netvm stays None. Narrowing the selection changes which qubes both
     loops visit, beyond ben's request; it goes to the tracker as its own note, not into this PR.

## Non-blocking

1. Catch boundary. Accepted, unchanged.
2. Exception pair and warning. Accepted, unchanged.
3. Commit 2 scope. Accepted, unchanged.
4. Commit 1 subject. Accepted: `Continue default_netvm updates after an attach error`.
5. Commit 1 opening. Accepted: "An attach error while changing default_netvm leaves the later qubes disconnected."
   The save and on_domain_started_net() sentences stay. style-check: 0 failures, 0 warnings.
6. test_212 limits. Accepted: persistence, connectivity and recovery are claimed only from the live run.
7. Warning reasons. Accepted: size (the reviewed move commit is most of the 58 lines; the catch adds 9) and
   test-ratio (three behaviours, two failure cases of one) get their sentences in SUMMARY.md.

CHOICE: A; #1044 stays a draft; B is ben's question.
