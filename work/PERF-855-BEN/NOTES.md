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


## Resume 17 Dec (ben: PR against QubesOS, R4.4 benchmark; Claude Opus 5.5)
skills loaded: qubes-code-quality, qubes-submission-council, qubes-description-quality, clear-human-communication 2026-12-17T15:06:59Z
guide read: qubes-core-admin 2026-12-17T14:27Z
model: anthropic/claude-opus-5-5 (PI_MODEL of this session)

### Asked for / not asked for (C6.3)
ben, 17 Dec 10:08 UTC (ben-grande/qubes-core-admin#1) and 10:14 UTC (#855): PR on QubesOS/qubes-core-admin from our fork;
his commits that ours revert left out; virt_mode on AdminVM; PCI caches restored, invalidated by qubesd's attach/detach
events and rebuilt after a qubesd restart; table of qvm-pci ls and block listing (about 50 block devices on separate USB
devices) before/after on R4.4; reply on the new PR quoting both threads; @marmarek tagged on the invalidation decision.
Not asked for: block caches back, changes to his node memo, any post on his repository. Separate: qubesd start time and
VM __lt__ (PLAN-QUBESD-STARTUP.md only).

### Owner note (C1.2)
1. Owner: PCIDeviceExtension owns both PCI caches (_all_devices for dom0's device list, _attached per running qube);
   its own device-attach/device-detach/domain-shutdown/qubes-close handlers keep them in step. Block: the device-list:block
   handler owns one attachment map per listing (get_device_attachments(), unchanged from PR #1).
2. Reused: ben's two commits as written (rebased), _cache_get's qubes-close clearing, the existing event names, the
   existing PCI and block fixtures (TC_10_PCI, TestVM), the existing integ class TC_00_Devices_PCI and its assertDeviceIs.
3. Siblings: block and usb extensions update their device caches from the same qubes events (device-attach/detach,
   domain-shutdown); none of them sees changes made outside qubesd.
4. Places changed: qubes/vm/adminvm.py (virt_mode), qubes/ext/pci.py (handlers of ben's caches), qubes/ext/block.py
   (one-pass listing), tests (devices_pci.py, devices_block.py, integ/devices_pci.py, integ/devices_block.py).

### Duplication counts (C3.7), head vs main
- PCI device objects cached for the listing: 0 on main (only _cache_get for device-get), 1 list on head (ben's
  _all_devices); _cache_get unchanged. Two caches hold PCIDevice objects for different lookups (by port vs the whole
  listing); kept as ben wrote it.
- XML-to-attachment parsing for block: 2 places on main (get_device_attachments, _is_attached_to), 1 on head.
- Attached-PCI cache updates: one handler per event, no second place.

### Lab
p855 on aws (no R4.4 host reachable: aws3, aws4, e2e1 time out on SSH since at least 02:51Z): signed weekly devel ISO
Qubes-devel.202612061907 (sha256 e74fdfb9..., DIGESTS signature good from 9B7E61D3BB70C4B1335CE5B67B72A119CCCA57BB),
installed 14:43-14:51Z, initial setup 14:58-15:05Z (fedora-44-xfce only, no Whonix), dom0 "type": "pv" (xl list -l 0).
Host: aws, Intel Xeon 6975P-C, 32 vCPU, KSM run=0, QEMU mem-merge=off for the lab.


## Resume after context compaction, 17 Dec 17:20 UTC (Claude Opus 5.5 via ai-gateway-anthropic, see out.jsonl)
skills loaded: qubes-submission-council, qubes-description-quality, qubes-code-quality, clear-human-communication 2026-12-17T17:22Z
guide read: qubes-core-admin 2026-12-17T17:22Z
model: anthropic/claude-opus-5-5 until the retry engine moved the session to ai-gateway-anthropic/claude-opus-5-5 (same model, other route)

### GitHub after the orchestrator's note
QubesOS/qubes-core-admin#855: last update 2026-12-17T10:14:08Z (ben's issuecomment 7802603899), 5 comments, nothing newer
(API, 17:2x UTC). ben-grande/qubes-core-admin#1: ben's issuecomment 7802448975 (10:08 UTC) only, no reviews (snapshot
taken 16:53 UTC).

### Duplicate search (before the QubesOS PR)
tracker docs/submissions.md (as of 09:04 UTC): ben-grande/qubes-core-admin#1 is our only item on device listing caches,
and ben asked to move it to QubesOS. JUDGE-QUEUE items: none on core-admin device caching besides PERF-855-BEN's own.
Open PRs in QubesOS/qubes-core-admin matching "cache device": #855 (ben, the base of this work), #859 (ben, VM stats),
#840 (piotrbartman, device busy attribute), #407, #871, #382 (unrelated). No duplicate.

### run44b voided and re-run
Two run44b.sh instances ran at once (SESSION stock-c start at 17:02:08 and 17:03:08 UTC): the chain monitor was
restored after a session restart and started run44b again. Their package swaps interleaved (SWAP.log), three of the
four session JSON files are missing, INTEG final exited in 3 s ("refusing to run until qubesd is disabled"), and
e2e-p855-hvm plus sys-usb:sde on e2e-p855-f3 were left behind. bench/void-run44b.sh stopped the survivor, moved every
output of that attempt to /root/p855/void-run44b-doubled/ (VOID.txt says why; nothing there is a measurement), restored
the stock package (rpm -V: only .M /var/run/qubes, as after run44), removed the HVM qube and detached sde; the scene
matches run44 (8 running qubes, 49 block devices, 22 PCI, sda-sdc on f1-f3). run44b.sh now takes a flock on
/root/p855/run.lock, and runs once as the transient unit p855-run44b (started 17:18:44 UTC); the monitor only reads.

### Lab p855 stopped, 18:28:50 UTC
run44b (single run, 17:18:44-18:15:07 UTC) and the PVH check (18:15:34-18:24:10 UTC) done; results copied to
results44/lab-p855.tgz (sha256 189002e0f61169169c3c833bceee5e604c543d24ff4a8e9519fd74a9bb8c9593) and host-sar.txt.
Stock package back before the stop (qubes-core-dom0-4.4.1-1.99; rpm -V: only .M /var/run/qubes, as after every restore);
no test- qubes left; qvm-shutdown --all (e2e-p855-f4 killed after the timeout), dom0 poweroff, QEMU exited after 20 s.
Kept, stopped: /srv/e2e/p855 on aws (8.2 GB used, 339 GB free) for a benchmark re-run if shape round 4 asks for
removals. Re-run: on aws `LAB_SPARE_NIC=1 LAB_EXTRA_PCI=1 bash /srv/e2e/p855/scripts/boot-lab-p855.sh p855`, then the
50 USB devices with /srv/e2e/p855/scripts/usb-devices.py, then run44b.sh in dom0. Delete when the PR is out:
`rm -rf /srv/e2e/p855` on aws.

### Texts and queue, 18:30-18:56 UTC (Claude Opus 5.5)
- Writer: prose_writer.py, writer gate up on anthropic/claude-opus-5-5 (no Fable). PR body and reply written once each
  (a second reply launch at 18:35:56 was stopped before it wrote anything; reply.md is the first run's output).
- Councils (GPT 6.3 Astra, cut-only + reader): PERF-855-BEN-qubespr-body rounds 1-3 clean (rounds 2-3 reviewed my
  corrections of cut sentences that had become wrong, and the PCI hotplug sentence both readers asked for); final body =
  round-3 cut. PERF-855-BEN-qubespr-reply round 1 clean; final = cut minus four reader-skipped sentences without a
  required fact. RESPONSES.md in each round folder.
- style-check (checks/qubes-pr.txt): shape 0 FAIL / 4 WARN, commit-msg 0 FAIL on all 11, pr-body 0 FAIL / 10 WARN,
  comment 0 FAIL / 2 WARN, proof README 0 FAIL / 25 WARN; every WARN has its sentence in SUMMARY.md.
- Queue: held/PERF-855-BEN-qubespr.md and held/PERF-855-BEN-qubespr-reply.md written first, then items/PERF-855-BEN-
  qubespr.json (new-pr, draft, priority maintainer, tree d6eadb98) and items/PERF-855-BEN-qubespr-reply.json (comment on
  the new PR, target set from the PR's done marker).

- 2026-12-17T23:49:33Z skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication (Claude Opus 5.5, resume for the carried-commit check). Result: 67641c4c = fe4b39ea, 6c1e80b6 != 47888e0f (verbatim patch-id 4d59a944 vs c1f0d541, the rebase conflict fix); items unchanged; proposal in SUMMARY.md; evidence checks/carry-check-20261217T2345Z.txt.

## Resume, 18 Dec 00:09Z: the orchestrator's carried-commit decision of 17 Dec 23:53Z (Claude Opus 5.5)
- 2026-12-18T00:09Z skills loaded: qubes-submission-council, qubes-description-quality, qubes-code-quality, clear-human-communication
- guide read: qubes-core-admin 2026-12-18T00:09Z (section 5 Commits; precedent for crediting another author's commit: a4fa1adb
  "Based on marmarek's commit 4edb42c1 under the same name.")
- model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5)
- git ls-remote at 2026-12-18T00:09Z: QubesOS/qubes-core-admin main fb2b66d8 (the item's base), refs/pull/855/head e9da89d7 (unchanged).
- Replaying ben's 47888e0f onto 67641c4c (scratch worktree, removed): CONFLICT in qubes/ext/pci.py, 3 conflict hunks in 2
  places: the available-device loop (main: listDevices("pci")) and the attached-device block (main: UnknownDevice
  branch and `yield dev, {}`). The reply's "one conflict" was imprecise; the new texts name the two places, not a count.
- 2026-12-18T00:28Z done: series rebuilt (dff244b4 "Cache PCI devices" ours; head 1e010a23, tree d6eadb98),
  bundle 8c77e7d0, reply council round 2 clean (reply 87b70c92, body 269aae2b, commit message in dff244b4), proof folder
  and both items updated, RESPONSES.md written for shape round 4 and body round 3, hold markers noted.
