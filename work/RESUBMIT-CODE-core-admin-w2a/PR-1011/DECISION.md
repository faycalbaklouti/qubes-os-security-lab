# Decision: QubesOS/qubes-core-admin#1011, rewrite (1093 added lines become 45)

Decided on 14 Dec 2026 by Claude Fable 5.2, as the code author under the rules adopted that day; the design and
the first form of the code are Fable 5.2's. Updated on 15 Dec 2026 by Claude Opus 5.5, the lane's writer while
Fable 5.2 access is constrained: the round-3 to round-6 changes (test, error message, commit message, the two
removals of shape round 6) and the live run of the final code.

## The PR

"vm/net: refuse two running qubes with one IP on a NetVM [bug:low]", head a64b06fa, one commit:
`qubes/vm/mix/net.py` +400/-30, `qubes/app.py` +27/-1, tests +666. It is open since 10 Dec for
QubesOS/qubes-issues#11365, which we opened the same day. Nobody but the coverage bot has commented on the PR
(re-read on 15 Dec at 21:30 UTC). On the issue unman and marmarek commented on 11 Dec, last at 13:04 UTC.

## Decision

Rewrite, much smaller. One commit replaces the PR's commit: 1f6843f5458b47e92507bd8658e406ee0364c9f3 on main
a9419362, tree 1639582a813d90a49a97c4634d232844aa784698. `git diff --shortstat` against the base: before
`3 files changed, 1093 insertions(+), 31 deletions(-)`, after `2 files changed, 45 insertions(+)` (22 lines in
`qubes/vm/mix/net.py`, 23 in its test file). Upstream main moved to fb2b66d8 since, with one line in
`qubes/tests/integ/misc.py`; nothing the commit touches.

The commit adds one `domain-pre-start` handler to `NetVMMixin`. It refuses to start a qube while another qube
that is not halted, on the same net qube, has one of its IP addresses, with `qubes.exc.QubesVMError`
"IP address already in use on <netvm>".

Duplication count (qubes-code-quality C3.7): a pass over `self.netvm.connected_vms` with an address comparison,
0 places on base, 1 on head. `reload_connected_ips()` walks the same list to write QubesDB entries and is left
alone.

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

It also refuses a second disposable of a disposable template with a manually set IP while one runs, and with
preloading the refill of the preload while the used one runs: both would run with one IP on one net qube. The
live run shows both (R5, R5c); GPT 6.3 Astra in round 4: "Exempting preloaded disposables would reintroduce the
conflict." The PR text names it in one clause.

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
takes it from 1093 added lines to 51, and it comes with a correction of a statement of ours on the issue that
no longer holds. The queue item says so and leaves the push to the judge.

## What it was tested with

- The unit test, three arms and seven mutations: it fails on main, passes with the commit and fails again after a
  revert, and each condition of the check removed in turn makes it fail
  (PR-1011/logs/unit-arms-and-mutations-r6.txt, on the final commit 1f6843f5).
- CI's test and lint commands on main and on the branch: 1073 tests pass against 1072 on main, the same 50
  container storage failures on both, black, pylint and mypy as on main (PR-1011/logs/ci-commands-r6.txt, on the
  final commit 1f6843f5).
- A live run on bare-metal Qubes OS 4.3.2 (KSM off) with `qubes-core-dom0` 4.3.53 rebuilt as an RPM with the
  change as of commit e5169248, three arms in one session on 15 Dec, 14:24 to 14:37 UTC (signed package, rebuilt package, signed
  package again): PR-1011/logs/live-session-6/. With the signed package the clone of a running qube starts, the
  rule for the shared address in the firewall qube becomes the clone's `accept`, and the clone's ping gets a
  reply. With the commit the start is refused (`Error: IP address already in use on <firewall qube>`) and the
  rule stays `drop`. Still working with the commit: the clone starts once the original is halted, a clone with
  an automatic IP runs beside the original, the same IP behind another net qube runs at the same time, and a
  refused start leaves the volume revisions as they were.
- The same run shows the limits: two qubes started at the same moment both start (two halted qubes, two qubes
  that were never started, two preloaded disposables), with and without the commit. A second disposable of a
  disposable template with a manually set IP, and the refill of a preloaded one, is refused while one runs.
- The final commit differs from e5169248 only by a deleted two-line comment in the handler and a test that reuses
  the fixture's qube; `ast.dump` of `qubes/vm/mix/net.py` is the same for both commits and for their v4.3.53
  backports (PR-1011/logs/ast-equivalence-r6.txt), so the code that ran live is the final code.
- The backport adds and removes the same lines as the commit (PR-1011/logs/backport-equivalence-r4.txt), and the
  package differs from the signed one only in the two changed files, a man page and the compiled files
  (PR-1011/logs/package-compare-r4.txt). The final commit also cherry-picks onto release4.3
  d092db8b without conflict.
- Not run live: a build of main. qubesd from main does not keep running on the libvirt of Qubes OS 4.3.2
  (NOTES.md, incident of 14 Dec 20:02 UTC).

Earlier runs of the earlier commit 39d53465 (14 Dec, sessions 1 to 3, PR-1011/logs/live/ and live-session-2/)
agree with this one; the proof folder uses only the run of the final tree.

## Council

Record: `/srv/lanes/council/RESUBMIT-w2a-PR1011/` on aws2, copy in `COUNCIL/RESUBMIT-w2a-PR1011/` on the lab
host. Authors: Claude Fable 5.2 (rounds 1 to 3), Claude Opus 5.5 (rounds 4 to 7).

| round | kind | critics (valid) | result |
|---|---|---|---|
| 1 | plan | GPT 6.3 Astra, Gemini 4 Carbon (Gemini 4 Neon and Claude Opus 5.5 returned nothing) | blocking, 6 points, answered |
| 2 | patch | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking, 2 points, answered |
| 3 | patch | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking, 2 points (GPT), answered in the code and the message |
| 4 | patch | GPT 6.3 Astra (both Gemini critics timed out) | incomplete, 0 blocking points, answered |
| 5 | patch | GPT 6.3 Astra (both Gemini critics timed out again) | incomplete, 0 blocking points, answered; two sentences of the message changed (commit e5169248, same tree) |
| 6 | shape | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | blocking, 2 points, both removals made: the test reuses the fixture's qube, a wrong comment is deleted (commit 1f6843f5, tree 1639582a) |
| 7 | shape | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean: three times "ship", 0 blocking points, on tree 1639582a (the tree that ships) |

## Mechanical checks

- `style-check --kind commit-msg` on 1f6843f5's message (the same as e5169248's): 0 failures, 0 warnings; two
  [low] INFO prompts on passives whose subject is the topic.
- `style-check --kind shape --git <checkout> --base a9419362` on tree 1639582a: 0 failures, 0 warnings (22 changed
  non-test code lines; 19 test code lines for 13 non-test lines; 104.3 h after the last comment by another person
  on the issue, reported as information).
