# Plan: revise QubesOS/qubes-core-admin#1000 as its code author

## Problem

A disposable created from a disposable template with custom firewall rules loses them when qubesd restarts (an update of `qubes-core-dom0`, a reboot). `DispVM.__init__()` copies the template's rules into memory before the qube's directory exists and nothing writes `firewall.xml`, so the next `Firewall.load()` falls back to the default rule (accept); a named disposable then starts with `accept` in its net qube, and its backup has no `firewall.xml`. Issue: QubesOS/qubes-issues#11318 (ours, no maintainer comment). The PR has no review.

The current head (50ef69c4, written 4-7 Dec by Gemini 4 Carbon) fixes it with 9 non-test lines and a new 210-line test class. Our gate fails it: 153 test code lines for 5 code lines (30.6, limit 3), a new class `TC_10_DispVMFirewall` with its own `setUp` and a real `qubes.xml` store although `TC_00_DispVM` exists, a `Co-authored-by` trailer, and `Fixes:` with a colon, which the builder's notifier does not count.

## Owner of the state

The rules belong to `qubes.firewall.Firewall` (`load()`, `save()`). `DispVM.__init__()` (`qubes/vm/dispvm.py:441`) is the only caller of `Firewall.clone()` in the tree and the only code that puts rules into a `Firewall` before the qube's directory exists; every other writer (`admin.vm.firewall.Set`) saves. `QubesVM.create_on_disk()` creates the directory and fires `domain-create-on-disk`.

Places this patch will change: one handler in `DispVM`, one test in `TC_00_DispVM`.

## Options

A. Keep the current code: a `domain-create-on-disk` handler in `DispVM` that saves only when the template has `firewall.xml` on disk.
- For: disposables of an unfirewalled template get no file, as today.
- Against: a third copy of the "does this qube have `firewall.xml`" test (`Firewall.load()` at `firewall.py:487`, `Backup` at `backup.py:429`), here on another qube's files, plus `import os`. It relies on "the template has no file, so its rules are the default".

B. The same handler, unconditional: `self.firewall.save()`.
- For: the smallest change (decorator, signature, docstring, one statement; no import). No second place that knows how defaults are stored. What is on disk is always what the disposable enforces.
- Against: every new disposable gets a `firewall.xml` of about 170 bytes, one more fsync'd write at creation; `firewall-changed` fires once for a qube that is not running yet (`on_firewall_changed()` returns at `is_running()`); a backup of a named disposable always contains `firewall.xml`.

C. Save for every class, in `QubesVM.create_on_disk()` or a `NetVMMixin` handler.
- Against: changes the creation of AppVM, TemplateVM and StandaloneVM, where no unsaved rules exist at that point.

Tests, for any option: one test in `TC_00_DispVM` with that class's fixtures. It gives the template the rule `drop`, creates a DispVM, runs `create_on_disk()` in a temporary base directory and compares `qubes.firewall.Firewall(dispvm).rules`, a fresh load from disk as after a qubesd restart, with the template's rules. About 16 lines, red on `main`. The old class's eight tests also check QubesDB entries in the net qube, the backup file list and that a disposable's own rules win; those test `reload_firewall_for_vm()`, `Backup` and `Firewall.save()`, which this change does not touch. The live run covers a named and an unnamed disposable, enforcement in the net qube, and backup and restore.

## What the maintainers would prefer: B

- marmarek on our #999, about a hunk that loaded the firewall on `domain-load` only when the file existed and contained `expire=`: "This looks like excessive micro-optimization. It's okay to simply always load firewall on domain load" (inline on `qubes/vm/mix/net.py`, 11 Dec 2026, https://github.com/QubesOS/qubes-core-admin/pull/999). Option A's pre-check saves the same kind of work.
- marmarek on the same PR: "duplicates some of the code in `self.save()`" (inline on `qubes/firewall.py`). Option A repeats what `Firewall.load()` knows.
- The repository guide, section 8, lists "Micro-optimisations and extra passes over data (#999)" under Avoid.
- No maintainer statement says that default disposables must stay without `firewall.xml`; this is my reading, and the live run will measure the cost (time of `qvm-create --class DispVM` and of `qvm-run --dispvm`, stock and patched).

## Commit

One commit that replaces the PR's single commit. Subject as maintainers write them for this area, an unprefixed sentence ("Skip cleanup of named disposables", "Fix deferred netvm detachment"): `Save the firewall a disposable inherits from its template`. Body: what was wrong and why this change, then `Fixes QubesOS/qubes-issues#11318`. No trailer.

## Decision

Recorded 14 Dec 2026 by the code author (anthropic/claude-fable-5-2) after council round 1 (plan); every point is answered in `COUNCIL/RESUBMIT-CODE-core-admin-1000/round-1/RESPONSES.md`.

Neither A nor B as written. The handler stays where both options put it, in `DispVM` on `domain-create-on-disk`, and its condition changes: save when the cloned rules differ from what loading from disk gives (`self.firewall != qubes.firewall.Firewall(self)`).

- B is dropped. My own run of B breaks 16 tests that pass on `main` (`proto-B-unconditional/failed-ids.txt`), and it writes a file and fires `firewall-changed` for every new disposable, which the bug doesn't need (C3.3). The section above that called B the maintainers' preference is withdrawn: marmarek's remark on #999 is about loading, which writes nothing, and no maintainer comment decides this question (CG7).
- A is dropped. It tests another qube's file to decide about this qube's rules and repeats the path test that `Firewall.load()` owns.
- The chosen condition asks the owner, `Firewall`, for both sides of the comparison, leaves a disposable with default rules exactly as it is on `main`, and needs no change to an existing test.

Test: one, `test_034_inherited_firewall_saved` in `TC_00_DispVM`, with that class's `_create_dispvm()` helper and a temporary base directory.
