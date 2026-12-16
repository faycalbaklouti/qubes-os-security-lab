# PLAN: QubesOS/qubes-core-admin-addon-whonix#32 (rework to the 15 Dec standard)

## Problem

Whonix qubes still get dom0's timezone in QubesDB (`/qubes-timezone`), so software inside them can read it with `qubesdb-read`, although Whonix keeps its clock in UTC (QubesOS/qubes-issues#11308, user report). core-admin can already omit the entry when the `anon-timezone` feature is set (read with `check_with_template()` in `create_qdb_entries()`), but nothing enables it for Whonix.

## Options for the code

A. Keep the PR's change (tree a19caf6a): one helper `set_anon_timezone(vm)` in `QubesWhonixExtension` sets `anon-timezone=True` on local, non-Kicksecure Whonix qubes that have no template (TemplateVM, StandaloneVM), only when the feature is unset. Called from `apply_tags_and_features()` (domain-add, domain-load, template change) and from the `whonix-ws`/`whonix-gw` feature-set handlers (fresh template install). AppVMs and disposables inherit it; an AppVM moved to a Fedora template drops it. +18 lines, one file.
B. Template side: Whonix's post-install hook requests `anon-timezone=1` (core-admin accepts that since v4.3.45). That's Whonix's repository, not this one; existing templates would have to run the hook again, and updating the dom0 add-on alone doesn't do that (compare QubesOS/qubes-issues#10532).
C. Set it on every Whonix qube, AppVMs included: simpler test, but a per-qube feature survives a switch to a Fedora template and would keep hiding dom0's timezone from that qube.
D. Same as A but call the helper once in `apply_tags_and_features()` behind `whonix-gw or whonix-ws`: one more condition line, no behaviour difference.

## Trade-offs

- A covers existing installations (domain-load at qubesd start), new templates (feature-set), StandaloneVMs and clones, and keeps a user's opt-out (`anon-timezone ''`). It repeats the LocalVM and Kicksecure guards in the helper because the feature-set handlers have none.
- B needs no change here but leaves existing installs uncovered and is outside this repository.
- C keeps the timezone hidden after a switch to a non-Whonix template.

## Maintainers' preference (evidence)

- adrelanos (Whonix lead) on QubesOS/qubes-issues#8381, 9 Jan 2025: "What is missing, is actually enabling `qvm-feature` `anon-timezone` for Qubes-Whonix Templates? A change in https://github.com/QubesOS/qubes-core-admin-addon-whonix is probably required."
- marmarek on #8381: not a global default, "Most users prefer to see their local time" (rules out a core-admin default, supports per-template scope).
- Repository guide: handlers log and fall back, act only on LocalVM, keep the Kicksecure add-on and this one from fighting (Kicksecure #2), set defaults only when unset (`gui-events-max-delay`).

## Commits and tests

The repository has no unit tests (CI runs pylint and the package builds), so no test commit exists to separate; the single fix commit stays. pylint 10.00/10 and black -l80 clean on base and head.

Live test (round 1, accepted): the 13 Dec run tested the patch on the shipped 4.3.7 add-on (main needs qubes-core-dom0 >= 4.4.1, not in Qubes OS 4.3.2) and only the domain-load path. A new run covers the fresh-install path (qubes.PostInstall in a Whonix template clone, no qubesd restart), a StandaloneVM, a disposable, and the earlier regressions, and states the 4.3.7 backport scope.

## Text

The PR body is replaced, in Aaron Rainbolt's shape (#29, #20): what goes wrong for the user, what the change does and why only template-less qubes, then a bold "Testing and verification" fold of 3-5 sentences (where, before/after, regressions, untested scope, proof link), then plain folds with the decisive command and output lines (before, after, regressions, lint), then `Fixes QubesOS/qubes-issues#11308` and the one-sentence AI disclosure.

## Choice

A. Keep the code and commit (kind pr-keep). Answer the shape round on tree a19caf6a09053dc5ef4422205cb5c7fd04b3488d.
