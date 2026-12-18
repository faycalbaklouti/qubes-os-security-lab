# PERF-QUBESD-START-MORE-20261218: summary

Answers ben-grande on QubesOS/qubes-core-admin#1046 (18 Dec 10:14 UTC,
https://github.com/QubesOS/qubes-core-admin/pull/1046#issuecomment-7837353740): find other cases that slow down the
qubesd start, also cheap methods called many times, and send them as separate PRs. The orchestrator's resume note
added ben's two wanted items from #855 (10:19 UTC): read the entry points once, and a sort key for vms() with tests that
pin the order. Maintainer priority. Lane ran 10:23-13:17 UTC on Claude Opus 5.5.

## Duplicate check (logs/dup-check.log)

Anonymous GitHub searches (all states, PRs and issues) in qubes-core-admin, qubes-core-admin-client and qubes-issues for
qubesd startup and start time, entry points, the sorted collection, connected_vms and netvm loops, and the load of
qubes.xml, at 10:33 UTC and again at 12:17 UTC, plus submissions.md and the queue dirs. Found: our #1046 (lookups by
name) and #1047 (device caches), ben's #855 (closed, superseded by #1047), #859 and #921, and #165 (qubesuser, 2017,
open, "Changes to speed up qvm-ls", which touched the property descriptor; its files and commits are in the log). None
of them covers reading entry points once, a sort key for the collection or the netvm loop walk: no duplicate.

## Result

Three fixes kept, each on its own branch off main fb2b66d8, each with a plan round, clean shape review, three-arm unit
evidence, the full unit suite, lint, installed-package restarts on R4.4 and import-and-load runs on R4.3 and R4.4:

| fix | branch, head, tree | R4.4 restart, 316 qubes (50 per arm) | R4.3 import+load, 316 / 116 / 16 qubes |
|---|---|---|---|
| Read each entry point group once | entry-points-once af882cdb, tree af23c83d | 2901 -> 2874 ms (within noise) | 2405 -> 2311 / 612 -> 516 / 308 -> 214 ms (base: release4.3 + b02b513c) |
| Sort qubes by a key instead of comparisons | domains-sort-key 94482949, tree cd15dcee | 2901 -> 2508 ms; on top of #1046 2414 -> 2295 ms | 4600 -> 3767 / 1394 -> 1289 / 398 -> 400 ms |
| Check for netvm loops by walking up the netvm chain | netvm-loop-walk c1ae1db1, tree 2b2ce247 | 2901 -> 2617 ms | 4600 -> 3885 / 1394 -> 1305 / 398 -> 399 ms |

R4.4 import+load (lab, same method as R4.3, 50 per arm), 316 / 116 / 16 qubes, ms: main 1136 / 456 / 322; entry points 1028 / 355 / 226; sort key 831 / 411 / 324; netvm 857 / 415 / 324; #1046 749 / 397 / 321; #1046 + sort key 678 / 386 / 326.

Threshold used to keep a fix: a median saving of at least 50 ms on the qubesd start (restart until the Admin API
answers) or on its import-and-load path, with 316 qubes, in interleaved A/B runs (50 per arm), no slowdown at 16
qubes, a small diff and no behaviour change beyond the one each PR states.

## Profile (R4.4 lab, 316 qubes, one qubesd start under cProfile; results/lab/tables-*.md)

This first profile is from a start at 10:48 UTC, right after the 300 qubes were added; it counts more calls than the
profiled start that checks.sh makes for every arm (main: 4,094 sorts and 1,189,755 QubesVM.__lt__ calls). The PR texts
and proof pages use only the checks.sh counts (counts.txt), which were all taken the same way.

Top cumulative on main (profiled 9.8 s, of which 2.5 s epoll wait): load 6.05 s; VMCollection.vms 3.63 s (4,738
sorts); QubesVM.__lt__ 1,392,615 calls; qubes.property.__get__ 3,684,080 calls (3.45 s); __getitem__ 2.80 s;
get_default 205,882 calls; block domain-load 1.69 s (#1047's scope); netvm loop check 1.34 s (get_vms_connected_to 306
calls, connected_vms 916); guivm loop check 0.79 s and audio 0.52 s (both from app.domains["dom0"] lookups that #1046
removes); entry points 20 reads, 0.37 s; LVM revisions 0.15 s; imports 0.54 s.
With #1046 (profiled 7.9 s): block 1.72 s; netvm loop check 1.44 s; vms 1.10 s (1,242 sorts); entry points 0.36 s;
qubes.property.__get__ 1,681,951 calls.
Cheap but called many times (main): isinstance 6.8M, getattr 4.2M, qubes.property.__get__ 3.7M (0.33 us each),
__lt__ 2.8M (0.55 us), str.startswith 680k (637k of them from LVM revisions), get_default 206k, the netvm default
lambda 187k, uuid __eq__ 148k, is_running 101k and libvirt_domain 104k (block extension).

## Dropped candidates (tracker note)

The publishable form is tracker-note-dropped-candidates.md in the lane folder (style-check --kind issue: 0 failures,
0 warnings). The table below is the lane's own record of the same candidates.


| candidate | numbers | why dropped |
|---|---|---|
| Cached sorted tuple in VMCollection (dropped on add/delete) | prototype load 316 qubes: 1519 -> 1339 ms on top of #1046 (the key: 1444 ms) | new state; tests write app.domains._dict directly; my first prototype dropped the tuple before add() ran its own in checks and loaded different netvms; ben called dropping sorted() "a bit risky" already |
| LVM ThinVolume.revisions scans every LV for each volume without its own LV | 1,863 calls, 637k startswith, 0.15 s profiled at 316 qubes (about 50 ms real), mostly in the save on stop and stop_storage | below the threshold; lvm.py-only |
| add() checks qid and name with __contains__ (a tuple per qube, twice per added qube) | 634 calls, 100k tuple builds, 0.54 s profiled on main, 0.30 s with #1046 | touches the lookups #1046 changes; a follow-up once #1046 is merged (not measured as a change) |
| qubes.property.__get__ raises and catches AttributeError for every default | 3.7M calls on main, 1.7M with #1046 | most calls come from the sorts and the netvm check fixed here; a change to the core descriptor is a micro-optimisation (C3.4); #165 (2017, open, stale) touched the same code |
| internal.GetSystemInfo rebuilds the system info of all qubes | 3 rebuilds right after start, 0.53 s profiled on main | a runtime cost after start, not on the start path; not studied further |
| Qubes.__init__ traceback.extract_stack() for a debug log; _migrate_global_properties XPath per qube | 1-5 ms and about 6 ms | below the threshold |
| Block extension domain-load (get_device_attachments) | 1.69 s profiled | #1047's scope, not touched |

Follow-up for the maintainers, not a PR from this lane: release4.3 doesn't have b02b513c ("Cache pure function to get
entry points"). On R4.3 bare metal one load of 316 qubes reads entry points 331 times and takes 4600 ms; with b02b513c
cherry-picked 18 reads and 2405 ms (116 qubes: 1394 -> 612 ms). The entry point PR's testing section states it.

## ben's two items from #855

- One-time entry point scan: done as "Read each entry point group once". 20 reads per start become 4 (one per group);
  about 0.1 s per start at every size in the import-and-load runs on both releases. The nested restart A/B shows -27 ms
  (within that lab's noise: round medians differ by -42 to +121 ms); the PR text says so. Behaviour change stated in
  the PR: entry points are read once per qubesd process. Every Qubes package that adds one also adds a qubesd extension,
  which already needs a restart, and updating qubes-core-dom0 restarts qubesd (spec evidence in the plan answers).
- Sort key for vms() with tests that pin the order: done as "Sort qubes by a key instead of comparisons". Callers that
  depend on the order were listed first (admin.vm.List, qubes.xml written on save, load stages 4 and 5, backup's
  default list, the system info for qrexec policy). The order is guaranteed by tests: test_005_vms (collection, qubes
  added out of name order) and test_002_vm_list_filter (admin.vm.List through a policy filter with an excluded qube in
  between and a qube named before dom0), both passing on main and with the change; test_120 and test_003 for a
  RemoteVM named before dom0, whose order changes (dom0 now first). admin.vm.List no longer sorts again.

## Models per step (this lane's transcript: all assistant messages claude-opus-5-5 via anthropic)

| step | model |
|---|---|
| profile, duplicate check, prototypes, measurements, plans | Claude Opus 5.5 (anthropic/claude-opus-5-5) |
| plan reviews (council round 1, three items) | GPT 6.3 Astra (openai/gpt-6.3-astra) |
| code, tests, commit messages (all three branches) | Claude Opus 5.5 |
| shape reviews (entry points round 2; sort key rounds 2-3; netvm rounds 2-3) | GPT 6.3 Astra |
| RPM builds, lab and bare-metal benchmarks, unit tests, lint, proof READMEs | Claude Opus 5.5 |
| PR texts | Claude Opus 5.5 (prose_writer.py, clean context, WRITER-OUT model=claude-opus-5-5). The first run drafted from incomplete fact sheets (a truncated fold, R4.3 "packages installed", no method); the fact sheets were completed and the second run is the one used. Edits after the prose round by Claude Opus 5.5 |
| cut and reader of the PR texts | GPT 6.3 Astra (council prose round 1 for each text, cut-only + reader, RESULT: clean) |
No Gemini model took part and no refusal fallback answered: this lane's transcript has 1527 assistant messages and its
first start (attempt-1, 10:23-10:27 UTC) 57 more, all anthropic/claude-opus-5-5, and every council SUMMARY.md names openai/gpt-6.3-astra as the critic that answered.

## style-check (checks/), every WARN answered
- Commit messages (8): 0 failures, 0 warnings.
- Shape: entry points 0 failures, WARN size 61 (12 call sites, one call shorter each), WARN same-stmt (the 8 device
  generators exist on main, one per API method), WARN old-tests (the substitute helper patches the cached reader);
  sort key 0 failures, WARN size 31 (the order written once instead of three __lt__ methods; most lines deletions),
  WARN old-tests 11 (test_002 and test_005 now assert the order; six mocks give sort_key); netvm 0 warnings.
- Proof READMEs (--kind issue): 0 failures each; WARN S11 and S6 on the one-sentence disclosure (the required form,
  as on earlier proof pages); sort key also WARN W11 on three sentences that must name the classes they describe.
- PR bodies with their titles (--kind pr-body): 0 failures each; one WARN S6 on the one-sentence disclosure, in the
  comma form that #1046's body uses. The T1, T6, lead and S6 warnings of the first check were fixed in the text.
- Shape checks run with the final bodies (--body): same results as above; the netvm lead WARN went with the text fix.


## Hosts and labs

- R4.4: private nested lab on the lab host, an overlay on the kept p855 image (base not written, its mtime still 17 Dec),
  Qubes OS 4.4 devel weekly ISO of 6 Dec plus current-testing, 8 vCPUs, 16 GiB, KSM off on the host and in dom0, dom0
  boot_id 7f361de6. Booted 10:36 UTC, stopped and removed 12:50 UTC (qemu stopped, /srv/e2e/pqm and the note on p855
  removed).
- R4.3 bare metal: amd1bm (AMD Ryzen 7 9700X, Qubes OS 4.3.2, Xen 4.19.6, KSM off), the quietest choice: perf3bm was
  under /root/e2e/LOCK for another lane and perf2bm ran GUI batches. Our runs were read-only (code on PYTHONPATH, no
  package swap, no lock taken, nothing in SWAP.log). REV-1045-BEN-20261218 swapped qubes-core-dom0 packages there during
  the run; one of 750 runs printed no result during a swap and is left out (bm-ab.log records the load and the running
  qubes at start and end). /root/e2e/PERF-QUBESD-START-MORE-20261218 removed at 12:52 UTC after its results were copied
  (sha256 checked).

## The three PRs together

All pairs of the three branches and #1046 (head f191e17f) merge without conflicts (git merge-tree). On the three-way
merge the touched test modules (api_admin, app, __init__, init, vm/mix/net) fail the same 38 tests as on main in the CI
container, and the new tests pass (logs/combined.log).

## Queued (JUDGE-QUEUE/items, "priority": "maintainer", kind new-pr, target QubesOS/qubes-core-admin, base main fb2b66d8)

| item | title | branch, head, tree | proof-for-publish folder |
|---|---|---|---|
| PERF-QUBESD-START-MORE-entrypoints | Read each entry point group once [perf:low] | entry-points-once af882cdb, af23c83d | QubesOS__qubes-core-admin__entry-points-once |
| PERF-QUBESD-START-MORE-sortkey | Sort qubes by a key instead of comparisons [perf:low] | domains-sort-key 94482949, cd15dcee | QubesOS__qubes-core-admin__domains-sort-key |
| PERF-QUBESD-START-MORE-netvmloop | Check for netvm loops by walking up the netvm chain [perf:low] | netvm-loop-walk c1ae1db1, 2b2ce247 | QubesOS__qubes-core-admin__netvm-loop-walk |

Each item lists its bundle, body.final.md and title.txt (sha256 checked on the lab host before queuing), the PLAN.md,
the council records (plan, shape, prose), FACTS.md, PRIORITY-QUESTION.md (proposal perf:low) and the style-check
outputs. The proof folders for the judge to publish are under proof-for-publish/ in the lane folder on the lab host
(433 files, none matched by the tracker's .gitignore, no host names, IPs or instance IDs; binary .prof files left out,
their text tables kept). Each body has PROOF_URL once. Upstream main was still fb2b66d8 at 13:11 UTC.

## Cleanup

- Lab overlay /srv/e2e/pqm and its VM: removed (12:50 UTC). Bare-metal folder on amd1bm: removed (12:52 UTC).
- Scratch clones, worktrees, RPMs and tmp under /srv/lanes/PERF-QUBESD-START-MORE-20261218: removed at the end (see
  the last lines of NOTES.md).


## Hold fix 1 (18 Dec, 13:28-13:41 UTC, Claude Opus 5.5)

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council 13:31 UTC (qubes-code-quality not needed: no code changed).

The pre-judges held entrypoints and sortkey because their folds showed summarize2.py tables inside ```text fences, the form
ben-grande flagged on #1046 (10:14 UTC). Sortkey was also held for the test_120 clause that no other family had reviewed
after its prose round 1. netvmloop had already been posted as QubesOS/qubes-core-admin#1049 (13:28 UTC) with the same form.

| item | change | prose round | style-check | body sha256 |
|---|---|---|---|---|
| PERF-QUBESD-START-MORE-entrypoints (updated in place) | 3 tables to Markdown; 7 cuts taken, 4 rejected | entrypoints-pr-body round 2, clean | 0 FAIL, 1 WARN | 269a2755 |
| PERF-QUBESD-START-MORE-sortkey (updated in place) | 1 table to Markdown; 8 cuts taken, 2 rejected; test_120 clause reviewed | sortkey-pr-body round 2, clean | 0 FAIL, 1 WARN | 3e7561a8 |
| PERF-QUBESD-START-MORE-netvmloop-tables (new, pr-body-edit of #1049) | 1 table to Markdown; one sentence that mixed a restart and a load number reworded; all cuts rejected (posted text) | netvmloop-pr-body round 2, clean | 0 FAIL, 1 WARN | f61c6b73 |

Plan: plans/PLAN-holdfix.md, plan round COUNCIL/PERF-QUBESD-START-MORE-holdfix/round-1 (gpt-6.3-astra, 3 blocking points,
all accepted: the #1049 sentence, a check with GitHub's own renderer, a live freshness check of #1049). Each body was
rendered with GitHub's POST /markdown (gfm). Every converted block is a table with the same columns and cells as its
source, and the cProfile, pytest and loop-log blocks stay code (pr/*/body.*.rendered.html). #1049 at about 13:36 UTC: live
body sha256 c105c3bd as posted, 0 comments, not edited. The item tells the executor to check that again before the edit.
Code, bundles, trees, titles and proofs are unchanged. #1046's body is REV-1046-BEN-20261218's and was not touched; it
probably needs the same table fix.

WARN answered: S6 on each body is the one-sentence disclosure, whose form is set by the rule.

Models for this step: Claude Opus 5.5 wrote the table changes, the reworded sentence, the plan and the answers (all
assistant messages of this session claude-opus-5-5); GPT 6.3 Astra reviewed the plan and ran the cut and reader rounds.
