# Decision: QubesOS/qubes-core-admin#1011, rewrite (1093 added lines become 47)

Decided on 14 Dec 2026 by Claude Fable 5.2, as the code author under the rules adopted that day.

## The PR

"vm/net: refuse two running qubes with one IP on a NetVM [bug:low]", head a64b06fa, one commit:
`qubes/vm/mix/net.py` +400/-30, `qubes/app.py` +27/-1, tests +666. It is open since 10 Dec for
QubesOS/qubes-issues#11365, which we opened the same day. Nobody but the coverage bot has commented on the PR
(re-read on 14 Dec at 19:46 UTC, PR-1011/gh-recheck-1945/). On the issue unman and marmarek commented on
11 Dec, last at 13:04 UTC.

## Decision

Rewrite, much smaller. One commit replaces the PR's commit: 39d534652dfdd28f9a80beea9554770571037a8c on main
a9419362, tree 0b14d66f31a8bc8c00b91d2e36c9c2d473f75d4a. `git diff --shortstat` against the base: before
`3 files changed, 1093 insertions(+), 31 deletions(-)`, after `2 files changed, 47 insertions(+)` (24 lines in
`qubes/vm/mix/net.py`, 23 in its test file).

The commit adds one `domain-pre-start` handler to `NetVMMixin`. It refuses to start a qube while another qube
that is not halted, on the same net qube, has one of its IP addresses.

## Owner of the state

The net qube's `/qubes-firewall/<ip>/` and `/mapped-ip/<ip>/` entries are written by
`reload_firewall_for_vm()` and `set_mapped_ip_info_for_vm()`. When a qube starts, `NetVMMixin.on_pre_spawn()`
calls both. So the start of the second qube is the moment the running qube's rules are replaced, and
`NetVMMixin` owns it.

A start is refused in this repository by a `domain-pre-start` handler that raises: `DVMTemplateMixin`, the
backup-restore extension and the PCI extension do it. That event fires at the beginning of `start()`, before the
net qube is started, memory is requested and storage is started. The new handler sits beside
`NetVMMixin.on_pre_spawn()` and raises `qubes.exc.QubesVMError` with a message, as the backup-restore extension
does.

## Why the code on the PR head does not stay

- It answers the issue with new state. A new attribute, `_active_net`, tracks each running qube's live
  interface, 19 lines read or write it, and it has to stay in sync with libvirt. The repository already knows
  which qubes run and which addresses they have.
- It is 458 changed non-test lines in 16 new functions for a symptom that one check at start removes. The
  median commit here changes 5 non-test lines (repository guide, section 5).
- It changes behaviour that the issue did not ask for and that marmarek spoke against on the issue: `ip` and
  `ip6` are no longer copied by a clone ("Clone is supposed to make a copy of a qube"), and it changes how qid
  and dispid are allocated.
- It adds setters for `ip`, `ip6`, `netvm` and `default_netvm` and changes three functions that write the net
  qube's QubesDB. Each of those is a second place that decides what a start may do.
- Its commit message carries a `Co-authored-by` trailer for a tool.

## What the rewrite gives up

The PR head also refused changes of `netvm`, `default_netvm` and `ip` on a running qube that would end in a
duplicate. The rewrite does not check those. Done properly, a check on a live `netvm` change needs a helper, a
second call site and a validation of all qubes of a changed `default_netvm` before the first is detached; a
live `ip` change stays open even then, because the running interface keeps the old address. Nobody asked for
that code: the evidence for it is unman's remark that "there is nothing to stop them from running at the same
time" and our own comment of 11 Dec, which described the old head. The reply that goes with the revision
corrects that comment (FACTS.md). The uncovered cases are in TRACKER-NOTES.md.

Also not covered: two qubes that libvirt doesn't know yet (never started) and that are started at the same
moment. On main a qube that libvirt knows is marked "Transient" before `domain-pre-start` fires, so the second
of two such starts is refused. On 4.3 the power state comes from libvirt alone, so there any two starts at the
same moment can both pass.

## Why not withdraw

The issue is real and was reproduced on a stock system: a clone of a running qube with a manually set IP
started, and the running qube's `drop` rule in the firewall qube became the clone's `accept`. marmarek's answer
on the issue names the condition himself: the same IP on several qubes "should be okay, as long as they are not
running at the same time". The rewrite checks exactly that, at the place where the repository refuses starts.

## Is it a security item

No. The tag stays `bug:low`, the tag of the issue. The firewall of a running qube is replaced by that of
another qube, which undoes a restriction the user configured. The precondition is an action by the
administrator in dom0: two qubes with the same manually set IP on one net qube, running together. No attacker
controls that, so the four grounds (attacker, boundary, precondition, what was shown) give no attacker and the
kind is `bug`. The issue's labels on 14 Dec are `C: core`, `C: networking`, `needs diagnosis`, `pr submitted`
and `affects-4.3`; nobody labelled it `security`.

This matters for the stop on non-security submissions (user, 14 Dec). The item is a revision of an open PR that
takes it from 1093 added lines to 47, and it comes with a correction of a statement of ours on the issue that
no longer holds. The queue item says so and leaves the push to the judge.

## What it was tested with

- The unit test, three arms and five mutations: it fails on main, passes with the commit and fails again after a
  revert, and each condition of the check removed in turn makes it fail (PR-1011/logs/unit-arms-and-mutations.txt).
- CI's test and lint commands on main and on the branch: 1073 tests pass against 1072 on main, the same 50
  container failures on both, black, pylint and mypy as on main (PR-1011/logs/ci-commands-1011.txt).
- A live run on bare-metal Qubes OS 4.3.2 with `qubes-core-dom0` 4.3.53 rebuilt as an RPM with the commit, three
  arms in one session (signed package, rebuilt package, signed package again): PR-1011/logs/live/. With the
  signed package the clone of a running qube starts, the rule for the shared address in the firewall qube becomes
  the clone's `accept`, and the clone's ping gets a reply. With the commit the start is refused and the rule
  stays `drop`. Still working with the commit: the clone starts once the original is halted, a clone with an
  automatic IP runs beside the original, the same IP behind another net qube runs at the same time, and a
  refused start leaves the volume revisions as they were.
- The same run shows the limits: two qubes started at the same moment both start (two halted qubes, two qubes
  that were never started, two preloaded disposables), with and without the commit. A second disposable of a
  disposable template with a manually set IP is refused while the first runs.
- Not run live: a build of main. qubesd from main does not keep running on the libvirt of Qubes OS 4.3.2
  (NOTES.md, incident of 20:02 UTC).

The proof folder uses the third session of the day (21:44 to 21:54 UTC). Session 1 ended in the incident with
the build of main. Session 2 ran with a flaw in the test (a leftover firewall rule, NOTES.md) and is kept in
PR-1011/logs/live-session-2/ as an earlier run; its results agree with session 3.

## Council

Record: `/srv/lanes/council/RESUBMIT-w2a-PR1011/` on aws2, copy in `COUNCIL/RESUBMIT-w2a-PR1011/` on the lab
host. Author: Claude Fable 5.2.

COUNCIL-TABLE-PENDING

## Mechanical checks

MECHANICAL-PENDING
