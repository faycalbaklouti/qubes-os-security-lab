# Plan: QubesOS/qubes-core-admin#1011 (revision of our open PR)

Base: main a9419362. Current PR head a64b06fa: `qubes/vm/mix/net.py` +400/-30, `qubes/app.py` +27/-1, tests +666.
No maintainer has commented on the PR. On QubesOS/qubes-issues#11365 marmarek and unman commented on 11 Dec, last at
13:04Z.

## Problem

A net qube keeps the firewall rules of each connected qube in its QubesDB under `/qubes-firewall/<ip>/`. Starting
a qube that has the IP address of a running qube on the same net qube replaces the running qube's rules. The usual
way to get there is `qvm-clone` of a qube with a manually set IP. On stock 4.3.53 the original qube's `drop`
became the clone's `accept` (QubesOS/qubes-issues#11365).

## What the maintainers said (QubesOS/qubes-issues#11365, 11 Dec)

- marmarek: "qvm-prefs IP allows multiple qubes with the same IP. This should be okay, as long as they are not
  running at the same time. In fact, it may be desirable".
- marmarek: "Clone is supposed to make a copy of a qube, not 'almost copy, except this and that'. And yes, there
  are cases where a clone needs some 'post-processing' to be usable at the same time, for example when they
  involve (PCI or other) devices, or (as seen here) manually set IP addresses."
- unman objected that the IP stays when a qube's `netvm` changes, and then wrote: "there is nothing to stop them
  from running at the same time. So perhaps THAT is the root cause of this issue." He still thinks a clone should
  not copy the IP.
- Our own comment of 11 Dec 12:57Z told unman that #1011 also refuses `netvm`, `default_netvm` and `ip` changes
  on a running qube. unman replied to it, so it stays as written; the revision's reply has to correct it.

## Owner of the state

`reload_firewall_for_vm()` and `set_mapped_ip_info_for_vm()` write the net qube's `/qubes-firewall/<ip>/` and
`/mapped-ip/<ip>/` entries. When a qube starts, `NetVMMixin.on_pre_spawn()` (the `domain-pre-spawn` handler) calls
both, right before libvirt creates the domain.

A start is refused in this repository by a `domain-pre-start` handler that raises: `DVMTemplateMixin` (a
disposable of a template with disabled snapshots is running), the backup-restore extension, the PCI extension.
That event fires at the beginning of `start()`, before the net qube is started, memory is requested and storage
is started. An exception in `domain-pre-spawn` would come after `storage.start()`, and the `storage.stop()` that
follows commits the qube's volumes and can drop an older revision.

## Options

A. Keep the current PR. It tracks each running qube's live interface in a new `_active_net` attribute (19 lines
   read or write it), adds setters for `ip`, `ip6`, `netvm` and `default_netvm`, changes
   `reload_firewall_for_vm()`, `set_mapped_ip_info_for_vm()` and `reload_connected_ips()`, sets `clone=False` on
   `ip`/`ip6` and changes qid and dispid allocation. 458 changed non-test lines, 16 new functions.

B. One `domain-pre-start` handler on `NetVMMixin`: one pass over `self.netvm.connected_vms`; skip `self`; compare
   the qube's `ip` and, when set, `ip6` with the other qube's addresses first and ask for its power state only on
   a match; raise `qubes.exc.QubesVMError` naming the net qube, not the other qube (the text reaches Admin API
   callers who may not be allowed to list it). 24 added non-test lines, no existing line changed.
   Not covered: changing `netvm` or `ip` of a qube that is already running, and two qubes that libvirt doesn't
   know yet when both are started at the same moment.

B2. B, plus the same check called a second time from `on_pre_spawn()` through a shared helper, to close that
   last case.

C. B plus a check for a running qube that is moved to another net qube. To refuse before anything is detached it
   has to sit in `on_property_pre_set_netvm()`, work for a paused qube and for a reset, and a change of
   `default_netvm` has to be validated for all its qubes before the first one is detached (`qubes/app.py`).

D. Refuse duplicate `ip` values when the property is set, or make clones not copy `ip`.

## Trade-offs

- A tracks live interfaces across property changes and reloads, at the cost of new state that has to stay in sync
  with libvirt. It also changes what a disposable inherits (`clone=False`) and how ids are allocated, which the
  issue did not ask for.
- B is the smallest change that fixes the reported symptom, and it sits where the other start refusals are. A
  refused start changes nothing. On main, `start()` marks a qube "Transient" before `domain-pre-start` fires, and
  the check uses `is_halted()`, so of two starts of qubes that libvirt knows, the second is refused. A qube that
  libvirt doesn't know yet reports "Halted" until its domain is defined, so two first starts at the same moment
  can both pass. On 4.3 the power state comes from libvirt alone, so any two starts at the same moment can both
  pass there.
- B2 closes the first-start case at the cost of a helper, a second call site and a late refusal in that case.
  Nothing reproduced that case on a build of main, so it would be a new branch for an unobserved failure.
- C closes the live `netvm` way. Done properly it needs a helper, a second call site and group validation in
  `app.py`; a live `ip` change stays open even then, because the live interface keeps the old address.
- D was rejected by marmarek in the thread (duplicates on halted qubes are wanted; a clone is a copy).
- B also applies to disposables: a disposable template's manually set IP goes to each of its disposables, so
  with B a second one is refused while the first runs. Without B the second one starts and takes over the
  address. Disposables that start at the same moment (preloading) fall under the limit above.

## Which option the maintainers would prefer

B. The two marmarek quotes rule out D and A's clone change. "Not running at the same time" is what B checks at
the moment a qube starts, and his comparison with PCI devices fits: a clone that needs post-processing does not
start beside its original. The repository's own start refusals are `domain-pre-start` handlers
(https://github.com/QubesOS/qubes-core-admin/blob/a9419362/qubes/vm/mix/dvmtemplate.py#L124-L142). marmarek asked
for one function instead of extra passes on https://github.com/QubesOS/qubes-core-admin/pull/999 and called out
that PR's duplication; the median commit here changes 5 non-test lines (repository guide, section 5). The
critics of round 1 disagreed on C (GPT: C with pre-set validation; Gemini Carbon: B). The evidence for C is
unman's remark about `netvm` changes and our own earlier comment; neither is a request for that code, and C's
correct form is three times B's size. So: B, the limits stated in one clause of the description, the earlier
comment corrected in the revision reply, and the uncovered cases recorded as a tracker note.

## Commit

One commit on main a9419362 that replaces a64b06fa (force-push of a single-commit PR; `qubes/app.py` is not
touched any more). Author faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned in the
lane; the judge signs the same tree. Subject "Refuse to start a qube with an IP in use on its netvm" (53
characters, unprefixed like most subjects here; "netvm" as in this repository's commit messages). Body: what the
net qube keys by address, what a second start replaces, where the check is and why, that halted qubes may still
share an address, and the effect on disposables. Last line `Fixes QubesOS/qubes-issues#11365`. No
`Co-authored-by` trailer.

## Test

One test in `TC_00_NetVMMixin` (`test_190_start_with_ip_in_use`), with `setup_netvms()`, a second qube added to
the collection the way `setup_netvms()` adds its own, and `is_halted` patched as `test_180_shutdown` patches it.
With different addresses the event passes (this also catches a missing skip of the qube itself and a missing
`None` guard); with the same `ip`, and with the same `ip6`, `QubesVMError` is raised; with the other qube halted
the event passes.

## Verification of the B tree

1. Unit, three arms: the test fails on main (`QubesVMError not raised`), passes with the commit, fails again
   after `git revert`. Each condition of the check removed in turn makes the test fail
   (logs/unit-arms-and-mutations.txt). Full `./run-tests`, `black -l80 --check`, pylint and mypy as CI runs them,
   on main and on the branch.
2. Live, on bare-metal Qubes OS 4.3.2 under the host lock, with `qubes-core-dom0` 4.3.53 rebuilt as an RPM with
   the commit cherry-picked (it applies without conflict): signed stock, the rebuilt package, signed stock again.
   Clone of a running qube with a manually set IP and a different firewall rule: with the commit the start is
   refused, the running qube's rules in the firewall qube stay, and its traffic is still dropped; without it the
   clone starts and the rules are replaced. Must keep working: the clone starts once the original is halted; a
   clone whose IP is reset to the automatic one runs beside the original; the same manually set IP behind
   another net qube runs at the same time; `qvm-clone` still copies the IP; a refused start leaves the qube's
   volume revisions as they were. Also recorded: two disposables of a template with a manually set IP, the same
   with preloading, and two starts at the same moment.
   A build of main is not run live: main's qubesd needs a libvirt build that Qubes OS 4.3.2 doesn't have (every
   domain stop raised `AttributeError: module 'libvirt' has no attribute 'VIR_DOMAIN_EVENT_STOPPED_REBOOT'`
   when I tried, lane NOTES.md).
3. `git rev-parse HEAD^{tree}` of the tested commit recorded for the shape round and the judge.

## For the prose step (not written by this lane)

Description and reply are written from FACTS.md after the shape round. The description names the limits in one
clause. The reply says that the revision only refuses the start and that a live `netvm` or `ip` change is not
checked, which corrects our comment of 11 Dec on the issue.

## Decision

B. Round 1 had two valid critiques (GPT 6.3 Astra chose C, Gemini 4 Carbon chose B); Gemini 4 Neon returned an
empty answer and Opus 5.5 a routing sentence, both recorded as not done. In round 2 (patch) all three critics
(GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5) chose B. Two blocking points of round 2 changed it: the check
moved from `domain-pre-spawn` to `domain-pre-start` (Neon), and the effect on disposables is tested and stated
(Opus). Neon's second call site (B2) is not taken, for the reason under "Trade-offs". Answers:
/srv/lanes/council/RESUBMIT-w2a-PR1011/round-1/RESPONSES.md and round-2/RESPONSES.md.

Rounds 3 to 6 (15 Dec, answered by Claude Opus 5.5): B stays. Round 3 (patch; GPT 6.3 Astra, Gemini 4 Neon,
Claude Opus 5.5) blocked on two points of GPT 6.3 Astra, answered in the code and the message: the test became one
test with sequential asserts and two more cases, the error message names only the netvm, and the message claims
no more than the check does (round-3/RESPONSES.md). Rounds 4 and 5 (patch) were incomplete: both Gemini critics
timed out, and GPT 6.3 Astra found no blocking point and chose B both times; only the commit message changed
(round-4 and round-5 RESPONSES.md). Round 6 (shape, tree 6ac87370; GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon) asked
for two removals, both made: the test reuses the fixture's `self.nonetvm`, and a wrong comment in the handler is
gone (commit 1f6843f5, tree 1639582a, 45 added lines instead of 51; round-6/RESPONSES.md). Round 7 (shape, tree
1639582a, the same three critics) is clean: three times "ship", 0 blocking points. B ships as commit 1f6843f5.
