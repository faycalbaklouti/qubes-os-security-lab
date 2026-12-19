# SUMMARY: REV-1047-BEN-R3-20261219 (ben-grande's three comments on QubesOS/qubes-core-admin#1047, 19 Dec 2026)

skills loaded: qubes-code-quality (with references/repos/qubes-core-admin.md), qubes-description-quality,
qubes-submission-council 2026-12-19T05:20Z (clear-human-communication rules via AGENTS.md).

All three of ben's asks are done in one revision. The four PCI commits are one, with ben as co-author. The block
commit closes qubes-issues#10569 and #9902. The body has a creating-cache/with-cache table at 8, 10, 20 and 30
running qubes. One top-level comment answers all three. Both items are queued with "priority": "maintainer". The PR
stays a draft.

## State check
- Anonymous API, 07:0x UTC: PR head b66215b5, draft, open, updated 05:05:45Z. ben's comments 7861139845 (04:53),
  7861228313 (05:00) and 7861293219 (05:05) are the newest activity besides codecov. The last review is ours
  (04:45). Upstream main is still fb2b66d8.
- JUDGE-QUEUE: every earlier #1047 item (REV-1047-BEN-*, REV-1047-BEN-R2-*, PERF-855-BEN-qubespr-reply) is in done/.
  Nothing else answers these comments, so this is no duplicate.

## Squash and its check
- 12 commits became 9. The four PCI commits (03698a4e Ben's "Cache libvirt device nodes", 9e330004, 36276600,
  9065e9fa) are f6f6f37b "ext/pci: cache PCI devices and their attachments". Its tree equals 9065e9fa's tree. It is
  authored by faycalbaklouti, with `Co-authored-by: Ben Grande <ben@invisiblethingslab.com>` (his identity on
  03698a4e). The body covers the caches, keeping them in step with qubes (attach, detach, shutdown, complete lists,
  qubes-close), keeping only the node XML, why the PVH skip is gone, the virsh/xl limit, and the credit to #855.
  The subject came from plan round 1 (it was "ext/pci: cache the PCI device lists").
- `git range-diff main pr device-listing-caches`: 7 commits "=", the block commit differs only in its message, and
  the four PCI commits are one. The final tree is 2cd6633452328da91302d525adca556e6f17c4a5, byte for byte the PR
  head's tree. Head 2869524c6545c35c2402c21570511fac1cff428a.
- Bundle bundle/qubes-core-admin-1047-squash.bundle (sha256 885d6984...). It carries ref
  refs/heads/device-listing-caches and requires fb2b66d8. It verified and fetched in the lab host's upstream clone
  with the same head and tree.
- Unit tests (devices_block, devices_pci, vm/adminvm) in the CI container pass at every commit: main 101 passed, the
  squashed commit 103 passed, the head 107 passed (checks/unit/modules-per-commit.log). The old "four PCI tests fail
  at Cache PCI devices" state no longer exists, so its note left the body.
- Shape: the tree is the one REV-1047-BEN-R2-shape round 1 passed (ship). REV-1047-BEN-R3-shape round 1 (series
  layout and messages, GPT 6.3 Astra) said ship, clean. Round 2 on the final patches, after the subject change, also
  said ship, clean.

## Fixes lines: which commit and why
Both lines are on 3d51876c "ext/block: look attachments up once per device listing", after its `For:` line, in the
repository's form (`Fixes QubesOS/qubes-issues#N`, which the builder's notifier counts).
- #10569 (qubesd slow to query and manage USB devices with many USB hubs): ben's own diagnosis there (28 May) names
  admin.vm.device.block.Available "the slow horse". On main, each USB storage device's block listing scans every
  running qube's domain XML, and this commit removes that. The PCI caches play no part in USB listing.
- #9902 (attaching a USB device freezes the Qube Manager and devices widget): the same block code runs when the
  block devices of sys-usb change. The commit's event-cache callers take the frontend from the listing instead of a
  second pass. ben's 10 Sep comment there lists #855 among the remaining PRs, and #1047 continues it.
- Caveat, told to ben in the reply with a direct question: in the attach check below, the longest concurrent
  `qvm-ls` call stayed about 3.2 s on both builds.

## Measurements (R4.4 nested lab, my overlay of the kept p855 image, boot edf77b60, host KSM off)
Setup: Qubes OS 4.4.1 Rdevel, booted with 24 GiB (was 16) so it could hold 30 running qubes. 50 USB storage devices
are in sys-usb, `qvm-pci ls` shows 22 lines, 38 qubes are defined (16 before), and the extra running qubes are
standalone HVM qubes without an OS (128 MiB, no net qube, no GUI qube). Main is the fb2b66d8 RPM PERF-855-BEN built;
this branch is built from bb80effd, tree 2cd66334. Arms alternate main, PR, main, PR at each level. Per arm and level:
20 first listings after 20 restarts per command, 2 starts x 20 later listings, 42 restarts.

| Running | Listing | main creating | main with | PR creating | PR with |
|---|---|---|---|---|---|
| 8 | block | 1961 | 1940 | 370 | 347 |
| 8 | pci | 1014 | 991 | 838 | 772 |
| 10 | block | 2103 | 2047 | 365 | 349 |
| 10 | pci | 997 | 968 | 814 | 754 |
| 20 | block | 3700 | 3641 | 521 | 492 |
| 20 | pci | 1130 | 1106 | 910 | 813 |
| 30 | block | 7581 | 7724 | 886 | 944 |
| 30 | pci | 1415 | 1400 | 1013 | 880 |

Restart (ms, main / PR): 8: 1025 / 724, 10: 1044 / 706, 20: 1430 / 809, 30: 2263 / 963. Every listing's output
matches between the arms. Attach check at 30 running qubes: attach 2558 vs 745 ms, detach 4200 vs 2647 ms. The
longest concurrent `qvm-ls` call was 165 / 146 ms when idle and 3335 / 3209 ms during attach and detach.
- Main finding: only PCI has a cache, and creating it costs 60-130 ms. The big effect is the number of running qubes
  on block listings.
- The old table's "this PR" column was warm (bench44.py ran one untimed listing and 3 warm-ups). It is kept unchanged
  and not renamed, because plan round 2 showed that mixing runs would mislead. Main's block listing at the same
  8-running scene is 1940 ms now against 1326 ms on 17 Dec, on a busier host with 38 defined qubes. So the new
  columns sit in a same-run table beside it. This departs from the brief's "extend it", for that reason.
- Attempt 1 stopped at 17 of 20 running qubes: qmemman had given memory to the 4000 MiB-maxmem frontends and
  sys-firewall. Those five got maxmem 1000 and every level was rerun. Attempt 1 is kept in the proof as not counted.
- The attach check hit a guest-kernel bug twice on main's build: `kernel BUG at drivers/block/xen-blkfront.c:1904!`
  (negotiate_mq) in the frontend qube after longer attach/detach series. The counted runs use 3 cycles per freshly
  started qube. `qvm-usb ls` listed no devices in this boot, so `qvm-usb attach` was not tested.
- One SWAP.log line from my manual restore at 07:02:40Z is garbled by shell quoting. `rpm -q` printed the stock 1.99
  package right then, and the run ended with the stock package and `rpm -V` showing only /var/run/qubes.

## Texts and checks
- Body (pr/body.final.md, sha256 5110343c...): ben's table and all other unchanged parts are word for word. Changed:
  the caching paragraph and list (no "Our changes" split, no intermediate-failure note, the limit in one sentence),
  in the spoiler a same-run table, a restart table, notes and the attach paragraph, the unit fold's per-commit lines,
  and the trailer with both Fixes lines and the new disclosure. One PROOF_URL.
- Reply (pr/reply.final.md, sha256 d6ef9661...): one top-level comment that answers the squash, the table, the
  running qubes and the Fixes lines, with the #9902 caveat and a question.
- style-check: commit messages 0 FAIL. Squash: 1 WARN, prefix `ext/pci:`, which ben reviewed on our commits and
  which has 5 subjects on main. Block: 1 WARN, prefix `ext/block:`, used on main. Shape: 0 FAIL, 3 WARN (size,
  old-tests, private), from the unchanged code and answered on 17-18 Dec. Body: 0 FAIL, 11 WARN. The lead, T1 and the
  line-1 W12 are the unchanged first paragraph ben has read. The line-3 W12 is the cut round's wording, kept so the
  text stays the reviewed bytes. The 7 S6 warnings are the fixed-form disclosure sentence. Reply: 0 FAIL, 0 WARN.
  Proof README: 0 FAIL, 3 WARN, all the disclosure sentence.
- Councils (critic GPT 6.3 Astra in every round): plan r1 blocking 6, r2 blocking 3, r3 clean, with every point
  answered in RESPONSES.md. Two were rejected with reasons: one reply instead of three, and the first paragraph kept.
  Shape r1 and r2 clean, ship. Body cut and reader r1 clean, and the cut text is final. Reply cut and reader r1
  clean, and the cut text is final.

## Models, per step (this session: every assistant message anthropic/claude-opus-5-5; no refusal fallback)
| Step | Model |
|---|---|
| State check, squash, commit messages, Fixes placement, series rebuild, unit runs, lab runs, tables, proof README, items, this summary | Claude Opus 5.5 |
| Body pieces and reply (first drafts) | Claude Fable 5.1 via prose_writer.py (checks/prose-writer-*.log: model=claude-fable-5-1) |
| Plan rounds 1-3, shape rounds 1-2, body and reply cut and reader rounds | GPT 6.3 Astra |
| Gemini | none |

## Queued (JUDGE-QUEUE/items/, both "priority": "maintainer")
- REV-1047-BEN-R3-pr1047-revision (pr-revision): #1047, branch device-listing-caches, base main, head 2869524c, tree
  2cd66334, the bundle above, body_file pr/body.final.md, proof = proof-for-publish/QubesOS__qubes-core-admin__1047-
  first-listing (PROOF_URL), no carried_commits, draft true, pr_head_seen b66215b5.
- REV-1047-BEN-R3-comment (comment): #1047, pr/reply.final.md, depends on the revision.

## Proof folder for publishing
proof-for-publish/QubesOS__qubes-core-admin__1047-first-listing/ on the lab host lane dir: README (Claude Opus 5.5),
method/, results/ (all samples, logs, attempt 1, both stopped attach attempts, the guest panic excerpt), unit/,
commits/. git check-ignore matched only the `!proofs/**/*.log` negation, so nothing is ignored. Work paths are
scrubbed.

## Follow-ups, not submitted
- Guest kernel: xen-blkfront BUG in negotiate_mq (drivers/block/xen-blkfront.c:1904) on repeated attach/detach of a
  sys-usb USB storage device to a Fedora 44 qube on R4.4. Seen twice, no security impact shown, and not our code: a
  tracker note only (results/guest-f4-panics.txt).
- #9902: the 3.2 s stall of a concurrent Admin API call during attach and detach remains on both builds; the reply
  asks ben.

## Host state and cleanup
- Lab host: my dom0 ran with the stock package back (`rpm -V` only /var/run/qubes). It was shut down, QEMU exited,
  and /srv/e2e/r1047r3 and the backing note beside p855.qcow2 are deleted. p855.qcow2 was used read-only as a
  backing file and is unchanged (18.2 GiB). EXP-U72 was untouched.
- aws2: the scratch clone, RPM builds and result copies under tmp/ are deleted. The results are in the proof folder.
  The lane dir keeps the texts, bundle, items, checks, council inputs and a copy of the proof folder.
