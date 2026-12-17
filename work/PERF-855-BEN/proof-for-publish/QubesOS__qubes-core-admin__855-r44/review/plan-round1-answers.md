# RESPONSES, PERF-855-BEN-qubespr round 1 (plan), critic openai/gpt-6.3-astra

## Blocking

1. Unsigned commits by Ben. Accepted in part. We never sign his commits. His signed originals can't be kept: "Cache PCI
   devices" has the EXPERIMENTAL block commit as parent, which he asked to leave out, and both conflict with main, so any
   mergeable branch carries new ids for them. Keeping "Cache libvirt device nodes" unchanged would put the whole branch on
   a base 274 commits behind main, which only a merge commit could reconcile. Decision recorded for the orchestrator (it
   decides what the posting step pushes): (a) push his two rebased commits as they are (author Ben Grande, no signature)
   and sign only ours, the PR opened as a draft, the reply saying the rebase dropped his signature and asking how he
   wants them signed (the PR allows maintainer edits, so he can re-sign in place); or (b) hold the PR and ask him on
   #855 for signed rebases first. The lane recommends (a): he asked for the PR now ("even if just testing, for more eyes
   to see"), and (b) costs a round trip. Written into the item's notes; the lane does not decide it.
2. Broken intermediate commits. Accepted: the virt_mode property and the HVM test qube now come first, both pass on main;
   every commit of ours passes the device and adminvm modules. Ben's "Cache PCI devices" still fails four existing tests
   at its own commit: the test framework's leak check finds qubes of a closed app kept alive by his caches. Only a change
   inside his commit could fix that there, and he asked not to squash; our next commit clears the caches on qubes-close
   and all tests pass from there. The PR text says so.
3. Visible benchmark results. Accepted: the table is the first thing inside the bold Testing and verification spoiler;
   the visible text says what is slow and what changes.
4. Nested timings. Accepted: every number is labelled as a nested R4.4 lab (QEMU/KVM, host KSM off, guest memory not
   mergeable), the text says absolute and relative gains may differ on hardware, and libvirt call counts stand next to
   the times. No bare-metal R4.4 host exists in our labs. The PR is a draft anyway (point 1).
5. Intermediate benchmark arm. Accepted: timing arms are stock R4.4 (main, Qubes build), our build of main (control) and
   this PR, interleaved; ben's commits alone run only the integration tests, labelled as such. Exit codes and the outputs
   of qvm-block/qvm-pci/qvm-usb ls are compared between arms before any timing counts.
6. Cache reconstruction. Accepted: checks44.sh lists PCI devices before a qubesd restart and twice after it, with sys-net
   and sys-usb running with their devices attached, and compares the three; the PCI integration test runs both
   assignment directions across shutdown and start with QUBES_TEST_PCIDEV set to a spare NIC. Skipped tests don't count.

## Non-blocking

- PR destination and scope: accepted (QubesOS main, fork thread left alone, startup and __lt__ in
  PLAN-QUBESD-STARTUP.md). The new PR references #855, so GitHub links it there; no separate post on #855.
- PCI implementation: accepted. Attach, detach and shutdown now drop the qube's list (one handler), the next listing
  reads libvirt (one XMLDesc); no second representation of attachment pairs. A halted qube can't fill the cache:
  on_device_list_attached returns before the cache for a qube that isn't running.
- Startup versus listing: accepted; lazy refill kept; the in-process run times the first PCI listing of a fresh app
  separately from repeated listings.
- AdminVM and fixtures: accepted; "type": "pv" for dom0 on R4.4 (xl list -l 0 on the lab) and on R4.3.2; a PVH test
  (test_008) and the dom0 subtest of test_001 cover both exclusions.
- Block listing and node caching: accepted; one-pass map kept, block caches not restored (the reply asks). Ben's node
  memo keeps one node XML string per PCI device for the life of qubesd once the device list is cached; the proof gives
  its size.
- Test layout and coverage: accepted; three arms recorded; Black, pylint, mypy on main and head. A required block
  assignment across a restart: the block code keeps nothing between listings, so no test of a cache there.
- Benchmark design: accepted (all 50 devices checked per arm, running qubes recorded, warm-ups, 20 timed runs).
- Reply structure, word choice, sentence structure, public explanation, reply wording, review scope: accepted; they apply
  to the texts, which get their own prose rounds.
