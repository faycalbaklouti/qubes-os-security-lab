# Plan: revision of QubesOS/qubes-core-admin#1015

Author: Claude Fable 5.2. Base: `main` 54618967. Current PR: head cf724bf8, +88 (see `pr-1015-current.patch`).
Revised on 2026-12-14 after each council round; the decisions are at the end, and the last one counts.

## Problem

After the firewall rules of a disposable template are tightened, the next disposable requested from it can be
a preloaded one that still has the old rules. `DispVM.is_preload_outdated()` compares volumes, one feature and
properties, not the firewall. Shown on Qubes OS 4.3.2 with qubes-core-dom0 4.3.53.

## Options

A. Firewall only, following the module's pattern. In `is_preload_outdated()`, after the volume loop:

       if self.firewall != appvm.firewall:
           differed["firewall"] = ["rules"]

   and one handler in `DVMTemplateMixin` on `firewall-changed` that calls
   `self.refresh_outdated_preload(delay=30)` for a disposable template, as `on_dvmtemplate_property_changed`
   does. Tests: a few lines in the existing `test_024_is_preload_outdated`, and one test that the event calls
   the refresh on a disposable template and not on an ordinary qube. Tags stay as on `main`, with a tracker note.

B. Firewall and tags (the current PR, tidied): also compare the two tag sets, ignoring qubesd's own prefixes,
   and trigger on `domain-tag-add:*` and `domain-tag-delete:*`.

C. The comparison only, no handler. An outdated preloaded disposable is still discarded when one is requested
   (`request_preload()`), and the request falls back to a normal disposable.

## Trade-offs

- B can mark every new preloaded disposable as outdated. A disposable can have tags its disposable template
  lacks: when the copied `created-by-<qube>` tag arrives, `AdminExtension.on_tag_add` adds that qube's
  `tag-created-vm-with` tags. Checked with the real extensions in the unit environment. Telling "copied and
  since removed" from "the disposable's own tag" needs a record of what was copied, which is a design decision
  for the maintainers.
- The comparison is `Firewall.__eq__`: the ordered rule lists, comments included. Two limits follow. Without
  our open #1000 a disposable's copied rules aren't saved, so after a qubesd restart a preloaded disposable of
  a disposable template with custom rules compares as different and is replaced once. And a rule that expires
  while a preloaded disposable waits isn't noticed, because both lists still hold the expired rule; copied
  firewalls have no expiry timer for any disposable, which is our open #999 (logs/expiry-scratch.txt).
- A vs C: C is 9 lines less outside tests and fixes the hand-out. With A the handler removes outdated
  preloaded disposables at once and schedules the refill after 30 seconds, so the next request usually gets a
  preloaded disposable again instead of a slow normal one. A adds one more way into
  `refresh_outdated_preload()`, which can discard a disposable that is still starting; the live run checks
  that case against the property change that does the same on the stock package.
- Discarding against updating the waiting disposable's rules in place: the disposable has already started
  under the old rules, and discarding is what the module does for every other outdated setting, `netvm`
  included. Updating in place would be a second mechanism.
- A leaves half of QubesOS/qubes-issues#11372 (tags) open, so the commit can't say `Fixes`.

## What the maintainers would prefer, with evidence

A. Ben Grande's f03fe7bc ("Discard preloaded disposables with outdated props") added the property comparison
and the `property-set:*` trigger with `delay=30` in one commit, and his 4bb6e66a put the
`template_for_dispvms` guard into the mixin's handlers; A is the same pair for the firewall. Taking the tags
out follows "please drop this change from the PR to ease testing" (marmarek,
https://github.com/QubesOS/qubes-core-admin-client/pull/520) and "lets try to not test several changes at the
same time." (marmarek, https://github.com/QubesOS/qubes-core-libvirt/pull/53). No maintainer has commented on
#1015 or #11372.

## Commit

One commit on current `main`, replacing cf724bf8. Subject "Discard preloaded disposables with outdated
firewall rules" (58 characters, no prefix, after f03fe7bc). Body in commit-msg.txt: what a preloaded
disposable copies and what goes wrong, the change, and why waiting disposables aren't refreshed when the
rules change. Last line a bare `QubesOS/qubes-issues#11372`.

## Verification

- Unit: the test in three arms (commit, `qubes/vm/dispvm.py` from `main`, commit again).
- Integration: `test_022_preload_discard_outdated_firewall` beside `test_021` in dom0 of the test system, in
  three arms (stock runtime, commit, stock runtime).
- CI's commands on `main` and on the commit: `./run-tests`, black, pylint, mypy.
- The commit cherry-picked onto `release4.3` and v4.3.53.
- Live: `qubes-core-dom0` built from the repository's spec for v4.3.53 plus the commit, on a Qubes OS 4.3.2
  dom0 in three arms (stock, patched, stock again): a ping from the next requested disposable after a `drop`
  rule was added to the disposable template, the five must-keep-working checks of DECISION.md, and a firewall
  change while a preloaded disposable is still starting.

## Not in this revision

Tags; expiring rules; features other than `ephemeral-storage`; a refresh of waiting disposables at the moment
the rules change (see the decision after round 2).

## Decision (after round 1)

Option A, one commit, +31 (12 lines outside tests): b297df34, tree 9b9eb96b. All three critics chose A. Every
point is answered in `/srv/lanes/council/RCW2B-1015/round-1/RESPONSES.md`.

## Decision (after round 2): option C, with an integration test

Round 2 judged b297df34. GPT 6.3 Astra blocked on the handler: it can discard a disposable that a request
already waits for, and asked for option C unless that is resolved and tested. The stock package then showed
what the refresh path does today (logs/live-01-stock-first-run.log, cases L2 and L4). A property change of
the disposable template discards a preloaded disposable that is still starting, and qubesd logs "Start
failed" and "Task exception was never retrieved". A request that was waiting for that disposable returned
only after 333 s, from a normal disposable. A handler for `firewall-changed` would add one more way into
that path, and firewall rules are often edited one at a time.

So the commit keeps only the comparison. It closes the hole by itself: `request_preload()` already discards
an outdated preloaded disposable and falls back to a normal one, and the live run shows that. The weakness of
the refresh path is a tracker note of its own; whether preloaded disposables should also be replaced at once
when the rules change is a question for the maintainers, to be put in the PR text.

Claude Opus 5.5 asked for an integration test next to `test_021_preload_discard_outdated_setting`, because
each earlier reason came with one (f03fe7bc, 48e1693c). It is added as
`test_022_preload_discard_outdated_firewall`. It stays only if it can be run in three arms on a system with
a GUI session, which the tests of that class need in their set-up.

Commit 5b05328b, tree e5f5982c: +32, 3 lines outside tests. Subject "Discard preloaded disposables with
outdated firewall rules". Every point of round 2 is answered in
`/srv/lanes/council/RCW2B-1015/round-2/RESPONSES.md`.

## Decision (after round 3)

Round 3 judged the same tree. Claude Opus 5.5 and Gemini 4 Neon blocked on one point: the integration test
had not run. It has now, in dom0 with a user session, in three arms. With the stock runtime `test_022` fails
on its `assertNotIn`, because the request gets the preloaded disposable. With the commit it passes. With the
stock runtime again it fails the same way. `test_021` passes beside it. So the test stays, and the tree is
still e5f5982c.

The commit message was reworded on three points of the critics: who can reach what, what the next request
does, and why waiting disposables aren't refreshed when the rules change. That gives commit 0c590889. One
live case was added on a critic's point, a qubesd restart while a preloaded disposable waits. Every point of
round 3 is answered in `/srv/lanes/council/RCW2B-1015/round-3/RESPONSES.md`.
