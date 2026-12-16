# SUMMARY: PERF-855-BEN (ben-grande's request on QubesOS/qubes-core-admin#855, 16 Dec 2026)

ben-grande asked on #855 (comment 7781453270) for implementation proposals that avoid caching the libvirt XMLDesc,
with benchmarks and the method. Done: measured on bare metal, prototyped on top of his four commits (rebased on
main, authorship kept, never squashed), tested (unit, whole suite, integration on the installed package), councils
clean (plan, patch, shape: ship; reply: clean; PR body: see below), proof folder written, two queue items.

## Queue items (JUDGE-QUEUE/items/)
- `PERF-855-BEN-comment-855.json`: kind comment on QubesOS/qubes-core-admin#855, `"priority": "maintainer"`, text
  `comment/reply.final.md` (the cut-only council's text, taken as is; style-check comment: 0 FAIL, 2 WARN).
- `PERF-855-BEN-draft-pr.json`: kind new-pr, draft, QubesOS/qubes-core-admin, title
  `Device listing with one libvirt pass per listing, on top of #855 [perf:low]`, bundle `perf855.bundle`
  (origin/main..perf855), head 0702f8f23782303be14c3fedf4e6ae589f16b77f, tree 762728120ed73dd45d79145ed41321595c895965,
  body `pr/body.md`. The user's pause on new submissions holds it; it goes out after the rework, as a draft, with the
  comment's PROOF_URL already published. Priority `low` is my proposal (listing gains of 40 % on this host, the
  client tool dominates); the skeptical judge may change it. If the judge opens the PR before posting the comment, a
  sentence "the branch is in <PR link>" can be added to the comment's last paragraph.

## What was found (numbers in proof-for-publish/QubesOS__qubes-core-admin__855-benchmarks/README.md)
- One XMLDesc costs 0.15 ms (0.24 ms busy); parsing 0.02 ms. The cost is the count: `block.Available` of a 6-device
  backend makes 63 XML reads on main (`BlockDevice.attachment` walks the running qubes per device), 20-52 ms;
  `pci.Available` of dom0 reads each node XML twice (93 libvirt calls, 46-89 ms). The per-qube `Attached` handlers
  that #855 caches cost 0.2-1 ms each.
- libvirt's libxl driver emits no VIR_DOMAIN_EVENT_ID_DEVICE_ADDED/REMOVED (0 occurrences in libvirt master
  `src/libxl/*.c`; the qemu driver has them): the TODO's invalidation source does not exist on Xen.
- xenstore `/libxl/<domid>/device/vbd` records (dom0-private) are slower than XMLDesc: 0.95 ms per qube, 10-14 ms for
  all, since every key is one xenstored round trip.
- The #855 draft (rebased on main) crashes `on_device_list_attached:pci` on dom0 (`AttributeError: 'AdminVM' object
  has no attribute 'virt_mode'`), calls `.append()` on a dict in its attach handler, keys `_attachments` two ways, and
  fails 11 of the 80 existing device unit tests; its caches leave `block.Available` at 63 reads.
- Prototype (tree 76272812): block Available 63 -> 13 reads (35/20 ms -> 5.9/5.4 ms quiet; 52/34 -> 10/6 busy),
  dom0 38 -> 13 reads, pci Available 93 -> 47 libvirt calls (46/49 -> 22/23 ms), qubesd load 312 -> 26 reads;
  shipped 4.3.53 package: `qvm-block ls` 402/406 -> 237 ms (quiet run), 659/633 -> 370 ms (busy run), attach/detach
  and qubesd restart faster too; outputs identical; functional checks and the integration test pass.
- Where the rest goes: the qvm-device client itself (`qvm-usb ls` 253-264 ms with 0.5 ms of server time; python +
  qubesadmin import 67 ms). Said in the comment and the proof.

## Branch (bundle perf855.bundle; patches in the proof folder)
49b9e034..cfce0b6b ben's four commits rebased on main fb2b66d8 (two conflicts resolved); then ours:
98ac816f ext/block: drop the attachment caches and blockStats probe; 4bb41e40 ext/pci: drop the lifetime device
caches; dbb26908 tests: block device fixtures with libvirt online and any port; d0b7f885 ext/block: look attachments
up once per device listing; c31d5b8e tests: cover the attachment lookup of listed devices; 0702f8f2 tests: check the
frontend a listed block device reports. Diff vs main: block.py +40 -30, pci.py +15 -18, tests +126 -5. Commit messages
style-check: 0 FAIL each; WARN prefix (`ext/block:`, `ext/pci:`): kept, the repository guide section 5 lists
`ext/block:` among the prefixes in use. Shape check: 0 FAIL; WARN size 103 changed non-test lines: 58 of them restore
main or remove the draft's caches, the rest is the per-listing map and ben's node memo; WARN old-tests 5 lines removed
from existing test files: the fixture's `get_qdb` gained a port parameter and `test_011` an assertion.

## Tests
- Unit, CI container: devices_block.py + devices_pci.py 82 passed (main 80). New tests: test_014 fails before the fix
  commit (6 != 1 XML reads) and passes with it; PCI test_004 fails on main and on the draft, passes on the branch;
  test_000 extension and test_011 assertion pass on main and branch. Whole suite minus integ: main 983 passed / 103
  failed / 36 errors, branch 985 / 103 / 36, identical failure sets (storage_reflink, storage_file, devices entry
  points, selftest: container environment). black, pylint 10/10; mypy: the same pre-existing error as main.
- Integration: TC_10_Attach test_000_attach_reattach (fedora-44-xfce) with the new assertions, qubesd stopped, on the
  installed patched package: OK (23 s); stock: OK. The host has no default net qube, which the test framework's
  cleanup dereferences (`self.app.default_netvm.name`, a framework bug also on main, noted below); a throwaway net
  qube named in the test-only `qubes-class-test.xml` made the run possible. First attempt without it: cleanup errors
  on stock and patched alike, and the patched run hung in the second test's setUp until its timeout; its orphaned
  test domain was destroyed and its volumes removed by hand.
- End to end on the shipped package: outputs identical between arms; attach, refused second attach, detach, virsh
  attach-disk outside qubesd listed, backend shutdown/restart, qubesd journal unchanged (proof results/checks/).

## Councils (/srv/lanes/council/, copies in COUNCIL/ on the lab host)
- PERF-855-BEN round 1 plan: blocking (7), all answered in RESPONSES.md; plan revised to A' (no authoritative cache,
  one map per listing). Round 2 patch: blocking (4), answered; code revised (explicit `attachments` parameter instead of
  `**kwargs` and an object memo; `_all_attached` and the libvirt node object removed; tests reworked; messages).
  Round 3 shape on tree 76272812: ship, 0 blocking; one wording point taken (message only, tree unchanged),
  TREE.reviewed written. Critic every round: openai/gpt-6.3-astra.
- PERF-855-BEN-comment round 1 (reply, cut-only + reader): clean; final text = cut text byte for byte.
- PERF-855-BEN-pr round 1 (prose on body.md, cut-only + reader): clean; final body = cut text with two typographic fixes
  (double spaces, one '; The' -> '. The', a period after PROOF_URL).

## style-check
- reply.final.md (--kind comment): 0 FAIL, 2 WARN: W12 possessive "the TODO's events" kept (the TODO is a thing, not a
  program); S6 long sentence is the disclosure, which must be one sentence.
- pr/body.final.md (--kind pr-body --title): 0 FAIL, 3 WARN: W12 possessives "dom0's 23 PCI devices", "each node's
  XML", "#855's caches" are plain English here; S6 long sentence is the disclosure, one sentence by rule.
- Proof README (--kind issue): 0 FAIL, 96 WARN: S6 semicolons separate medians and call counts inside table cells and
  the per-call figures of one sentence; W11 identifier density and S11 parentheticals are the API calls and versions a
  benchmark page must name; W12 possessives are "the repository's spec", "the backend's loop0", "libvirt's driver".
- Commit messages: 0 FAIL, prefix WARN answered above.

## Models, per step (from this lane's transcript, out.jsonl: every assistant message claude-fable-5-1)
- Reading #855, the code and the usb-proxy events; benchmark scripts; all measurements; analysis; PLAN.md; all code of
  the prototype and the tests; commit messages; proof README; FACTS files: Claude Fable 5.1 (anthropic/claude-fable-5-1).
- Reply text and PR body: prose_writer.py on Claude Fable 5.1 (WRITER-OUT model=claude-fable-5-1), edits after the cut
  by Claude Fable 5.1.
- Critiques: GPT 6.3 Astra (plan round 1, patch round 2, shape round 3, reply cut and reader, PR prose round).
- No Gemini model took part. No refusal fallback ran.

## Host state
- perf3bm: stock qubes-core-dom0-4.3.53-1 restored after each patched arm, `rpm -V` shows only the pre-existing
  `/var/run/qubes` mode; throwaway qubes e2e-p855-* and e2e-p855-net removed, dom0 loop images removed, the
  test-only `qubes-class-test.xml` removed, LOCK released (SWAP.log lines of this lane). /root/e2e/PERF-855-BEN keeps
  only scripts, results and logs.

## Follow-ups, not submitted (non-security, found by analysis)
- `qubes/tests/__init__.py` `remove_vms()` dereferences `self.app.default_netvm.name` and fails on a host whose
  default_netvm is None (also on main).
- `pre_attachment_internal` writes `devices_cache` before `attachDevice`; a failed attach leaves the entry until the
  next QubesDB change of that backend (affects the backend-shutdown detach path and events only).
- `PCIDevice.frontend_domain` keys `attached_devices()` by `bb_dd.f` while port ids are PCI paths, so it is None for
  devices behind a bridge.
- `DeviceInfo.serialize()` iterates a set for vendor/product/manufacturer/name/serial, so the property order differs
  between qubesd processes (harmless for parsers, confusing for diffs).
