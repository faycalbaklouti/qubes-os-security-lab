# Responses, round 1 (plan), PR 544

BLOCKING
1. test_044 doesn't prove scheduling. Accepted, test-only change: start_gui_for_stubdomain is patched with a plain Mock() (as test_039 does for start_gui) and the test asserts that asyncio.ensure_future got its return value once. test_043 uses the same Mock() for consistency and keeps assert_not_called() and assertAllCalled().
2. Fresh live run. Rejected for the code, with evidence: the shipped code hunk is byte-identical to the posted commit, and the brief for this rework says a commit split needs no new end-to-end run when the code is unchanged. The bare-metal run (AudioVM with only the audiovm service, sys-audio policy, an HVM qube using it; denial and notification before, none after, audio working in both) tested a 4.3 backport whose code diff is identical. The spoiler names it as a 4.3.36 backport. Accepted: the new commits get the unit runs before the fix, with it and with it reverted, and CI on every commit.
3. Two-tier folds. Accepted.
4. Options and maintainer evidence. Accepted: PLAN.md compares the guard with a policy-side fix (a deny notify=no rule for CheckWithTemplate+gui) and cites marmarek in QubesOS/qubes-issues#10534 (2026-06-16): "Yes, I think you are correct" about this guard, while GetAll denials are expected there and get a policy rule. The guard prevents the request itself.

NON-BLOCKING
- Change stays in on_domain_spawn(), no helper or policy change. Accepted.
- "59 lines under the threshold" as rationale. Accepted: removed. Both tests stay; they use different enabled services, so the launcher is built per test, as the neighbouring tests with special services do.
- Order: positive test, fix, regression test; imperative subjects. Accepted.
- Title. Accepted: `qvm-start-daemon: skip GUI checks in audio-only qubes [bug:low]`, the fix commit's new subject.
- Scope wording (unwatched and preloaded qubes excluded). Accepted: "starting a qube that uses this audio qube".
- Sibling comparison. Accepted: the commit body now says on_domain_start() requires the guivm service before starting a GUI daemon (true at line 914), and the speculative HVM consequence is dropped.
- Related, not Fixes. Accepted, kept.
- No reply to PipelineRetry. Accepted.
