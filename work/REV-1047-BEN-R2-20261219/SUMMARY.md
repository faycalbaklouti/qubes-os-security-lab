# SUMMARY: REV-1047-BEN-R2-20261219 (ben-grande's "Cache the result." on QubesOS/qubes-core-admin#1047, 19 Dec 2026)

ben's review 6421327904 (03:41:00 UTC, COMMENTED, empty body) has one inline comment, r4985994086, on commit 43402fef
"vm/adminvm: add the virt_mode property": "Cache the result." Done. The first commit now keeps the first successful read
of `/sys/hypervisor/guest_type`, a new version of the tests commit checks it, and the ten later commits are unchanged.
Two items are queued, both with "priority": "maintainer". The PR stays a draft.

## State and duplicates
- Anonymous API at 03:45 UTC: PR head 93d29d8e, draft, open. ben's 03:41 review is the newest activity. Our two
  replies of 18 Dec 14:04/14:08 come before it, and there are no issue comments after 18 Dec 00:59 except codecov's.
- JUDGE-QUEUE: the only #1047 items are the 18 Dec REV-1047-BEN-* ones (done; the revision 93d29d8e is posted). Nothing
  else answers r4985994086. The GitHub snapshot (02:52Z) predates the review, so the review was read from the API (5 calls).

## Caching pattern chosen, and why
- `AdminVM.start_time` in the same class is a stateless property that reads `/proc/uptime` once and keeps the value
  in `self._start_time` (None in `__init__`). ben wrote it himself (fd67d2f6 "Add start_time to AdminVM"). virt_mode
  now does the same: `self._virt_mode = None` in `__init__`. The property returns that value once it is set,
  otherwise it reads the file and stores the result. Read-only as before (`qubes.stateless_property`).
- Failed read: not cached. An OSError returns "" and stores nothing, so the next access tries again. `start_time`
  doesn't store a failed read either, so this follows the repository's own pattern and keeps today's behaviour.
- Per process: qubesd has one AdminVM, so the file is read at most once per qubesd process. dom0's mode changes only
  with a reboot, which restarts qubesd. Commit 1's message says so.
- Rejected: `@functools.cache` on a helper (ben's b02b513c pattern for pure functions). It adds a helper with one caller,
  creates process-global state that tests would have to clear through a private name, and pylint flags W1518 on
  methods. `functools.cached_property` doesn't fit `qubes.stateless_property` and would cache "".
- Diff against the PR head: qubes/vm/adminvm.py +5 -1, qubes/tests/vm/adminvm.py +14 -8. Against main: 8 files
  +321 -54 (PR head +311 -54).

## The series (12 commits, base main fb2b66d8, head 9ee53b7c9acde42d6b01adeeb104965b6d7b642f, tree 2cd6633452328da91302d525adca556e6f17c4a5)
- 72ba2893 vm/adminvm: add the virt_mode property (cache added; message gains "Cache the first successful read, as
  start_time does. The mode changes only when dom0 reboots, which also restarts qubesd. Retry failed reads on the next access.")
- 07c369cb tests: cover the virt_mode of dom0. test_002: two read errors give "", then three accesses return "pv"
  with one open (`assert_called_once_with`), and assignment is refused. test_003: "pvh" on a fresh dom0. The PV and
  PVH cases are kept; they can't share one dom0 any more because the value is cached.
- 0dd22196 Cache libvirt device nodes (Ben Grande, carried). It equals his fe4b39ea on refs/pull/855/head: author,
  author date, message sha256 334032f3..., verbatim patch-id 91d72953.
- 0f1810bb, b3105bfe, d60067ed, 240da536, 3b2f06c3, a219a5ec, 1d51a013, f6283711, 9ee53b7c: unchanged (git range-diff "="
  against 5576d460..93d29d8e).
- Bundle: bundle/qubes-core-admin-1047-virt-mode-cache.bundle, sha256
  de0a66de579ec6b5878688932e0952e7ea53de20d76b3a44bb9ad2c67f46492e. Ref refs/heads/device-listing-caches, requires
  fb2b66d8. Verified in the lab host's upstream clone.

## Tests
- Unit tests in the CI container (localhost/qubes-ci-ca), proof results/unit/:
  - New tests: on main both fail (AttributeError). On the PR head's code, test_002 fails with "Expected 'open' to be
    called once. Called 3 times." On this branch both pass. With the property commit reverted both fail.
  - Device and adminvm modules at every commit: all pass except "Cache PCI devices", which has the same 4 PCI failures
    as on the PR head (disclosed in the body).
  - Whole suite: 103 failed, 989 passed, 126 skipped, 3 xfailed, 36 errors. That is the same 139 failing ids as the PR
    head's tree (6dc3a3e5, the 18 Dec run), all pre-existing on main; the PR head had 988 passed.
  - black is clean, pylint 10.00/10 on both files, and mypy shows the same 3 pre-existing errors.
- Live, R4.4 nested lab: my qcow2 overlay of the kept p855 image, Qubes OS 4.4.1 Rdevel, Xen 4.22.0, Linux 6.18.68,
  PV dom0, boot 43e42b45, host KSM off. RPMs were built with the repository's spec from 93d29d8e (sha256 05d85eed...)
  and from this tree (81dbd312...) and installed in turn; the stock package was restored after each arm (rpm -V shows
  only the usual /var/run/qubes mode).
  - Both arms: `qvm-prefs dom0 virt_mode` printed "pv" 5 times, `admin.vm.property.Get` answered
    `0 default=True type=str pv`, and the write was refused.
  - A kernel audit watch counted qubesd's opens of /sys/hypervisor/guest_type over those 7 reads: 7 with the PR head,
    1 with this branch.
  - Block, PCI and USB listings, the PCI listing of sys-net/sys-usb/dom0 and the block attach/second-attach/detach
    output were byte-identical between the arms. Medians of 10: `qvm-block ls` 154-156 vs 150-152 ms, `qvm-pci ls`
    749-753 vs 744-745 ms. No qubesd journal errors.
  - Scene: three loop devices in sys-net and one test qube.
- PVH dom0: not tested live (the 18 Dec proof shows why the nested dom0 hangs in PVH mode). The unit test covers it.

## Councils (/srv/lanes/council/, copies in COUNCIL/ on the lab host); the critic was GPT 6.3 Astra in every round
- REV-1047-BEN-R2-plan r1: 2 blocking points (live before/after on installed packages; refresh the body's verification
  parts), both accepted. The critic agreed with option 1.
- REV-1047-BEN-R2-patch r1: clean, with two wording points on the commit messages, taken in the critic's wording.
  r2 (messages only): clean. Its suggestion of an unprefixed subject was rejected: ben reviewed the commit under that
  subject, and 14 subjects on main use `vm/adminvm:`.
- REV-1047-BEN-R2-shape r1: ship, clean, tree 2cd66334 (TREE.reviewed). Only commit messages changed after it; the
  tree is the same.
- REV-1047-BEN-R2-body r1 (cut-only + reader): clean. body.final.md is the cut text byte for byte.
- REV-1047-BEN-R2-reply r1 (cut-only + reader): clean. reply.final.md is the cut text byte for byte.

## style-check (checks/), every WARN answered
- Commit 1: 0 FAIL, 1 WARN (prefix `vm/adminvm:`, used by 14 subjects on main). Commit 2: 0 FAIL, 0 WARN. A first
  version had an S6 long sentence, which was split.
- Shape: 0 FAIL, 3 WARN. These are size, old-tests (the get_qdb fixture) and private (_libvirt_domain mocks as on
  main). All three come from the earlier, unchanged commits and were answered on 17-18 Dec. The new tests add no
  private name.
- PR body: 0 FAIL, 11 WARN, the same 11 as the posted body (answered 17-18 Dec). The draft's new semicolon WARN is gone
  after the cut.
- Reply: 0 FAIL, 1 WARN (the semicolon inside the fixed-form disclosure).
- Proof README (--kind issue): 0 FAIL, 6 WARN. They are the lead naming the PR, identifier density on the line naming
  the object, one parenthetical (boot id), and the fixed-form disclosure sentence (long sentence, two semicolons). A
  first check failed on "KSM" outside a timing sentence; the sentence now sits with the listing times.

## Body changes (pr/body.final.md vs the posted body, 3 lines)
- AdminVM item, second sentence: "It returns the mode dom0's kernel reports in `/sys/hypervisor/guest_type` ("pv" or
  "pvh"). Like `start_time`, it caches the first successful read so qubesd reads the file once per process. A failed
  read returns an empty string and the next read retries."
- Live-check paragraph: one sentence appended with the audit counts and a `([logs](PROOF_URL))` link to the new proof
  folder. The 18 Dec sentence and its link are unchanged.
- Unit fold: "this PR: ... 989 passed" (was 988).
- Disclosure line: corrected in the hold fix below. It now says Claude Fable 5.1 drafted two sentences of the text and
  Claude Opus 5.5 wrote the rest, and GPT 6.3 Astra edited it (the first version credited Opus 5.5 alone, which was wrong).

## Items queued (JUDGE-QUEUE/items/, both "priority": "maintainer")
- REV-1047-BEN-R2-pr1047-revision (pr-revision): QubesOS/qubes-core-admin#1047, branch device-listing-caches, base main,
  head 9ee53b7c, tree 2cd66334, the bundle above, body_file pr/body.final.md (sha256 in the item, one PROOF_URL),
  carried_commits {0dd221962bd48ac9d4488b6c2131b15bc4361d9f: fe4b39ea34aaa0253c4ad8a160cd2ed35e53024f}, carried_from
  QubesOS/qubes-core-admin#855, pr_head_seen 93d29d8e, last_other_activity_seen 2026-12-19T03:41:00Z, draft true.
- REV-1047-BEN-R2-reply-cache (reply): in_reply_to 4985994086, depends on the revision, replies/reply.final.md:
  "AdminVM now caches the first successful read per qubesd process and retries failed reads on the next access. dom0's
  mode can change only on reboot, which restarts qubesd." followed by the disclosure line. No placeholder.

## Proof folder for publishing
proof-for-publish/QubesOS__qubes-core-admin__1047-virt-mode-cache/ (51 files): README by Claude Opus 5.5, patches/,
results/unit, results/live, method/. It is on the lab host under <lane dir>/proof-for-publish/. Checked with git
check-ignore against the tracker's .gitignore: nothing ignored (only `!proofs/**/*.log` negations matched), and every
local link resolves. Work paths and the lane host name are scrubbed from the method scripts and info.txt.

## Models, per step (this session: every assistant message anthropic/claude-opus-5-5; no refusal fallback)
| Step | Model |
|---|---|
| Reading the review and the repository, caching pattern choice, plan, code and tests of both commits, commit messages | Claude Opus 5.5 (anthropic/claude-opus-5-5) |
| Unit runs, RPM builds, R4.4 lab runs, proof page, items, this summary | Claude Opus 5.5 |
| Plan, patch (2 rounds) and shape reviews, cuts and readers of the body and the reply | GPT 6.3 Astra (openai/gpt-6.3-astra) |
| Body sentences and reply (first drafts) | Claude Fable 5.1 via prose_writer.py (council-logs/prose-writer-*.log: model=claude-fable-5-1) |
| Rest of the PR body (18 Dec), whole-suite count, disclosure lines | Claude Opus 5.5 |
| Hold fix: credit corrections, plan, items, this summary | Claude Opus 5.5 |
| Hold fix reviews: plan rounds 1-3, body, reply and proof README rounds | GPT 6.3 Astra |
| Gemini | none |

## Host state and cleanup
- Lab host: my lab's dom0 was shut down with the stock package back, QEMU exited, and my overlay dir under /srv/e2e/
  and my backing-file note beside the kept image are deleted. p855.qcow2 was used read-only as a backing file and is
  unchanged (18.2 GiB). Other lanes' dirs (EXP-U72) were untouched.
- aws2: the scratch clone, worktrees, RPM builds and lab result copies are deleted (the results are in the proof
  folder). The lane dir keeps the texts, bundle, items, checks, council inputs and the proof folder.

## Follow-ups, not submitted
- The four failures at the intermediate "Cache PCI devices" commit stay until ben answers whether he wants that commit
  changed (asked on #1047 earlier).
- resubmit_apply.py must honour carried_commits for pr-revision items; the 18 Dec item hit that gap. This item carries
  the same keys.


## Hold fix, 19 Dec 04:20-04:30 UTC (pre-judge round 1 on REV-1047-BEN-R2-pr1047-revision; Claude Opus 5.5)
The judge was right: both prose-writer logs say model=claude-fable-5-1, so Claude Fable 5.1 drafted the two new body
sentences and the reply, while the texts and records credited Claude Opus 5.5. I changed only the credits. Code, bundle,
head 9ee53b7c and tree 2cd66334 are unchanged.

| Text | New credit | sha256 |
|---|---|---|
| pr/body.final.md | "Claude Fable 5.1 drafted two sentences of this text and Claude Opus 5.5 wrote the rest; GPT 6.3 Astra ... edited this text" | 61f679ed... |
| replies/reply.final.md | "reply drafted by Claude Fable 5.1 and edited by GPT 6.3 Astra" | c78ea3b2... |
| proof README, closing line | adds: Fable 5.1 drafted two sentences of the PR description and the reply, Opus 5.5 wrote the rest, Astra edited both | c1107e47... |

The proof README changed after it was published (aa2b1991), so the body's second link is PROOF_URL again and the item's
"proof" is the folder path again; the old publication fields sit under "superseded_publication". The 18 Dec link
(f1b58ab6) is unchanged. The cache still makes one successful read per qubesd process.

Reviews (GPT 6.3 Astra): COUNCIL/REV-1047-BEN-R2-holdfix-plan rounds 1-2 blocking (missing reviews of the corrected texts,
the summary and proof page, and a wrongly argued earlier authorship; all fixed, RESPONSES.md in each round), round 3
clean; holdfix-body, holdfix-reply and holdfix-readme round 1 clean with 0 cuts. style-check: body 0 FAIL / 11 WARN,
reply 0 FAIL / 1 WARN, proof README 0 FAIL / 5 WARN. These are the same warnings as before. The S6 semicolon and
long-sentence warnings come from the fixed disclosure form. W12 and the README's W11/S11 are in sentences the
earlier rounds kept on purpose.
Both items were updated in place at 04:29 UTC, after the hold marker (04:20), with "priority": "maintainer" kept.
