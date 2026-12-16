# Context for the shape review: six commits on top of ben-grande's draft QubesOS/qubes-core-admin#855

What ships: a PR against ben-grande/qubes-core-admin, base branch `cache-devices-xml` (his draft #855, head
e9da89d7, four commits by Ben Grande on main 747cff1d of 14 Sep 2026). The PR adds only our six commits; his four
stay unchanged with his ids and signatures. He asked on #855 (16 Dec 18:31 UTC): "If you make modifications that
reuse my commits, please make separate commits and don't squash with mine (at least at this initial stage), so we
can see what differs", and "I don't like caching the libvirt XMLDesc at all", "The goal is speeding things up". At
21:53 UTC he asked: "Link the PR here once it is done."

Tree under review: 046b8a6630c1444e03b003fa4271c8e2be0a7a54 (head bb0194c1).

Where the change came from: the same six commits were written on top of his commits rebased onto today's main
(fb2b66d8) and had a shape round there (tree 762728120ed7, verdict ship, GPT 6.3 Astra). That branch was not sent,
because our posting step does not re-sign commits someone else wrote. Here they are applied to his original head:

- Conflict resolutions keep his base code: where his base (747cff1d) still has the older loops that main later
  rewrote (`findall("devices/disk")` with a `None` check, `listAllDevices()` with `listCaps()` in the PCI listing,
  the hostdev loop without the `DeviceNotFound` fallback), the commits restore those exactly as they are on his
  base. After commit 1 `qubes/ext/block.py` equals his base byte for byte; after commit 2 `qubes/ext/pci.py` equals
  his base plus his node XML memo from "Cache libvirt device nodes", with the same hunks as on main.
- The added code lines of the fix commit are identical to the main-based version.
- The PCI test uses his base's mocks (`listAllDevices` with `listCaps`, positional `PCI_XML.format`), since his
  base predates `listDevices("pci")`. Its docstring says what it asserts on this base: one node lookup per device
  per listing (his base also reads each node's XML once in the listing loop to get the name).
- The PCI commit message said "a listing reads each node device XML once instead of twice (23 reads for 23
  devices here)", which holds only on main; it now says "a listed device reads its node device XML once instead
  of twice", true on both.
- The test helpers use `.format()` instead of f-strings: `qubes/tests/devices_block.py` has no f-strings on his
  base or on main, and black (26.12) adds a trailing comma to an untouched signature once a file has f-strings.

Size: the PR diff changes 215 non-test lines (block +52 -86, pci +16 -61), most of it removing his caches (his four
commits add +127 -44 non-test lines to his base). Against his base the branch changes 106 non-test lines (block
+40 -33, pci +15 -18).

Verification on this tree (logs in the lane):
- Unit, CI container, the way this base's run-tests runs the suite (`python3 -m qubes.tests.run`): his head 1044
  tests, 25 failures, 77 errors; ours 1046 tests, 19 failures, 77 errors. The only difference: six block tests
  (test_020, 022, 040, 042, 047, 048) fail on his head and pass on ours; nothing fails only on ours. Device modules
  at every commit: his head 6 failed / 56 passed, then 62, 62, 62, 62, 64, 64 passed.
- New tests, three arms: test_014 (block) and test_004 (PCI) fail on his base, on his head and with both fixes
  reverted, pass on our head; test_014 also fails before the block fix commit.
- black clean on the touched files, pylint 10.00 (his head 9.97, his long TODO lines), mypy the same 3 base errors.
- Integration, bare-metal Qubes OS 4.3.53 dom0 (libvirt 10.5.0, Xen 4.19.6, KSM off), qubesd stopped, the tree on
  PYTHONPATH (templates and entry points identical to the installed 4.3.53), TC_10_Attach test_000_attach_reattach
  (fedora-44-xfce) with our assertions: his base OK (20.6 s), his head FAIL (detach: `DeviceNotAssigned: 'block device
  loop0 not attached to test-inst-front'`; reattach: `DeviceAlreadyAttached`), ours OK (20.1 s).

Code authors: the six commits by Claude Fable 5.1 (16 Dec); the rebase onto his head, the conflict resolutions, the
PCI test adaptation and the two message and format fixes by Claude Opus 5.5.
