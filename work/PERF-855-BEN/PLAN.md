# PLAN: implementation proposals for QubesOS/qubes-core-admin#855 ("Cache devices xml")

## Problem

ben-grande's draft #855 (4 commits, conflicts with main) caches per-qube libvirt `XMLDesc()` results and PCI
node-device XML to speed up device listing; he writes "I don't like caching the libvirt XMLDesc at all" and asks for
implementation proposals with benchmarks. Measured on a bare-metal Qubes OS 4.3.2 host (KSM off, libvirt 10.5.0,
Xen 4.19.6, 13 running qubes, 9 exposed block devices, 23 PCI devices; main's `qubes` package run in-process against
the live libvirt, every libvirt call counted; results/main-inproc.json):

| path on main | time | libvirt calls |
|---|---|---|
| one `virDomain.XMLDesc()` + lxml parse | 0.14 ms + 0.02 ms | 1 |
| `admin.vm.device.block.Attached` (one qube) | 0.2-0.45 ms | 1 XMLDesc |
| `admin.vm.device.block.Available` (backend with 6 devices) | 23.8 ms | 63 XMLDesc + 15 (`BlockDevice.attachment` walks every running qube per device) |
| `admin.vm.device.block.Available` (dom0, 3 devices) | 11.3 ms | 38 XMLDesc |
| `admin.vm.device.pci.Available` (dom0, 23 devices) | 40 ms median, 97 max | 46 `nodeDeviceLookupByName` + 46 node `XMLDesc` (2 per device per listing) |
| `admin.vm.device.pci.Attached` (one qube) | 0.2-1 ms | 1 XMLDesc |
| `get_device_attachments(backend)` (every QubesDB change) | 6.8 ms | 13 XMLDesc |
| `qubes.Qubes()` load | 376 ms | 351 XMLDesc (67 ms) |
| xenstore `/libxl/<domid>/device/vbd` records, one qube / all 13 | 0.75 ms / 10 ms | 0 (xenstore: ~35 us per key, 5 keys per disk) |
| `qvm-block ls` wall clock (stock 4.3.53 package) | 431 ms | server side about 108 ms on 4.3.53; the client tool itself about 270 ms |

So one XMLDesc is cheap here; what costs is the number of calls in two loops: `BlockDevice.attachment`
(devices x running qubes XMLDesc inside `serialize()` of every `Available` call) and the two node-device lookups per PCI
device per listing. The per-qube `Attached` handlers (what #855 mostly caches) cost under 1 ms each.

## Options

A. Answer from the state qubesd already keeps (no XML cache).
   - `BlockDeviceExtension.devices_cache[backend][port_id]` already holds the frontend of every exposed block device:
     filled at domain-load from libvirt, refreshed from libvirt on every `domain-qdb-change:/qubes-block-devices`
     (`get_device_attachments`), updated by `device-pre-attach`/`device-pre-detach`, cleared on backend shutdown, set
     to None on frontend shutdown, and already trusted by `on_domain_shutdown` to detach devices. The extension's
     `device_get()` (owner of the cache, used by both `device-list:block` and `device-get:block`) passes that frontend
     into `BlockDevice(..., attachment=...)`; `BlockDevice.attachment` (the XML walk) and `_is_attached_to` go away.
     The cache entry written before `attachDevice`/`detachDevice` is undone when libvirt fails, so a failed attach
     does not leave the device "attached" (the bug class found in usb-proxy#65).
   - PCI: `on_device_list_pci` yields the existing `_cache_get()` object per port instead of a new `PCIDevice`, so the
     lazily loaded vendor, product and interfaces (static hardware data from the node device XML) are read once per
     qubesd lifetime; `_cache_get` is the cache the file already has (cleared on `qubes-close`, with marmarek's hotplug
     FIXME), so no new `_all_devices`, `hostdev_details_xmldesc()` or `_hostdev_details` fields.
   - Leave alone: the one-XMLDesc-per-qube `Attached` handlers (0.2-1 ms), `find_unused_frontend`, `get_device_attachments`
     (the refresh that keeps `devices_cache` honest against libvirt, and the only place that sees `xl`/`virsh` changes).
   - Risk: a device attached outside qubesd shows its frontend only after the next QubesDB change of that backend (today
     `attachment` sees it at once); libvirt/Xen still refuses a second attach of a device in use. Expected: `Available`
     drops from 24 ms to QubesDB-only (about 1-2 ms); `pci.Available` from 40-97 ms to a few ms after the first listing.
   - Tests: unit tests in `qubes/tests/devices_block.py` and `devices_pci.py` (attachment from the cache, undo on
     failure, no XMLDesc in Available), integration test in `qubes/tests/integ/devices_block.py`.

B. Read attachments from the Xen toolstack's own record (`/libxl/<domid>/device/vbd/*`, dom0-private xenstore).
   No libvirt, no cache, sees `xl`/`virsh` attachments. Measured slower than XMLDesc (0.75 ms per qube, 10 ms for all
   13, vs 0.16 ms per qube) because every key is a xenstored round trip. Rejected on the numbers; kept as evidence.

C. #855 as it is: per-qube XML result caches (`_attachments`, `_attachments_with_options`, `_attached`, `_all_devices`)
   invalidated by qubesd's own attach/detach/shutdown. Saves about 5 ms per `qvm-block ls` here (13 x 0.35 ms) plus the
   PCI part; its TODO invalidation source does not exist on Xen: libvirt's libxl driver emits no
   `VIR_DOMAIN_EVENT_ID_DEVICE_ADDED/REMOVED` (checked in libvirt master `src/libxl/*.c`, 0 occurrences; the qemu driver
   has them); the draft also keys `_attachments` by port_id in one handler and by vm in another, and calls `.append()` on
   a dict in `on_device_attach`. ben rejects this direction himself.

## Revision after round 1 (critic gpt-6.3-astra; answers in COUNCIL round-1/RESPONSES.md)

A is revised to A': no authoritative cache. `BlockDevice.attachment` stays a live libvirt read (through the one XML
parser `get_device_attachments()`, `_is_attached_to` deleted); the `device-list:block` handler computes that map once per
listing and hands each device its frontend, so `Available` makes one XMLDesc per running qube instead of one per device
per running qube; the two callers that enumerate devices for the event cache (`domain-load`, `domain-qdb-change`) take
the frontend from the listed devices instead of computing the map a second time. PCI: no lifetime object reuse; ben's
node-XML memo per object stays and his `_all_devices`/`_attached` lifetime caches go, so a listing reads each node XML
once and still enumerates live. Tests assert behaviour and a bound of N XMLDesc per listing. The proof separates
in-process arms (main, #855 rebased, prototype) from shipped-package arms (stock 4.3.53, 4.3.53 + backport,
interleaved), diffs the tool outputs between arms, and the comment quotes measured numbers only.

## Maintainers' preference

ben: "I don't like caching the libvirt XMLDesc at all" (#855, 16 Dec) and he suggested checking the invalidation
events after the usb-proxy work; his TODO lists `virsh`/`xl` changes as something the implementation must support.
marmarek on #999: no extra passes, no duplication. A' keeps every read live, adds no state beyond one map per listing,
and removes the draft's four caches. Separate commits on top of ben's four (rebased on main, authorship kept), with the
benchmark method and raw numbers in the proof folder; the comment gives the design, the decisive measurement, its
limitation (the client accounted for about 270 ms of the 431 ms stock `qvm-block ls`) and one link.

Choice: A'.


## Resume, 16 Dec 21:54 UTC: where the PR goes (decided by the orchestrator, recorded by Claude Opus 5.5)

ben-grande answered our comment on #855 at 21:53 UTC: "Link the PR here once it is done." Options:

1. PR into his branch `ben-grande/qubes-core-admin:cache-devices-xml` (head e9da89d7) with only our six commits on top,
   his four commits unchanged (ids and signatures). Chosen. Evidence: his request of 18:31 UTC ("please make separate
   commits and don't squash with mine (at least at this initial stage), so we can see what differs"); the diff then
   shows only our changes; our posting step signs every commit it pushes and never signs commits someone else wrote
   (ORCHESTRATOR-DECISIONS 21:20 and 21:54 UTC). Cost: his base is main of 14 Sep (747cff1d), so our commits were put
   on that base and tested again there; the timings stay those of the same commits on main.
2. PR against QubesOS/qubes-core-admin main with his commits rebased first: held at 21:20 UTC, because the push would
   carry copies of his commits under new ids that we can't sign as his.
3. PR against main with only our commits, without his: would drop the commits he asked us to build on; not offered.

The link comment on #855 offers option 2's target (main) if he prefers it; a main-based branch with the same six
commits exists (perf855, needs the `.format()` fix of the test helpers before it goes anywhere, see SUMMARY.md).


## Hold fix, 16 Dec 23:05 UTC (pre-judge hold PERF-855-BEN-benpr, automatic round 1; Claude Opus 5.5)

The pre-judge held the new-pr item for three text fixes, tree 046b8a66 unchanged. Plan, one change per point:

1. Commit e4ecb9e8's subject is 61 characters and `style-check --kind commit-msg --repo ben-grande/qubes-core-admin`
   fails above 60. Options: (a) "tests: block device fixtures for online libvirt, any port" (57), (b) "tests: block
   fixtures with libvirt online and any port" (54; "block" can read as a verb), (c) "tests: fix block fixture
   offline_mode and QubesDB port" (55; names the mechanism but "fix" overstates a fixture change). Chosen (a): keeps the
   words of the old subject and the repository's `tests:` prefix. The body of the message stays. Done with a reword of
   that one commit and a replay of the three commits above it (git rebase), so commits 3-6 get new ids. Check: each new
   commit's tree equals the old one's, the head tree stays 046b8a6630c1444e03b003fa4271c8e2be0a7a54, ben's e9da89d7 stays the
   parent of commit 1.
2. The PR body says "on a bare-metal Qubes OS 4.3.53 dom0". 4.3.53 is the qubes-core-dom0 version; the release is 4.3.2
   (proof page: "bare-metal Qubes OS 4.3.2 host. Its dom0 has qubes-core-dom0 4.3.53-1"; logs: "installed:
   qubes-core-dom0-4.3.53-1.fc41"). New words, as the judge gives them: "on a Qubes OS 4.3.2 dom0 with qubes-core-dom0
   4.3.53". The other "4.3.53 package" phrase in the body names the package and is right.
3. The disclosure says GPT 6.3 Astra "reviewed ... this text"; it also cut it (council PERF-855-BEN-benpr-body rounds
   1-3, cut-only). New: "GPT 6.3 Astra reviewed the plan, the patch and both trees, and reviewed and cut this text".
4. Proof page: its commit table names commit 0003 by the old subject and `patches/` holds the old patch files. Update
   the table row and regenerate `patches/` from the new commits (git format-patch), so the page shows the commits the PR
   carries. Run logs (`results/unit/*.log`) stay verbatim: they record runs of the same trees under the pre-signing ids
   and old subject. The page already says signing changes the ids, not the tree. The body's proof link goes back to the
   PROOF_URL placeholder and the item's "proof" to the folder path, so the publisher publishes the refreshed page and
   fills the permalink.

No other word of the body changes, so no new prose cut (the judge: re-run only if the body changes beyond those words).
Checks: style-check commit-msg on all six commits with --repo ben-grande/qubes-core-admin, pr-body with title, shape
on the new head, issue on the proof README; 0 FAIL each. Then the item file gets the new head_commit, commits, bundle,
bundle sha256 and body sha256.

### Revision after hold-fix plan rounds 1-2 (critic gpt-6.3-astra, answers in COUNCIL/PERF-855-BEN-benpr-holdfix/round-{1,2}/RESPONSES.md)
Subject: "tests: adapt block fixtures for online libvirt and any port" (imperative). Version: "on a bare-metal Qubes OS
4.3.2 dom0 with qubes-core-dom0 4.3.53". Disclosure: GPT 6.3 Astra "reviewed and cut this text"; "three commit
messages". Beyond the hold, as round 2 required under the PR standard: benchmark counts moved from the visible text
into the bold spoiler with their unit, and every trace fold starts with its command and labels its arms (base's passing
integration run and the new tests passing added). Round 3 (prose, cut-only + reader) on the final body and title:
clean; final = its cut, with three cut changes put back (a broken Markdown link, a W12 possessive, a semicolon).


## Resume, 17 Dec 14:21 UTC: ben's answer, a PR against QubesOS (Claude Opus 5.5)

Problem: ben (ben-grande/qubes-core-admin#1, issuecomment 7802448975; #855, issuecomment 7802603899) wants the work as a
PR against QubesOS/qubes-core-admin, without his commits that ours revert, with `virt_mode` added to AdminVM, the PCI
caches restored with invalidation from qubesd's own attach/detach events (rebuilt after a qubesd restart), and a table of
`qvm-pci ls` and block listing times before and after the PR, on R4.4, with about 50 block devices on separate USB
devices. He wants the reply on the new PR, quoting both threads and tagging @marmarek.

Asked for: PR on QubesOS; leave out reverted commits of his; AdminVM.virt_mode; restore the PCI caches with Qubes-event
invalidation; R4.4 benchmark table (qvm-pci ls, block listing, 50 USB block devices), handler timings allowed; reply on
the new PR quoting and linking; @marmarek tagged. Not asked for: block caches back (he only answered the PVH check under
that quote), changes to his node memo, anything on his repository.

### Branch layout (options)
1. main + his "Cache libvirt device nodes" and "Cache PCI devices" rebased (author Ben Grande, content his; one
   mechanical conflict in "Cache PCI devices": main's `listDevices("pci")` loop and `UnknownDevice` branch) + ours.
   His two block commits ("EXPERIMENTAL Filter block devices to avoid XMLDesc", "Cache block devices") left out, as he
   asked. Leaving out the EXPERIMENTAL commit between his PCI commits, and main's conflicts, force new ids, so the two
   kept commits lose his signature. Chosen: it is the only layout that follows both of his instructions.
2. Only our commits, his PCI work re-implemented in them: rejected, he asked on 16 Dec not to squash his work into ours.
3. His four original commits + ours with revert commits: rejected, he asked to leave out reverted commits; it also
   conflicts with main.
Signing: post_apply.py holds on commits not authored by us and never signs them (rebuild(), "not signing it"). Option 1
needs the orchestrator to let the judge push his two rebased commits unsigned, as they are, and sign only ours; the
reply says the rebase dropped his signature and asks how he wants it (re-sign them on his branch and we rebase ours, or
re-sign at merge). Marek keeps contributors' signatures when merging ("would invalidate commit signature, which I'd
like to preserve", core-admin-client#499), so unsigned commits by Ben need his signature before a merge.

### Our commits, in order after his two
a. vm/adminvm: `virt_mode` qubes.property, default "pv", setter forbidden (like `updateable`, `maxmem`); dom0 runs PV
   (`xl list -l 0`: "type": "pv" on R4.3.2; R4.4 checked on the lab). Fixes his PVH check raising AttributeError for
   dom0 (existing test_001_list_attached dom0 subtest fails at his commit, passes after).
b. ext/pci: fix his caches: attach handler appended to a dict; detach handler compared a (device, options) pair with a
   port; no invalidation at shutdown (Marek's #819 review, r3537672500: assign/unassign while halted, restart, stale
   list). Drop a qube's list on domain-shutdown; the first listing after a start or a qubesd restart reads libvirt.
   Publish a list only once complete. Clear both caches on qubes-close like `_cache_get`. Outside changes (virsh, xl)
   unsupported, as ben decided. Options for invalidation: (i) drop on domain-shutdown, lazy refill (chosen: no cost at
   start, matches "recreating the cache on qubesd restart"); (ii) refill eagerly on domain-start (an XMLDesc per start
   even when nobody lists); (iii) also handle device-assign/unassign (not needed: they only change a halted qube, whose
   list is dropped).
c. tests (PCI unit: reuse across listings, attach/detach, shutdown, partial listing; test qube set to HVM because his
   PVH check skips PVH qubes, which can't hold PCI devices).
d-f. block: the one-pass listing (unchanged from PR #1, ben didn't object), its fixture commit and tests.
g. integration tests: block frontend after attach/detach/reattach (as in PR #1); PCI assignment change while halted
   (Marek's scenario, needs QUBES_TEST_PCIDEV).
Block caches stay out: one listing reads each running qube's XML once (no state to invalidate); the reply gives the
measured cost of that pass and offers to restore his block caches the same way if he wants them.

### Benchmark (R4.4, as ben asked)
No bare-metal R4.4 host exists; aws3, aws4 (with EXP-U34's R4.4 image) and e2e1 are unreachable since 02:51 UTC. So:
fresh install of the signed weekly devel ISO (sha256 e74fdfb9..., same as EXP-U34) as nested lab p855 on aws
(KVM, host KSM off, guest RAM not mergeable), updated from rdevel current-testing. 50 QEMU usb-storage devices behind
usb-hubs on the xHCI passed to sys-usb, so each block device has its own USB device. Arms, interleaved: stock
qubes-core-dom0 (main fb2b66d8), ben's two commits only, this PR; RPMs built from the branch with the repository's
spec in a Fedora 41 container. Timed: `qvm-pci ls`, `qvm-block ls`, the Admin API calls behind them, qubesd start;
3 warm-ups, 20 runs, median and min-max; libvirt call counts in-process. Nested, so absolute times differ from bare
metal; the PR says so.

### Texts
PR body (prose_writer pr-body, cut-only round): what and why for the package maintainer, the R4.4 table visible, testing
in the bold spoiler, folds with commands. Reply on the new PR (prose_writer reply): quotes and links ben's two comments
and our PR #1 lines, one answer each, @marmarek on the invalidation decision, the signing question, the block-cache
offer. ben-grande/qubes-core-admin#1 is left alone (he said not to answer there); closing it is the orchestrator's call.
His other request (qubesd start time, `__lt__`) goes to PLAN-QUBESD-STARTUP.md, not this lane.


### Revision after plan round 1 (critic gpt-6.3-astra; answers in COUNCIL/PERF-855-BEN-qubespr/round-1/RESPONSES.md)
Order: our virt_mode property and the HVM test qube first (both pass on main), then Ben's two commits, then ours. PCI
fix: attach, detach and shutdown drop a qube's list instead of editing it. Table inside the Testing spoiler, numbers
labelled nested R4.4. Timing arms: stock, our build of main, this PR; ben-only arm for the integration tests only.
Signing: orchestrator decides (a) push his two rebased commits unsigned, draft PR, reply asks him; or (b) hold and ask
first; the lane recommends (a). Choice: option 1 with those changes.


## Measurements and texts, 17 Dec 17:20-18:30 UTC (Claude Opus 5.5)

Evidence decisions:
- The table uses run44b only: stock, this branch (tree d6eadb98), stock, this branch, interleaved on one boot while the
  host was idle (sar: 3-8% busy). run44's sessions of the earlier revision (tree f549f1bb) are not the shipped code;
  its second session overlapped 84% host load (sar 16:10-16:20 UTC) and its in-process and restart steps ran 4-20 times
  slower than the same package's first session. Both stay in the proof's raw results, labelled.
- The live PCI attach/detach check (pcilive44.sh) is void on R4.4: `qvm-pci attach` is refused ("pci devices cannot be
  attached manually", qubes/devices.py:201), so its attach, detach and reattach steps exit 1 on every arm. Not cited.
- What shows the cache invalidation instead: the integration test test_012_attachments_after_restarts (assign and
  unassign while halted, check after each start) and the qvm-pci ls listings before and after a qubesd restart.
- The PVH check: ben asked for AdminVM.virt_mode so that his check works for dom0; the branch adds the property and
  drops the check, because the default virt_mode follows the current assignments, and after an unassign from a running
  qube (the flow qubesd itself asks for before a detach) the listing would hide a device that is still attached. Shown on
  R4.4 with pvhflow44.sh: Ben's commits alone against this branch. The reply says so under his quote; it does not argue
  and leaves the decision to him.

Texts (options):
1. PR body for the package maintainers (what is slow, what the commits do, the two merge facts), the R4.4 table first in
   the bold Testing spoiler (round-1 decision), decisive lines in plain folds; one reply comment on the new PR that
   quotes each of ben's points with its answer and tags Marek on the invalidation point. Chosen: what ben asked ("link
   and quote our comments there", "Tag Marek on this comment"), and marmarek's split of description and testing.
2. Everything in the PR body: rejected, it mixes the conversation with the description (marmarek, 15 Dec).
3. One comment per point: rejected, five comments at once for one request is noise; ben asked for the reply in one place.
Writer: prose_writer.py (writer gate model) for both; one cut-only round each (council --kind prose and --kind reply).


## Carried-commit decision of 17 Dec 23:53Z: plan, 18 Dec 00:09Z UTC (Claude Opus 5.5)

Problem: ben's rebased "Cache PCI devices" can't be carried under his name, because the rebase's conflict fixes make its
diff differ from his 47888e0f. The orchestrator decided: carry only "Cache libvirt device nodes" (67641c4c = fe4b39ea),
make the PCI commit ours with a line crediting his, keep the tree d6eadb98. Four of our texts say otherwise today.

1. Commit "Cache PCI devices": author and committer faycalbaklouti, tree 67f40f4c unchanged, ben's subject and body
   byte for byte, plus one paragraph in the repository's own form (a4fa1adb: "Based on marmarek's commit 4edb42c1
   under the same name."): his 47888e0f on #855 and the two places of conflict. No Co-authored-by (decision). The
   eight commits after it are re-created with the same trees, messages and authors. No new shape round (decision).
2. Reply: "I resolved one conflict ...", "Otherwise your diffs are unchanged.", "The rebased commits are unsigned." and
   the re-sign question go. Instead: the libvirt commit is unchanged, with ben as author and us as signing committer;
   the PCI commit conflicted with main in two places, so it's ours and credits 47888e0f; one direct question whether
   he wants to be its author again (D0 T4: ask with a question, never an offer).
3. PR body, not named in the decision but now false: "Ben, your two rebased commits have new IDs and need your
   signature." Options: (a) cut that sentence; (b) replace it with the authorship facts; (c) leave it. Choice: (a).
   The body is for the package maintainer (D2.1, marmarek 15 Dec), the reply carries the authorship for ben, and
   (b) would repeat it; (c) posts a false claim.
4. Proof README (our tracker, no council): rows 0002 and 0003, "so they carry no signature", the disclosure line;
   patches regenerated from the new branch; a commit map (old id, new id, tree) because the logs name the old ids.

Review: the body council used its three rounds, and council.py needs an orchestrator grant for a fourth. The decision
asks for one cut-only + reader round on the reply, so that round (PERF-855-BEN-qubespr-reply round 2) takes the three
texts this decision changes as three artifacts: the reply, the new commit message and the body with the cut. A cut
of ben's subject or body is never applied: they are his words. If the orchestrator wants the body reviewed in a granted
round 4 of PERF-855-BEN-qubespr-body instead, the inputs are the same files.
