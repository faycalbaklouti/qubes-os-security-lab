# Facts for the PR body: six commits on top of ben-grande's draft QubesOS/qubes-core-admin#855

## Where this PR goes and why it looks like this
- Opened on ben-grande/qubes-core-admin, base branch `cache-devices-xml`: the branch of his draft PR
  QubesOS/qubes-core-admin#855 ("Cache devices xml"), head e9da89d7. Write `QubesOS/qubes-core-admin#855` in full:
  in his fork a bare `#855` links to the wrong repository.
- His four commits stay as they are; the diff shows only our six. He asked on #855 for proposals that avoid caching
  the libvirt XMLDesc, with benchmarks and the method, and for changes as separate commits on top of his ("so we can
  see what differs"); then, after our comment there: "Link the PR here once it is done."
- The reader is ben: he wrote the base branch and knows the code. No Qubes basics.

## What breaks on his branch (what the caches do)
- Detaching a block device fails, and attaching it again is refused. The `device-list-attached:block` cache is
  filled before the attach and never updated, so the detach says "block device loop0 not attached to
  test-inst-front"; the attachment map keeps the old frontend, so the reattach says "already attached". Seen in the
  repository's integration test on a real Qubes OS 4.3.2 dom0 with qubes-core-dom0 4.3.53: fails with his head, passes with his base and with
  this PR.
- Six existing block unit tests fail on his head (the `find_unused_frontend` tests and four attach tests), through
  the blockStats probe.
- Listing dom0's attached PCI devices raises AttributeError: the pvh check reads `virt_mode`, which dom0 lacks.
- The caches have no reliable invalidation on Xen: libvirt's libxl driver emits no device-added or device-removed
  events (the TODO in his code).

## What is slow without the caches (main, and his base)
- A block listing reads the libvirt XML of running qube after running qube for every exposed device, until it finds
  the frontend: 63 XMLDesc calls for six devices with 13 running qubes. One XMLDesc costs about 0.15 ms, so the cost
  is the count, not the call.

## What the PR does (six commits)
1. ext/block: drop the attachment caches and the blockStats probe; their handlers and `find_unused_frontend` are
   back as on his base.
2. ext/pci: drop the lifetime device caches, their attach and detach handlers and the pvh check. Keep his node
   device XML memo per `PCIDevice` ("Cache libvirt device nodes"), holding only the XML string: a listed PCI device
   reads its node XML once instead of twice.
3. tests: block fixtures with libvirt online (`offline_mode` False) and `get_qdb()` for any port.
4. ext/block: look attachments up once per listing. The `device-list:block` handler builds the attachment map once
   with the existing `get_device_attachments()` pass and gives it to every device it lists. Each listing is one
   snapshot; nothing is kept between listings, so nothing needs invalidating. A device looked up on its own still
   reads libvirt on every access. The domain-load and qdb-change handlers take the frontend from the listed devices
   instead of a second pass. A listing of a qube without devices reads no XML.
5. tests: unit tests for the one-pass lookup (one XML read per running domain for a three-device listing, the
   frontend of each device, a second backend with the same port id) and for the per-listing PCI node lookup.
6. tests: the integration test TC_10_Attach test_000 checks the frontend a listed device reports after attach, after
   detach (none) and after reattach, in the object and in its serialized form.
- Nothing caches the domain XML, as ben asked.
- Diff against his branch: block.py +52 -86, pci.py +16 -61 (mostly his caches going away), tests +137 -5.

## Numbers (measured with the same six commits on main and on the 4.3.53 package, earlier today)
- In-process on the live libvirt of a bare-metal Qubes OS 4.3 host (13 running qubes, libvirt 10.5.0, Xen 4.19.6,
  KSM off), main vs the same commits on main, two interleaved passes: Available of a six-device block backend 63 ->
  13 XML reads, 35.3/20.1 ms -> 5.9/5.4 ms; qubesd load 312 -> 26 XML reads.
- Shipped package: the code commits backported onto qubes-core-dom0 4.3.53, built with the repository's spec,
  installed with rpm, stock/patched/stock interleaved, 3 warm-up and 10 timed runs: `qvm-block ls` 402/406 ms ->
  237 ms median.
- Not measured again on this branch: the code these commits add is the same here; only the base is older (on his
  base the PCI listing still reads every node device through listAllDevices, which main replaced later).
- Method, raw numbers and scripts: the benchmark page
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6c76567eb4986aff96f151ad984fcc3742c46d50/proofs/QubesOS__qubes-core-admin__855-benchmarks/README.md

## Testing on this branch (for the bold Testing and verification spoiler; head of the six commits, tree 046b8a66)
- Integration test `qubes.tests.integ.devices_block` TC_10_Attach test_000_attach_reattach (fedora-44-xfce template)
  with the new assertions, on a bare-metal Qubes OS 4.3.2 dom0 with qubes-core-dom0 4.3.53 (KSM off), qubesd stopped, the branch's code on
  PYTHONPATH (installed package unchanged; its libvirt templates and extension entry points are the same as on this
  base): his base OK (20.6 s); his head fails (detach `DeviceNotAssigned`, reattach `DeviceAlreadyAttached`); this
  PR OK (20.1 s).
- Unit tests in the CI container, run like this base's run-tests (`python3 -m qubes.tests.run`): his head 1044 tests,
  25 failures, 77 errors; this PR 1046 tests, 19 failures, 77 errors. The six block tests above fail on his head and
  pass here; nothing fails only here; the other failures are the same on both (storage pools, api_admin and the
  devices entry points in the container).
- The device test modules pass at each of the six commits. The two new unit tests fail on his base, on his head and
  with the two fix commits reverted, and pass here.
- black clean on the touched files, pylint 10.00/10 on the two modules, mypy the same three errors as his head.
- Not covered: no PCI device attached to a qube on this host.
- Proof page for this branch: PROOF_URL (results, logs, the six patches and the scripts).

## Decisive lines (for the plain trace folds, one fold per run)
- Integration, his head:
  `qubes.exc.DeviceNotAssigned: 'block device loop0 not attached to test-inst-front'`
  `qubes.exc.DeviceAlreadyAttached: 'Device test-inst-back:loop0::0 already attached to test-inst-front'`
  `FAILED (failures=2, errors=2)`
- Integration, this PR:
  `qubes.tests.integ.devices_block/TC_10_Attach_fedora-44-xfce/test_000_attach_reattach ... ok`
  `Ran 1 test in 20.134s`
  `OK`
- Unit, his head: `Ran 1044 tests in 78.983s` / `FAILED (failures=25, errors=77, skipped=127, expected failures=3)`
- Unit, this PR: `Ran 1046 tests in 89.987s` / `FAILED (failures=19, errors=77, skipped=127, expected failures=3)`
- Timing, main vs the same commits on main (in-process):
  `block available: dom0=13.73ms/38xml/46lv, backend=35.32ms/63xml/78lv`
  `block available: dom0=4.64ms/13xml/16lv, backend=5.9ms/13xml/16lv`

## Trailer
- Related to QubesOS/qubes-core-admin#855 (not Fixes).
- Written with AI assistance: Claude Fable 5.1 wrote the six commits and ran the measurements; Claude Opus 5.5 put
  them on this branch, adapted the PCI test and two commit messages, ran the tests here and wrote this text; GPT 6.3
  Astra reviewed the plan, the patch and both trees; nothing was checked by hand.
