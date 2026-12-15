# PLAN: first deferred template change of a running qube changes its tags and qrexec policy at once

Target: one PR on QubesOS/qubes-core-admin (`main`, 4.4 development) and one issue on QubesOS/qubes-issues.
Author: Claude Fable 5.2. Facts, code excerpts and maintainer quotes: `CONTEXT-plan.md` (before round 1) and `CONTEXT-round2.md` (live results).

## Problem

A running qube can make qrexec calls that policy refuses for the system it runs, after an administrator changes its template to one of another role (Whonix, Kicksecure, other).
Qubes OS 4.4 defers such a change to the next start, but on the first change the Whonix and Kicksecure add-ons still read the new template as `active_template` and retag the qube at once.

## Options

A. qubes-core-admin: set `active_template` before the new template is stored. A `property-pre-set:template` handler in `AppVM`, and one call in the existing `DispVM` handler, run the part of `template_changed()` that keeps the old template. The reset on a change back to the template in use stays in `property-set:template`.

B. Both add-ons: return from the `property-set:template` handler while the qube is not halted, and act on `property-reset:active_template` as they already do. Two paired PRs in repositories without unit tests. Other early handlers can still read the wrong template.

C. Both add-ons: also handle `property-set:active_template`. Tags can change twice, and `gui-events-max-delay=100` stays on a qube that never becomes a Whonix-Workstation.

D. qubes-core-admin: change event dispatch so class handlers run before extension handlers. It changes the documented order for every event.

## Trade-offs

- A fixes the state in the code that owns it, for both add-ons and any later extension, in one PR with a unit test that fails on `main`. Admin API clients see the same events in the same order as today (checked live: `property-set:active_template` already arrives first). What changes is the value handlers on `LocalVM` read during `property-set:template`.
- A has one known limit. If a later `property-pre-set:template` handler refused the change, `active_template` would stay set to a value equal to `template`. `apply_deferred_template()` returns early while the two are equal, so a later change of the halted qube would leave `active_template` on the old template until the next shutdown. No handler can refuse after the new call today: the `DispVM` refusal runs before it, the `DVMTemplateMixin` handler returns in every branch, and no extension registers one.
- B needs no core change, but repeats the "running means deferred" rule in two add-ons and leaves the core contract broken.
- C and D are larger or leave visible side effects.

## What the maintainers would prefer: A

- In-repo pattern: `NetVMMixin.on_property_pre_set_netvm` records `deferred-netvm-original` in a pre-set handler (`qubes/vm/mix/net.py:596-618`, ben-grande).
- Design context: marmarek on this code, for crash consistency: "maybe for now it's enough to ensure `active_template` is set before `template`?" (https://github.com/QubesOS/qubes-core-admin/pull/870#discussion_r4243553793). ben-grande found no good place then (https://github.com/QubesOS/qubes-core-admin/pull/870#discussion_r4247641187) and marmarek accepted the existing sequence for persistence (https://github.com/QubesOS/qubes-core-admin/pull/870#discussion_r4247854531). This is not approval of this patch.
- The repository guide: "one place per piece of state (a timer, a filter) that every caller uses"; marmarek on https://github.com/QubesOS/qubes-core-admin/pull/999 about a second place computing the same thing.
- An add-on fix means paired PRs "so the extensions don't fight each other" (https://github.com/QubesOS/qubes-core-admin-addon-kicksecure/pull/2); A needs none.

## What A leaves out

No change to `apply_deferred_template()`, to event dispatch, to the add-ons or to the Admin API. No new property class, and no helper beyond the one function both qube classes call. `release4.3` is not affected: it refuses the change on a running qube.

## Tests and proof

- Unit: `defer_tpl()` adds a handler where extensions register theirs (on `LocalVM`) and asserts it sees the template in use on each change; its refusal branch asserts `active_template` stays default. It runs for `AppVM` and `DispVM`. Three arms, then the touched modules, the full suite and lint (black, pylint, mypy) on `main` and on the branch.
- Live: `qubes-core-dom0` built from the repository's spec and installed in dom0 of Qubes OS 4.4.1 (development) with the Whonix 18 templates. Stock, patched, reverted: tags, `active_template`, the events a client receives and real `qrexec-client-vm` calls from inside the running qube, in both directions and for the Kicksecure tag.
- Must keep working, checked live with the fix: a halted change retags at once; a running change keeps the old tags until shutdown and applies the new ones after shutdown and start; change and change back; `gui-events-max-delay` is not left behind; named disposable; unnamed disposable still refuses; `qubesd` restart with a change pending.

## Texts

- Issue first (the commit names it): six template headings, no `component:` prefix, the tag last. Brief summary opens with what a running qube can do and the grounds; steps a maintainer can paste; one decisive call before and after; one fold with the trace. Under Additional information: affected release, the limits, `@ben-grande`. Then the `Models used:` line and `Written with AI assistance.`
- PR: what breaks, security grounds, cause and fix, verification, folds, `Fixes QubesOS/qubes-issues#N`, 4.3 not affected, model line, disclosure. The commit's last line is the same `Fixes` line; `finalize-pr.sh N` adds it once the number exists, without changing the tree.
- Scope stated plainly in both: 4.4 development only; needs an administrator to change the template of a running qube to one of another role; the qube gets the same rights at its next start; `qubes.OpenURL` to another qube still asks; no Tor bypass, address leak or code execution was shown.

## Decision after round 1

Option A, chosen by all three critics (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5). Changes taken from the round: the reset keeps its place in `property-set:template`; docstrings updated; the test adds its handler to the existing set, compares objects and checks the refusal branch; the commit subject is "Set active_template before template changes"; the issue mentions `@ben-grande`; the wrong claims about event order and merge commits are gone. Rejected with reasons in `round-1/RESPONSES.md`: an always-true non-default check, a `None` guard, an `auto_cleanup` guard around the `DispVM` call, the pragma on its own line.

Open after round 1: the tag. GPT 6.3 Astra and Gemini 4 Neon take `[sec:low]` once this lane reproduces the calls (done); Claude Opus 5.5 takes `[bug:low]`. Round 2 gets the evidence on both sides. If the tag ends as `bug`, nothing is queued and the fix, proof and texts stay in the tracker.

## After round 2

All three critics kept option A and `[sec:low]`; none found a defect in the code. The texts were rewritten (Claude Opus 5.5, writer gate): calls that dom0 refused instead of "permissions of the new template", tags applied at shutdown, one example in the issue, limits and 4.3 status visible in the PR, complete folds, no internal names. The commit message now opens with its main clause and names AppVM and DispVM; the tree is unchanged (38f107f4). Answers in round-2/RESPONSES.md.

## After rounds 3 to 6

Every valid critique of rounds 2 to 4 kept option A and `[sec:low]`, and the shape round (round 5) returned ship from three critics of two other families on tree 38f107f4. The texts changed in wording and evidence only: the tags "follow" the new template (removed or added) when the qube shuts down; the visible issue keeps one example and its fold carries the complete stock run; every cut log is marked and linked; the container failures are explained per test. Round 6 is the arbiter round the council skill prescribes after four rounds.
