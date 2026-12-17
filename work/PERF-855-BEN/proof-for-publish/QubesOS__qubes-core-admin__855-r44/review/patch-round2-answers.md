# RESPONSES, PERF-855-BEN-qubespr round 2 (patch), critic openai/gpt-6.3-astra

Series reviewed: perf855-qpr (efb5083c). Revised series: perf855-qpr2.
git diff --shortstat origin/main, before and after this round:
    7 files changed, 342 insertions(+), 58 deletions(-)
     7 files changed, 312 insertions(+), 54 deletions(-)
    62ffa62e0d5f4285cf23720315e2970e422128a5
    f549f1bb2378822e6e0ea96c03dd221abeab7a37
(the series shrank: the PVH check and the stale frontend_domain cache went back to main's code)

## Blocking

1. PVH shortcut reads the configured mode. Fixed in the owner (our PCI commit, no new branch). The default virt_mode
   follows the current PCI assignments (qubes/vm/qubesvm.py _default_virt_mode), and unassigning a required device of a
   running qube is allowed (test_491), so the shortcut could hide a device that stays attached. With the cache the
   shortcut saved one XML read per qube start, so our commit drops it and restores main's condition. New unit test
   test_008_list_attached_after_unassign_while_running: the default (PVH) mode with a hostdev in the XML lists the
   device; it fails at Ben's commit and passes after ours. The AdminVM virt_mode property stays, as Ben asked for it.
2. Chained comparison in assertDeviceIs. Fixed in the new test: it uses assertIn/assertNotIn on the attached devices
   directly and doesn't call the helper. The helper bug (attached == device in ...) is on main too, used by tests that
   only run with QUBES_TEST_PCIDEV set: tracker item, not folded in.
3. frontend_domain kept its first attachment map for the life of the device object. Fixed in our PCI commit: the
   property reads xenstore on every access again, exactly main's code. Nothing in qubesd reads it, so no test; the
   commit message says so.
4. Ben's "Cache PCI devices" fails four existing tests at its own commit (the framework's leak check). Not fixable
   inside his commit without squashing ours into it, which he asked not to do at this stage. The reply asks him
   whether to fold our PCI fix into his commit when he re-signs it; the PR is a draft until then.
5. Subject over 61 characters. Fixed: "tests: check PCI attachments after restarts".
6. R4.4 evidence. Being produced now on the R4.4 lab (interleaved arms, 50 USB block devices, integration tests); it
   goes into the PR's Testing spoiler and the proof page, not into commit messages.

## Non-blocking

- 0001-0002: messages rewritten (0001 as suggested; 0002's comment now "PVH qubes can't have PCI devices").
- 0003-0006: unit tests call the handlers directly, as the module does; the integration test exercises the real
  domain-shutdown event on R4.4. Mock setup: the reuse check now extends test_000 instead of a fourth copy of the
  mock block (test_004 removed).
- 0007-0010: 0008's message rewritten without the R4.3 numbers (ben asked for R4.4 numbers in the PR, not in
  messages), and it states the direct-lookup trade-off. 0010's message as suggested.
- 0005 wording: taken ("Drop a qube's cached list on attach, detach and shutdown. The next listing reads it from
  libvirt"; "Changes made with virsh or xl don't invalidate the cache").
- 0011 wording: taken.
- Shape checker warnings: answered in SUMMARY.md with the final shape check.
