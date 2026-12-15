# Tracker notes from the rework of qubes-core-admin #1014 to #1018

These findings came up while five open pull requests were brought in line with the rules of 14 Dec 2026.
None of them is part of those pull requests, and none is a demonstrated security issue. They stay in the
tracker unless a user reports the problem. Each note says where the behaviour was seen: on `main` 54618967 in
the unit environment, or on Qubes OS 4.3.2 with qubes-core-dom0 4.3.53.

## 1. A disposable created with its own guivm also gets the guivm tag of its disposable template

What breaks: a new disposable copies all tags of its disposable template after its own properties are set.
A disposable can be created with an explicit `guivm` or `audiovm` that differs from the template's. It then
carries both tags, and policy rules for the template's `guivm-*` tag match it too.

How to see it, in the unit environment: create a disposable with its own guivm from a disposable template
that has another one. The new disposable has both `guivm-*` tags. `main` and the commit of #1014 behave the
same.

Fix direction: leave the tags that qubesd derives from properties out of the copy in `DispVM.__init__`. Not
written, not tested. #1014 fixes the common case, where the disposable takes its guivm and audiovm from the
disposable template.

## 2. Tags of a waiting preloaded disposable don't follow its disposable template

What breaks: a preloaded disposable copies the tags of its disposable template when it is created. Later tag
changes on the template don't reach it. The next disposable handed out can then match tag-based policy rules
as before the change. This is the second half of QubesOS/qubes-issues#11372. The revision of #1015 fixes only
the firewall half.

Why comparing the tags doesn't fix it: a disposable can carry tags its disposable template doesn't have. When
the copied `created-by-<qube>` tag arrives, qubesd adds the tags that qube lists in its
`tag-created-vm-with` feature. In the unit environment with the real extensions, a new disposable got one tag
more than its template for that reason. A plain comparison would call every such preloaded disposable
outdated. A tag that was copied and later removed from the template looks the same as a tag of the
disposable's own. Telling them apart needs a record of what was copied, and that is a design decision for
the maintainers.

Related: our open QubesOS/qubes-core-admin#1025 stops copying `created-by-*` tags from the disposable
template. A disposable still gets its own creator's tags after that, so the comparison problem stays.

## 3. An expired firewall rule stays in force for disposables started before the expiry

What breaks: a disposable copies the firewall rules of its disposable template, including a rule with an
expiry time. The copy has no expiry timer. Its net qube keeps the rule's entry after the rule has expired, for
as long as the disposable runs. For a preloaded disposable that can be long. The comparison that #1015 adds
doesn't notice it either: after the expiry both rule lists still hold the expired rule and compare equal.

How to see it: `PR-1015/logs/expiry-scratch.txt` (unit environment, `main` 54618967). The scratch test clones
a rule list the way a new disposable does. The list has one accept rule that expires in 2 seconds and one
drop rule. Before the expiry the net qube would get both rules. After it, a new disposable gets only the drop
rule, while the old copy still holds both and the two lists still compare equal.

Where the fix belongs: `qubes/firewall.py`. This is the subject of our open QubesOS/qubes-core-admin#999.

## 4. Discarding a preloaded disposable that is still starting logs an unhandled exception and can stall a request

What breaks: qubesd discards outdated or surplus preloaded disposables without looking at their state.

- If the disposable is still starting, qubesd logs `Start failed: Cannot connect to qrexec agent ...` and
  `Task exception was never retrieved`.
- If a request has already taken that disposable and waits for it, the request loses it. It returns only
  after 1.2 times `qrexec_timeout` and then gets a normal disposable.

How to see it, on stock Qubes OS 4.3.2 (qubes-core-dom0 4.3.53), with `preload-dispvm-max=1` on a disposable
template whose `vcpus` is set explicitly:

1. Wait until a new preloaded disposable is listed for the template and is still in state Transient. Change
   `vcpus` on the disposable template. The disposable disappears and the journal has the two errors. Setting
   `preload-dispvm-max` to 0 at that moment does the same.
2. Start `qvm-run --dispvm=<template> true` while the preloaded disposable is still starting, then change
   `vcpus`. In our run, with `qrexec_timeout` 240, the request returned after 333 s from another disposable.

Logs: `PR-1015/logs/live-01-stock-first-run.log` (cases L2 and L4) and
`PR-1015/logs/live-01-stock-journal.txt`.

Why it matters for #1015: the first version of its revision also refreshed preloaded disposables when the
firewall of the disposable template changed. That would have added one more way into this path, so the
revision keeps only the comparison at hand-out time.

Fix direction: don't discard a disposable that a request has already taken. The task that starts a preloaded
disposable should also handle a start that was cancelled. The functions are `refresh_outdated_preload()` and
`remove_preload_excess()`. Not written, not tested.

## 5. With clockvm set to dom0, qubes.GetDate ends in an AssertionError

What breaks: `qubes.GetDate` in dom0 asks whether the clockvm is dom0 by reading its `klass`. qubesadmin then
sends `admin.vm.List` to that qube. Addressed to dom0, the call lists every qube, and qubesadmin fails on
`assert vm_list_data.count(b"\n") == 1`. A qube that asks for the time gets no answer, and `qvm-sync-clock`
ends with "Invalid date length".

How to see it: on Qubes OS 4.3.2 with python3-qubesadmin 4.3.36, run `qubes-prefs clockvm dom0`, then call
`qubes.GetDate` from a qube. The record of 12 Dec is in the tracker under
`proofs/QubesOS__qubes-core-admin__1016/c2.log`.

Where the fix belongs: `QubesVM.klass` in qubes-core-admin-client. The first commit of #1016 worked around it
in `qubes.GetDate` by comparing the name. The revision drops that commit.

## 6. qubes.GetDate hides a failed call to the clockvm

What breaks: `qubes.GetDate` in dom0 doesn't pass on the exit code of the `qrexec-client` it starts. When the
call to the clockvm fails, the asking qube gets an empty answer with exit code 0. In the run of 12 Dec, 60
qubes' calls arrived at once and the clockvm took 0.6 s for each. 29 callers got that empty answer. That fits
the limit of about 31 such calls that dom0 can serve at once (33 grant pages each against a limit of 1024).
The exhaustion itself wasn't observed directly.

Where the fixes belong: the limit is the subject of QubesOS/qubes-core-admin-linux#253. Passing on the exit
code would be one line in `qubes.GetDate`. It isn't part of the revision of #1016, which only adds the time
limit.

`qvm-sync-clock` has the same gap: it doesn't look at the exit code of its `qrexec-client` either. When a call
ends before the time limit for any reason, also when something outside kills the client, the script still
reads whatever date is in the pipe and sets the clock from it. Seen on Qubes OS 4.3.2 with the revision of
#1016 installed: dom0's hourly `qvm-sync-clock` ran during a test whose clean-up killed its client after 16 s.
It then set dom0's clock about 104 s ahead from the clock qube's date, which was 120 s ahead when it was sent,
and the test's next clock sync set it back within 13 s. The journal shows it: the cron job ends at 23:02:01
by the wall clock, 16.3 s after its start at 23:00:00 by the monotonic clock
(`PR-1016/logs/1016-probe-cron.log`, `1016-probe-cron2.log`). On `main` the read comes first, so the same
holds there. The clock qube decides the time in any case, so this changes nothing a clock qube couldn't do
with a normal answer.

## 7. A test module can't find its script when the tests run from the installed package

What breaks: `qubes/tests/rpc_import.py` loads `qubes-rpc/admin.vm.volume.Import` by a path relative to the
test file. In the installed package that path doesn't exist, and `load_tests` lists the module for runs in
dom0 too. Its tests can't find the script there. This follows from the code and wasn't run. The new
`qubes/tests/rpc_getdate.py` of #1016 avoids the problem: it skips its tests when the scripts aren't beside
it.

Fix direction: skip the class in `rpc_import.py` the same way when the script isn't beside the test module, or
resolve the installed path there. `skipUnlessGit` doesn't fit, for the reason in note 8. Not written, not
tested.

## 8. The test helper that detects a git checkout looks at the working directory

What breaks: `qubes.tests.in_git` is the output of `git rev-parse --show-toplevel`, run in the directory the
tests were started from. `skipUnlessGit` therefore says "in git" whenever that directory is inside any git
checkout, also one that has nothing to do with the tests being run. A test behind the decorator then runs and
doesn't find the files it needs.

How to see it: `PR-1016/logs/unit-arms.txt`, last section, with the first version of the two new tests of
#1016, which used `skipUnlessGit`. A copy of only the `qubes/` package directory, as the installed package has
it, skips those tests when the run starts in `/`. Started from inside a qubes-core-qrexec checkout, the same
copy runs them and they end in `FileNotFoundError`.
`test_900_example_xml_in_doc` builds its path from `in_git` as well, so the same holds for it by the code.
That wasn't run.

Fix direction: run the git command in the directory of `qubes/tests/__init__.py`, for example with
`git -C`. Not written, not tested. The tests of #1016 now take both their paths and the decision to run from
the test module's own location, so they neither load scripts from another checkout nor fail there
(`PR-1016/logs/unit-arms-r7.txt`).

## 9. Our issue for #1017 names a release that isn't affected

QubesOS/qubes-issues#11374 (ours) says "Qubes OS 4.3" under "Qubes OS release" and carries the label
`affects-4.3`, which was set from that text. 4.3 isn't affected: the function that #1017 changes,
`_get_template_feature_options`, doesn't exist in `release4.3` (d092db8b) or in v4.3.53. The issue text needs
that corrected, with one short comment so that a maintainer can drop the label. `PR-1017/FACTS.md` lists it
for the prose step.

## 10. A burst of time requests from one qube loses a few calls within half a second

What breaks: when one qube makes 24 `qubes.GetDate` calls at once and the clock qube answers normally, some of
them can fail within 0.4 s with exit 1, although dom0's policy daemon logs all 24 as allowed. On the stock
package this happened in four of six bursts (2 to 6 calls each), with the revision of #1016 in one of three
(4 calls).

How to see it, on bare-metal Qubes OS 4.3.2 (KSM off in dom0, stock qubes-core-dom0 4.3.53): set a running
qube as `clockvm`, and from a second qube start 24 `qrexec-client-vm @default qubes.GetDate+nanoseconds` calls
in the background at once. In our runs 20, 24, 24, 22, 22 and 18 of 24 got the time on stock, and 20, 24 and
24 with the revision (`PR-1016/logs/bm-01-bursts.log`, policy lines in `bm-05-journal.log`). On the nested
test system some calls of a burst also wait until the caller gives up at 90 s, with nothing left in dom0 (11
of 12 bursts).

Where it fails isn't known. It happens after the policy check, so probably between the caller's agent and
dom0. During the first burst dom0's xenstored logged a write rate limit for one domain, which may be related;
that wasn't followed up. No user has reported it, so it stays here.

Models used: finding by Claude Fable 5.2 (notes 5 and 6 first appeared in the run of 12 Dec, whose session isn't recorded) and Claude Opus 5.5 (note 10 and the second paragraph of note 6, in an availability-fallback turn on 15 Dec), verification by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Fable 5.2 (notes 1 to 9) and Claude Opus 5.5 (note 10, the second paragraph of note 6 and the updates to notes 7 and 8, rewritten in a writer-gate session on 15 Dec).

Written with AI assistance.
