# PLAN: QubesOS/qubes-mgmt-salt-dom0-qvm#43 rework (code and text)

## Problem

A Salt state dry run (`qubesctl --dom0-only state.single qvm.prefs ... test=True`) of `qvm.prefs` or `qvm.devices` changes the live qube: properties are set and PCI devices are assigned, while the output says `Result: None`. `prefs()` and `devices()` in `_modules/ext_module_qvm.py` never check `__opts__['test']`, unlike `service()`, `features()`, `tags()` and `firewall()`. User report: QubesOS/qubes-issues#9279 (P: default).

## Code options

A. Guard each mutating call (`setattr`/`delattr`, `assign`/`unassign`) with `if not __opts__['test']:` inside `prefs()` and `devices()` and keep building the status with the predicted change. That makes 6 guards, +16/-10 lines. It is the pattern the four sibling functions use in this file (l.1372, 1598, 1720, 1832).
B. Return early from `prefs()`/`devices()` in test mode after computing the changes. This would need the change-prediction code split from the mutation code, which are interleaved in both functions (the pcidevs loop resolves devices and assigns in one pass). It is a larger refactor, and the sibling functions show the maintainers' pattern is a local guard (the parser refactor in #10 was closed without merging).
C. Stop it in the state layer (`_states/ext_state_qvm.py` `_state_action`): skip the module call in test mode. Then no predicted changes are reported, which breaks the dry-run output users rely on. Also, the modules own the test-mode check for every other function.

Choice: A. Evidence: the four siblings in the same file, and marmarek's review pattern of putting the fix in the owning function and keeping it small (guide section 7, #39, #10).

Inside A:
- Use `__opts__['test']`, the file's only form (11 uses in the module, 0 of `.get`).
- Keep the `log.info("Setting ...")` line inside the guard, so a dry run doesn't log a change it didn't make.
- Keep the guard on detach's `unassign()`, although detach currently fails earlier with a `TypeError` (separate bug, tracker-only). Without it, fixing that bug later would bring the dry-run mutation back. The PR text mentions this in one sentence.
- Direct module calls (`qubesctl qvm.prefs ... test=true`, the issue's own steps) stay unchanged. Salt sets test mode only for state runs, and `tests/tests-salt-call` documents that direct calls don't support it. Changing the argument handling shared by all `qvm.*` functions is out of scope, so the PR says "Related to", not "Fixes".
- No new test: the repository has no automated tests (CI builds only). `tests/tests-salt-call` is manual, has no devices case, keeps its preferences case disabled, and never checks the qube between runs. Verification is end to end on the built RPM.

Commit: one commit with the subject "Honor test mode in qvm.prefs and qvm.devices" (the plain imperative style of 20/22 recent commits). The body says what was wrong and what changed, and ends with the bare `QubesOS/qubes-issues#9279` form for related work.

## Text options

1. Reuse the commit body as the visible text, with one sentence on why it is "Related to" rather than "Fixes", and one on detach. The Testing and verification spoiler (3-5 sentences, proof link), then one fold with the decisive before, after and reverted lines. Trailer last.
2. Keep the old body's table of four runs in visible text. This is rejected: marmarek asked on 15 Dec for testing info to stay out of the visible description, and this repository's merged bodies are 1-3 plain sentences (median 19 words when not empty; guide section 6, #34, #35, #40).

Choice: 1, revised after round 1. Visible text: symptom, cause and fix, and the direct-call limit (it decides "Related to"). The bold Testing and verification spoiler comes first: release, installed RPMs, outcomes, the detach gap, and the proof link. Below it are plain folds for stock, patched (with normal application) and stock reinstalled. Each fold holds the command, the initial state, `Result: None` with the predicted change, and the state after. Full logs are on the proof page.

## Decision after round 1

Code option A as written (six guarded blocks, `__opts__['test']`, log inside the guard, detach guard kept). Text option 1 with the round 1 changes: the detach gap moves into the testing spoiler, and there are per-run folds with the command and the predicted change.
