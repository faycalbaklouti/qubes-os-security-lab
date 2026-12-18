# RESPONSES to council round 1 (plan), PERF-QUBESD-START-MORE-entrypoints

Critic: openai/gpt-6.3-astra. Author: anthropic/claude-opus-5-5.

## Blocking
1. "A changes runtime plugin discovery to save startup time" (a pool driver installed later is found today without a
   restart). Rejected, with evidence; the PR states the change in one sentence. Every Qubes package that registers a
   qubes.vm or qubes.storage entry point is qubes-core-dom0 itself (only core-admin's setup.py registers those groups
   among the 263 Qubes repositories in /srv/qubes-lab/repos), and its spec restarts qubesd on every update
   (rpm_spec/core-dom0.spec.in:174 `%systemd_postun_with_restart qubesd.service`). The add-ons that register
   qubes.devices, qubes-usb-proxy-dom0 (usb), qubes-gui-daemon (mic) and qubes-core-admin-addon-bridge-device, register
   a qubes.ext extension for the same class too, and their specs don't restart qubesd: their extension only loads at the next qubesd start
   (get_extensions() in Qubes.__init__), and the admin.vm.device.<class>.* methods are created when qubes.api.admin is
   imported. So with the packages Qubes ships, nothing that works today without a restart stops working. ben asked
   for exactly this change on #855 ("Reading them once could save about 0.1 s" -> "If it saves 0,1s, that is good",
   "Yes, separate PRs"); the decorator-only variant the critic prefers saves 8 of the 16 scans, about half of that.
2. "B misidentifies where the regression occurs" (pool.ListDrivers itself calls driver_parameters()). Accepted as a
   correction of the reasoning for B; it is one more reason not to cache only part of the readers. A has one reader,
   so the listing, parameter lookup and pool creation always see the same drivers.
3. "The proposed fixture cleanup leaves a second cache populated". Accepted, changed: substitute_entry_points will
   patch qubes.utils.get_entry_points (the one reader) for its group instead of importlib.metadata.entry_points, so
   a substituted group never enters the real cache and nothing needs clearing at its boundaries; nesting still
   works (each context wraps the function it finds). get_entry_point_one() keeps caching what was found inside the
   context, as it does on main (the api_admin.py fixture relies on the "test" pool driver after the context).
   TC_41_Utils_EntryPoint, which mocks importlib.metadata.entry_points itself, clears both caches in setUp and at
   cleanup.
4. "The regression test does not establish correct selection". Accepted: the new test resolves two names of one
   group and asserts each returns its own class, with a mock that honours group= and name= (so main fails on the
   number of scans, not on a spurious duplicate), and that the group was read once.

## Non-blocking
- Separate from the sorting change, benchmark against unmodified main, #1046 combination only as supplementary:
  accepted.
- "Compute reusable tuples of endpoint names once where the decorators are defined": rejected for this PR (see 1);
  with A the decorators read the cached group, and each generator gets a fresh iterator over the cached tuple,
  so every decorator still registers all names (checked: the list of admin.* methods is identical, proof step).
- Reject C: accepted.
- Fixture changes before the fix (C4.7): rejected with reason. Both fixture changes refer to qubes.utils.get_entry_points,
  which only exists with the fix, and without them the fix commit fails the existing suite (the api_admin.py setUp
  can't find the "test" pool driver). They are the test side of moving the read into qubes.utils; the new test is
  its own commit after the fix.
- Measurements answer different questions: accepted; the proof labels R4.4 restarts (installed RPMs, until the
  Admin API answers) and R4.3 offline import plus load separately, with medians, ranges, run counts and KSM state;
  generated admin.vm.Create.* and admin.vm.device.* methods checked as well as the listings.
- Wording notes for the eventual PR text (problem first, the existing cache described as caching found names, the
  behaviour change stated directly, Testing and verification fold): accepted for the PR text.
