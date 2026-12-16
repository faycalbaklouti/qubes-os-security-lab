# PERF-855-BEN lane notes

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T18:40Z
guide read: qubes-core-admin 2026-12-16T18:40Z
model: anthropic/claude-fable-5-1 (PI_MODEL; every assistant message of this lane, see out.jsonl)

## Owner note (C1.2), written before the code
1. Owner of the state: the block extension's `get_device_attachments(backend)` parses every running qube's libvirt XML
   into `{port_id: frontend}`; the `device-list:block` handler owns a listing; `devices_cache` (event-maintained) stays
   the owner of what the extension believes for events and backend-shutdown detaches, and is not used for answers.
2. Existing helpers reused: `get_device_attachments()` (the one XML parser; `_is_attached_to` was its duplicate and is
   deleted), `device_get()` (the device factory of both lookup paths), `DeviceInfo(attachment=...)` (already a
   constructor argument), ben's `hostdev_details_xmldesc()` memo in pci.py, `_cache_get` untouched.
3. Siblings: `device-list-attached:block`/`:pci` read one XML per qube (kept); usb-proxy answers attachments from its
   own QubesDB-fed cache (different data source, not copied).
4. Places changed: qubes/ext/block.py (`BlockDevice.__init__`, `attachment`, `on_domain_init_load`, `on_qdb_change`,
   `get_device_attachments` docstring, `device_get`, `on_device_list_block`), qubes/ext/pci.py (removal of the draft's
   lifetime caches, handlers and pvh check), tests.

## Duplication counts (C3.7)
- XML-to-attachment parsing: 2 places on base (`get_device_attachments`, `_is_attached_to`), 1 on head.
- attachment map computed per listing path: 2 on base (`get_device_attachments` call plus the per-device walk in
  `attachment`, both inside `on_domain_init_load` and `on_qdb_change`), 1 on head (the listing computes it, the two
  callers read `dev.attachment`).
- PCI node XML read per listed device: 2 on main (`_load_desc`, `interfaces`), 1 on head (ben's memo), 0 lifetime caches.

## Must keep working (C1.5), checked on the shipped package (checks.sh, results/checks-*)
- `qvm-block ls`, `qvm-pci ls`, `qvm-usb ls` output identical between stock and patched arms (same qubes, same devices).
- attach, second attach refused, detach, frontend sees /dev/xvdi come and go.
- an attachment made outside qubesd through libvirt (`virsh attach-disk`) is listed with its frontend and frontend-dev.
- backend shutdown: its devices disappear from the listing and the frontend's Attached list; restart re-exposes them.
- qubesd restart with attachments present; qubesd journal free of tracebacks.
- integration test `qubes.tests.integ.devices_block` TC_10_Attach (fedora-44-xfce) on the installed patched package.

## Measurements
- Baseline stock 4.3.53 (results/baseline.json, baseline-micro.json, baseline-profile.json): see SUMMARY.md table.
- In-process arms main / #855 rebased / prototype against the live libvirt, two interleaved passes
  (results/inproc-*-pass{1,2}.json, logs/inproc-*.log). The #855 draft crashed in `on_device_list_attached:pci` on
  dom0 (`AttributeError: 'AdminVM' object has no attribute 'virt_mode'`), so it has no pci numbers.
- Shipped package arms stock-a / patched / stock-b under the host lock (results/{stock-a,patched,stock-b}.json).

## Review triage (C3.8)
Plan round 1 (gpt-6.3-astra): 7 blocking, all accepted into the revised plan A' (RESPONSES.md round-1). Patch round 2:
4 blocking, all fixed in the owner (a, no new branch); shortstat before 157/53, after 181/53 (24 test lines the critic
asked for, 11 lines of explicit parameter and docstring). Shape round 3: ship.

## Council records
- round-1 plan: /srv/lanes/council/PERF-855-BEN/round-1 (blocking, answered in RESPONSES.md, plan revised to A').
- round-2 patch (gpt-6.3-astra): 4 blocking, answered in RESPONSES.md, code revised. round-3 shape (gpt-6.3-astra):
  ship, TREE.reviewed 762728120ed73dd45d79145ed41321595c895965, one wording point taken in the commit message.
- PERF-855-BEN-comment round-1 (reply): clean. PERF-855-BEN-pr round-1 (prose): clean.
- 21:01 UTC: queue items PERF-855-BEN-comment-855 (comment, priority maintainer) and PERF-855-BEN-draft-pr (new-pr,
  draft) written to JUDGE-QUEUE/items.

## Possible follow-ups, not in this work
- `pre_attachment_internal` writes `devices_cache` before `attachDevice`; a failed attach leaves the entry set until the
  next QubesDB change of that backend (affects only the backend-shutdown detach path and events). Same class as
  usb-proxy#65's undo-on-failure fix.
- `PCIDevice.frontend_domain` reads `attached_devices()` keyed by `bb_dd.f` while `port_id` is a PCI path, so it is None
  for devices behind a bridge (pre-existing, unused by the listing paths).
- qubesd load still reads one XML per running qube per running backend (26 here, was 312); one pass for all backends at
  load would need an "all loaded" hook.

## Resume 16 Dec (ben asked at 21:53 UTC: "Link the PR here once it is done.")
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T21:59:27Z
guide read: qubes-core-admin 2026-12-16T21:59:27Z
model: anthropic/claude-opus-5-5 (PI_MODEL of this session; Fable unavailable at start, family.note)

## Resume work, 16 Dec 21:55-22:55 UTC (Claude Opus 5.5)
- Branch for the PR into ben-grande/qubes-core-admin cache-devices-xml: worktree tmp/wt-ben-head, branches perf855-ben and
  cache-devices-xml-one-pass at 3ce3f4786b29c72d7059629cf129f593ee0ffab3, tree 046b8a6630c1444e03b003fa4271c8e2be0a7a54,
  six commits on ben's e9da89d7 (his base: main 747cff1d of 14 Sep 2026, 274 commits behind today's main).
- Conflicts (C3.5, ours only): commit 1 in `_is_attached_to` (base loop kept, blank lines restored: block.py == base after
  commit 1); commit 2 in `on_device_list_pci` and `on_device_list_attached` (base handlers kept: pci.py == base + ben's memo,
  same hunks as on main); commit 4 in `attachment` (ours taken, `_is_attached_to` removed); commit 5 in both test files
  (main's test_013, test_002, test_003 left out; our test_004 moved to the base's `listAllDevices()` mocks).
- Message fixes: commit 2 ("a listing reads each node device XML once instead of twice (23 ...)" is main-only, now "a
  listed device reads its node device XML once instead of twice"); commit 1 (shape critic: "handled in the next commit"
  removed). Test helpers: f-strings -> .format(): with f-strings black 26.12 adds a trailing comma to the untouched
  TestVM signature; the file has none on the base or on main. The main-based branch perf855 has the same black failure.
- Owner note (C1.2): unchanged from the main-based work (get_device_attachments() owns the map; the listing owns one).
- Duplication counts (C3.7), this tree: XML-to-attachment parsing 2 places on base (get_device_attachments,
  _is_attached_to), 1 on head; attachment map per listing path 2 -> 1; PCI node XML reads per listed device 2 -> 1 (the
  base's listing loop also reads each node's XML for its name; main replaced it with listDevices("pci")).
- Review triage (C3.8), shape round PERF-855-BEN-benpr/1: 8 non-blocking points: 7 no change (reasons in RESPONSES.md),
  1 fixed in the owner (message). shortstat e9da89d7..HEAD before and after: 5 files, 205 insertions, 152 deletions.
- Unit (container, as the base's run-tests: python3 -m qubes.tests.run): ben head 1044/25 F/77 E, ours 1046/19 F/77 E;
  diff: test_020, 022, 040, 042, 047, 048 of devices_block (find_unused_frontend via blockStats) fail only on his head.
  pytest collects nothing from qubes/tests on this base (no [tool:pytest] in setup.cfg); device files pass at each commit.
- Integration (perf3bm, boot_id 7824a2b8, KSM 0, qubesd stopped, tree on PYTHONPATH, templates/ and setup.py identical to
  4.3.53's source): ben base OK 20.6 s, ben head FAIL (DeviceNotAssigned on detach, DeviceAlreadyAttached on reattach),
  ours OK 20.1 s. No package swap; LOCK taken with flock; test qubes, throwaway net qube, class XML and source trees removed.
- Councils: PERF-855-BEN-benpr/1 shape ship (tree 046b8a66); PERF-855-BEN-benpr-body/1-3 prose clean (final = r3 cut);
  PERF-855-BEN-link-comment/1 reply clean (final = cut).

## Hold fix 2026-12-16T23:16:27Z (Claude Opus 5.5)
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council (loaded earlier in this lane, rules followed from the lane record) 2026-12-16T23:16:27Z
Councils PERF-855-BEN-benpr-holdfix rounds 1-3 (plan, plan, prose clean). Details in SUMMARY.md.
