# SUMMARY: PERF-855-BEN (ben-grande's requests on QubesOS/qubes-core-admin#855, 16 Dec 2026)

## Resume, 21:55-22:55 UTC: ben asked at 21:53 UTC "Link the PR here once it is done."

Done: our six commits now sit on ben's original head e9da89d7 (his four commits unchanged, same ids and signatures),
tested on that exact tree, shape round ship, the PR body and the link comment through their cut-only councils, both
queued with `"priority": "maintainer"`.

### Queue items (JUDGE-QUEUE/items/)
- `PERF-855-BEN-benpr`: kind new-pr, target `ben-grande/qubes-core-admin`, base `cache-devices-xml` (e9da89d7), branch
  `cache-devices-xml-one-pass` from faycalbaklouti/qubes-core-admin, not a draft (ben asked for the link once it is
  done). Title `Replace the device caches with one lookup per listing [perf:low]`, body `pr-ben/body.final.md` (sha256
  e06c45bb...), bundle `perf855-ben.bundle` (sha256 68861a70...; requires e9da89d7; holds e9da89d7..3ce3f478, only our
  six commits), head 3ce3f4786b29c72d7059629cf129f593ee0ffab3, tree 046b8a6630c1444e03b003fa4271c8e2be0a7a54, PROOF_URL
  = proof-for-publish/QubesOS__qubes-core-admin__855-ben-branch. The six commits are unsigned and ours (author and
  committer faycalbaklouti); ben's commits are not in the bundle. If the user's pause on new submissions applies, this
  answers a maintainer's explicit request; the orchestrator decides.
- `PERF-855-BEN-link-855`: kind comment on QubesOS/qubes-core-admin#855, `"depends_on": ["PERF-855-BEN-benpr"]`,
  `"fill_links": {"PERF855_PR_URL": "PERF-855-BEN-benpr"}`, text `comment-ben/comment.final.md` (sha256 6e7d90a7...):
  "PERF855_PR_URL targets your `cache-devices-xml` branch, so the diff shows only my six commits. I can open it against
  main if you prefer." plus the disclosure.
- Superseded: `PERF-855-BEN-draft-pr` (ben's commits rebased on main under new ids; held 21:20 UTC, archived by the
  orchestrator at 21:54 UTC). Its files are in no planned list; the lane's copy moved to `queue/superseded/`.
- Duplicate check: no PRs at all on ben-grande/qubes-core-admin (anonymous API), no branch `cache-devices-xml*` in our
  fork (git ls-remote), nothing in submissions.md or the queue dirs for his fork.

### Branch (tmp/wt-ben-head on aws2; patches in the proof folder)
ab2a3908 ext/block: drop the attachment caches and blockStats probe; 3aef0bc2 ext/pci: drop the lifetime device caches;
e4ecb9e8 tests: block device fixtures with libvirt online and any port; 6475c9bb ext/block: look attachments up once per
device listing; 9391113c tests: cover the attachment lookup of listed devices; 3ce3f478 tests: check the frontend a listed
block device reports. Against his branch: block.py +52 -86, pci.py +16 -61, tests +137 -5; against his base: block.py
+40 -33, pci.py +15 -18. What changed from the main-based commits, all in our commits only:
- conflict resolutions keep his base code (his base is main 747cff1d of 14 Sep, 274 commits behind main): after commit 1
  block.py equals his base; after commit 2 pci.py equals his base plus his node XML memo, with the same hunks as on main;
- the PCI unit test uses his base's `listAllDevices()`/`listCaps()` mocks (his base predates `listDevices("pci")`);
- the block test helpers use `.format()` instead of f-strings (the file has none on his base or on main; with them black
  26.12 adds a trailing comma to an untouched signature);
- commit 2's message said "a listing reads each node device XML once instead of twice (23 reads for 23 devices here)",
  true only on main; now "a listed device reads its node device XML once instead of twice";
- commit 1's message no longer says the next commit handles the block reads (the shape critic's point).
The added code lines of the fix commit are identical to the main-based version, so the benchmark was not run again
(the brief: only if code changed beyond the rebase); the PR says the timings are those of the same commits on main.

### Tests on this tree
- Unit, CI container (Fedora 45, Python 3.15.2), the whole suite as the base's run-tests runs it
  (`python3 -m qubes.tests.run`; pytest collects nothing from `qubes/tests` on this base): his head 1044 tests, 25
  failures, 77 errors; ours 1046 tests, 19 failures, 77 errors. Only difference: test_020, 022, 040, 042, 047, 048 of
  devices_block fail on his head (find_unused_frontend returns None or xvdd through the blockStats probe) and pass here;
  nothing fails only here.
- Device modules (pytest on the files) at each commit: his head 6 failed / 56 passed, then 62, 62, 62, 62, 64, 64.
- New tests, three arms: test_014 and test_004 fail on his base, on his head and with commits 2 and 4 reverted, pass on
  ours; test_014 also fails before commit 4.
- black clean on the five touched files (his head too), pylint 10.00/10 on block.py and pci.py (his head 9.97, his long
  TODO lines), mypy the same 3 errors on both heads.
- Integration, perf3bm (bare-metal Qubes OS 4.3.2, qubes-core-dom0 4.3.53-1, libvirt 10.5.0, Xen 4.19.6, KSM off,
  boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd), qubesd stopped, the arm's source tree on PYTHONPATH (no package swap;
  templates/ and setup.py of his base are identical to 4.3.53's), `qubes.tests.integ.devices_block/TC_10_Attach_fedora-44-xfce/test_000_attach_reattach`
  with our assertions in all arms: his base OK 20.6 s; his head FAIL (detach `DeviceNotAssigned: 'block device loop0
  not attached to test-inst-front'`, reattach `DeviceAlreadyAttached`); ours OK 20.1 s.
- Logs: results/ben-branch/ and logs/unit-ben/ on aws2, copied into the proof folder.

### Councils (/srv/lanes/council/, copies in COUNCIL/ on the lab host)
- PERF-855-BEN-benpr round 1 (shape, tree 046b8a66): GPT 6.3 Astra, ship, 0 blocking; 8 non-blocking points: 7 no
  change with reasons, 1 taken (commit 1's message; tree unchanged); RESPONSES.md and TREE.reviewed written.
- PERF-855-BEN-benpr-body rounds 1-3 (prose, cut-only + reader): clean each time; final body = round-3 cut text byte for
  byte. Author changes between rounds: r1->r2 "still" -> "now" (the cut had said ben's memo already held only the XML
  string) and three stray spaces; r2->r3 the disclosure gained "and edited this text" for Claude Opus 5.5.
- PERF-855-BEN-link-comment round 1 (reply, cut-only + reader): clean; final comment = cut text byte for byte.
- Earlier rounds of this change (plan, patch, shape on the main-based tree): PERF-855-BEN rounds 1-3.
- PLAN.md gained the section "Resume, 16 Dec 21:54 UTC: where the PR goes" (three options, the chosen one, evidence).

### style-check (checks/style-benpr.txt), every WARN answered
- PR body with title (--kind pr-body): 0 FAIL, 4 WARN, all on the disclosure sentence (S6 long sentence, three
  semicolons): one sentence by rule.
- Branch (--kind shape --base e9da89d7): 0 FAIL; WARN size 215 changed non-test lines: most of the diff removes ben's
  caches (his four commits add +127 -44 non-test lines to his base), and against his base the branch changes 106; WARN
  old-tests 5 lines: `get_qdb()` gained a port parameter (its signature and its four keys).
- Commit messages (--kind commit-msg): 0 FAIL each; WARN prefix `ext/block:` (two commits) and `ext/pci:`: Marek's own
  prefixes (12 of his commits in main's history use them; the repository guide lists `ext/block:`).
- Link comment (--kind comment): 0 FAIL, 0 WARN.
- Proof README (--kind issue): 0 FAIL, 11 WARN: 8 W11 identifier density (a proof page names the branch, tests,
  functions and files a reviewer looks up), 3 on the one-sentence disclosure line (S11 for the model ids, S6 twice).

### Proof folder for publishing
`proof-for-publish/QubesOS__qubes-core-admin__855-ben-branch/` (README by Claude Opus 5.5; results/integration,
results/unit, patches 0001-0006, method scripts, review/ with the shape round). `git check-ignore` on the tracker: no
file ignored. Scrubbed: the lab host name in the test runner's output. The README carries a correction of the benchmark
page: its lint line reads as if black passed on the whole main-based branch, but black wants to reformat
`qubes/tests/devices_block.py` there.

### Models, per step (from the transcripts)
- This session (out.jsonl: 519 of 519 assistant messages claude-opus-5-5; no refusal fallback): reading the state, the
  rebase onto ben's head and the conflict resolutions, the test and message changes, the unit and integration runs, the
  facts sheets, the edits of the PR body before its cut rounds, the proof README, the queue items, this summary: Claude
  Opus 5.5 (anthropic/claude-opus-5-5).
- PR body: Claude Fable 5.1 (prose_writer.py, WRITER-OUT model=claude-fable-5-1), edited by Claude Opus 5.5, cut by GPT
  6.3 Astra. Link comment: Claude Fable 5.1 (prose_writer.py), cut by GPT 6.3 Astra.
- Shape review of this tree, prose and reply cuts and readers: GPT 6.3 Astra (openai/gpt-6.3-astra).
- Earlier in this lane (the six commits, the measurements, the benchmark page, the first comment): Claude Fable 5.1.
- No Gemini model took part.

### Host state
- perf3bm: no package swap; three integration arms under /root/e2e/LOCK (flock), logged in SWAP.log; qubesd stopped and
  started for each; test qubes, the throwaway net qube e2e-p855-net and the test-only qubes-class-test.xml removed;
  source trees removed; `rpm -V qubes-core-dom0` shows only the pre-existing `/var/run/qubes` mode; LOCK free.
- aws2: scratch worktrees removed; tmp/wt-ben-head keeps the branch for a revision.

### Follow-ups, not submitted
- The main-based branch perf855 (0702f8f2, on the benchmark page) fails black on `qubes/tests/devices_block.py`; if ben
  wants the PR against main, apply the `.format()` change there first and re-run its shape round.
- Four per-test `offline_mode` settings in devices_block tests become redundant with the fixture default (shape critic,
  non-blocking; left alone as pre-existing lines).
- Earlier follow-ups below still stand.

## Earlier in this lane (18:37-21:03 UTC, Claude Fable 5.1)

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


## Hold fix of PERF-855-BEN-benpr, 16 Dec 23:04-23:17 UTC (Claude Opus 5.5)

The pre-judge held the new-pr item (automatic round 1) for three text fixes. All three are done, and the item file was
updated in place (/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/PERF-855-BEN-benpr.json).

- Commit subject: e4ecb9e8 is now ebb0c098 "tests: adapt block fixtures for online libvirt and any port" (59
  characters; the plan critic asked for an imperative subject). Commits 4-6 were replayed (f50d7901, 617c0152, head
  431b1da6a4c23391a2cdb525daba8d471951348d), and commits 1-2 keep their ids. Every commit tree equals the old one, and the head tree is
  still 046b8a6630c1444e03b003fa4271c8e2be0a7a54, so the shape review (ship) still applies. The bundle is verified:
  it holds only our six commits and requires only ben's e9da89d7 (sha256 d2dba8ca...).
- Version wording: the body now says "on a bare-metal Qubes OS 4.3.2 dom0 with qubes-core-dom0 4.3.53". The proof page
  already named both correctly, the logs record the installed package verbatim, and FACTS.md is corrected too.
- Disclosure: "GPT 6.3 Astra reviewed the plan, the patch and both trees, and reviewed and cut this text". It also says
  "three commit messages" now, since the reword makes it three.
- Beyond the hold: plan rounds 1 and 2 (gpt-6.3-astra) blocked on the PR standard. The benchmark counts sat in the
  visible text, and the trace folds had output without the command that produced it. Both are fixed: the counts are in
  the bold spoiler with their unit, each fold starts with its command, and the arms are labelled. The fold now also
  shows ben's base passing the integration run and the two new tests passing on this tree. Because the body changed
  beyond the judge's words, round 3 was a prose round (cut-only + reader) on the final title and body, and it came back
  clean. The final title is the cut: "Replace device caches with one lookup per listing [perf:low]". The final body is
  the cut with three cut changes put back: a broken Markdown link to the benchmark page, a W12 double possessive and
  a semicolon. Body sha256 bf094e44645c6f6e59c1ae0e55ee375d057a46774b8b61a35c40b989969f32a0.
- Proof page: the table row of 0003 and patches/ are regenerated from the new commits. The page names the reword next
  to the run logs, which keep the old subject. The body's link is back to PROOF_URL, and the item's "proof" is the
  folder path, so the publisher republishes the page and fills the new permalink. File names pass the tracker's
  check-ignore. The old body, title, bundle and README are in holdfix/prev/.
- Style checks (checks/style-benpr-holdfix.txt), all 0 FAIL. The six commit messages have no warnings. The pr-body has
  4 S6 warnings, all on the one-sentence disclosure, which the format requires as one sentence. The shape has 2
  warnings (size and old-tests, answered before). The proof README has 11 warnings: W11 on lines that name the tests,
  modules and commits a reviewer looks for, and S6/S11 on the disclosure sentence.
- Not changed: the link comment PERF-855-BEN-link-855 still links the proof page's earlier permalink (1c477ae5). That
  page still exists, but it shows the old subject of 0003. The orchestrator may point the comment at the new permalink
  once it is published.

Models in this step: Claude Opus 5.5 (anthropic/claude-opus-5-5) did the reword, the body edits, the proof refresh,
the bundle and the item. GPT 6.3 Astra (openai/gpt-6.3-astra) did plan rounds 1-2 and prose round 3 (cut and reader).
No Gemini model took part.
