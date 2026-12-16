# RESUBMIT-V3-core-admin lane notes

Lane host: aws2 (qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636). Lab host for the lane dir: aws (lab host, boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725).
Model: anthropic/claude-opus-5-5 for every step of this lane (PI_MODEL; family.note: the writer gate moved the lane from Fable 5.2 to Opus 5.5 at 2026-12-16T00:39:15Z because Fable access is constrained). The transcript check before queueing is recorded at the end of this file.

skills loaded: qubes-code-quality debe010d, qubes-description-quality 05feccfa, clear-human-communication ce0062ea, qubes-submission-council cbac893b, qubes-maintainer-review cac13d2e 2026-12-16T00:49:02Z
guide read: qubes-core-admin (references/repos/qubes-core-admin.md e20b9509, references/families/core-admin.md 657e667a) 2026-12-16T00:49:02Z
Also read before the first repository read: /srv/lanes/rules/{PROOF-RULES,REVIEW-RULES,CLARITY-RULES}.md, the RESUBMIT/queue parts of BRIEF.md, DUP-999-ROOTCAUSE/INSTRUCTIONS.md, JUDGE-QUEUE/README.md, the executor's contract (tracker ops/tools/resubmit_apply.py of 2026-12-16T00:23Z: pr-revision and pr-keep keys, the one-sentence disclosure form), ops/tools/proof_step.py (proof_author_lane, the Gemini-text check), council.py, prose_writer.py.

## State read (GitHub snapshot taken 2026-12-15T23:51:22Z; fork heads read again with git ls-remote at 00:50Z)

| PR | head on GitHub | parent | commits | review or comment by a person |
|---|---|---|---|---|
| #1000 | 50ef69c4 | 73933dd1 | 1 | none (codecov bot only) |
| #1015 | cf724bf8 | d6f47cb4 | 1 | none (codecov bot only; title and grounds paragraph edited by our judge 14 Dec 21:05Z) |
| #1029 | 639dab77 | d6f47cb4 | 1 | none (codecov bot only) |
| #1032 | 7b820853 | e4f81ba1 | 1 | none (codecov bot only) |
| #1036 | d3b98311 | e4f81ba1 | 1 | none (codecov bot only) |

Every head is the one the earlier reworks read on 14 Dec, so their decisions, proofs and facts still match the branches. Nobody asked for a change, so no reply is owed and no item has `reply_file`.
Upstream `main` is fb2b66d8 (5 commits after 54618967: events.py, two integ test files, setup.cfg); none touches a file of these PRs. `release4.3` is d092db8b.

Duplicate check (00:58Z): JUDGE-QUEUE has no open item for these five PRs. RESUBMIT-CODE-core-admin-{1000,1029,1032,1036}, RESUBMIT-CODE-core-admin-w2b-1015, SEC-KIND-SWEEP-...-1015 and TIGHTEN-POSTS-...-{1029,1032,1036} are held; SEC-KIND-XFAM-...-1015 is done. docs/submissions.md lists the five PRs as ours, open. This lane's items supersede the held RESUBMIT-CODE ones, as the orchestrator's hold notes of 2026-12-16T00:01Z say.

## Reused from the earlier reworks

The bundles of the held items, checked: `git bundle verify` ok, and each head and tree as recorded.

| PR | earlier commit | base | tree | bundle sha256 |
|---|---|---|---|---|
| #1000 | 7c22a020 | 54618967 | f8a23152675d8f26384a7054a3f8053ad809068f | d5a3c630... |
| #1015 | cc29073e | 54618967 | e5f5982c9f76e4bcc771abc1b3c15f988cb38728 | c49b8aab... |
| #1029 | bb91b99f | 54618967 | 655b64f80aa12ca887177435cf811490ce41c748 | f0a34589... |
| #1032 | db5f38c6 | 54618967 | a9842ffcd18a276c3b8606cc6e85fb6a8835e157 | 9cbcafa6... |
| #1036 | e5cb6ef3 | e4f81ba1 | dbab1ff64554b1127b77c81dad792e62ac75a9d6 | 2c9dc160... |

## The split (qubes-code-quality C4.7)

Each earlier commit became two on the same base: the fix commit with the non-test files and the earlier commit's message unchanged (author date kept), then a `tests:` commit with the test files. The new tests fail without the fix, so they come after it. The final tree of every branch is byte-identical to the earlier tree (`git rev-parse HEAD^{tree}` equal), so the live proofs ran on the code that ships and are not repeated.

## Duplication counts (C3.7) and style-check WARNs on the final trees

- #1000: `os.path.join(<dir_path>, <firewall_conf>)` 3 places on base, 3 on head; `os.path.exists(firewall_conf)` 2 and 2. No WARN.
- #1015: a firewall comparison in `qubes/vm`: 0 on base, 1 on head. WARN `test-copy` twice (qubes/tests/integ/dispvm.py 1838-1843 and 1846-1852): the new integration test has the set-up of its three siblings test_019 to test_021, one copy per reason as that file does; a shared helper would rewrite the three existing tests.
- #1029: the filter `hasattr(vm, "netvm") and vm.property_is_default("netvm")` 2 on base, 2 on head. WARN `size` (54 changed non-test lines): 31 of them are the existing loop body of `on_property_pre_set_default_netvm` re-indented, `git diff -w` shows 9 added and 2 removed lines in qubes/app.py; the alternative writes the filter a third time. WARN `prod-copy` (qubes/app.py 2059-2062 and qubes/vm/mix/net.py 575): that is the existing `fire_event("property-pre-set:netvm", ...)` call, re-indented, not new code.
- #1032: `startswith(PROTECTED_TAG_PREFIXES)` 1 on base, 1 on head. No WARN.
- #1036: the loop over `self.app.domains` with the two `isinstance` filter lines, 4 on base, 5 on head. WARN `same-stmt`: every save must finish before the first qube runs again, so it is a step of its own before the resume loop, in the form of the function's other steps; without the filter lines every resume would log a warning for dom0, which has no firewall.

Commit messages: `style-check --kind commit-msg --repo QubesOS/qubes-core-admin` on all ten: 0 failures, 0 warnings (`scratch/style-round0.txt`; INFO only).

## Lab capacity for the #1036 S3 re-run (private nested lab, 12 GB)

- 2026-12-16T01:46:01Z e2e1: CAPACITY WAIT host=e2e1 private_labs=0/1 load=9.63/6 mem_avail=17G need=12G reason: load>=6 mem_after<6G
- 2026-12-16T01:46:04Z aws3: ssh: connect to host <lab host> port 22: Connection timed out
- 2026-12-16T01:46:14Z aws4: ssh: connect to host <lab host> port 22: Connection timed out
- Earlier checks: 01:13Z e2e1 CAPACITY WAIT (24 GB: mem_avail 20G), 01:26Z e2e1 CAPACITY WAIT (13 GB: load 7.06/6, mem_avail 16G); aws3 and aws4 ssh timed out at 01:13Z. A monitor re-checks every 10 minutes and reports only CAPACITY OK.

## Transcript check (before queueing)

This session's transcript (`PI_SESSION_FILE`) and the lane's out.jsonl at 02:05Z: 187 assistant messages, all `claude-opus-5-5` (00:39:50Z to 02:04:41Z); no refusal-fallback model answered. The writer runs of prose_writer.py record their own model in MODEL.txt; the critics of council.py record theirs in each round's SUMMARY.md ("actual" column).

## Shape rounds, triage (C3.8) and sizes

| PR | shape verdict on the final tree | triage | `git diff --shortstat` against the base: PR head, earlier rework, this revision |
|---|---|---|---|
| #1000 | ship (GPT 6.3 Astra, round 1) | no finding to fix | +219; +26; +26 |
| #1015 | ship (GPT 6.3 Astra, round 1) | no finding to fix; the comment-only rule change point accepted as a consequence of reusing `Firewall.__eq__` | +88; +32; +32 |
| #1029 | ship (GPT 6.3 Astra, round 1) | no finding to fix | +169 -12; +109 -12; +109 -12 |
| #1032 | shrink (round 1), then ship (rework round 3) | (a) the copied test folded into `test_001`'s tuple; two commit-message sentences corrected | +28 -1; +18 -1; +13 -2 |
| #1036 | shrink (round 1), then ship (rework round 3) | (a) the save folded into the resume loop, the fixture commit added, the cross-qube order test and the resume assertion; (c) the test order dependency on `main` (TRACKER-NOTE-api-internal-suspend-test-order.md); live proof of the new tree still owed | +42; +42; +42 |

No revision grew. #1036's non-test lines went from 15 to 9.

## style-check WARNs on the final branches, one sentence each

- #1015 `test-copy` (twice): the new integration test repeats the set-up of its siblings test_019 to test_021, one copy per reason, as that file does; a shared helper would rewrite three existing tests.
- #1029 `size`: 31 of the 54 changed non-test lines are the existing loop body of `on_property_pre_set_default_netvm` re-indented (`git diff -w`: 9 added, 2 removed); the alternative writes the filter a third time.
- #1029 `prod-copy`: the repeated block is the existing `fire_event("property-pre-set:netvm", ...)` call, re-indented, not new code.
- #1032 `old-tests`: the one removed line is the tag tuple of `test_001_derived_tags_permission`, which black splits into one tag per line once `backup-restore-mgmt` joins it; no assertion changed, and the test checks the protected prefixes, which is the behaviour the fix extends.
- #1036: none on the final branch (the earlier `same-stmt` warning went away with the separate loop).
- Commit messages: 0 failures, 0 warnings on all eleven final commits (`style-commit-msg.txt` in each PR folder).

## Earlier tracker notes still open (not folded in)

- The timer callback after a disposable is removed with a pending temporary rule (earlier lane's TRACKER-NOTE-firewall-timer-removed-qube.md), seen again in #1000's second run.
- The client must skip `backup-restore-` tags on restore (earlier lane's TRACKER-NOTE-client-restore-backup-restore-tags.md), the limit of #1032.
- Tags of preloaded disposables (the other half of qubes-issues#11372), and discarding a preload that is still starting (earlier lane's TRACKER-NOTES.md for #1015).


## Session 2 (resumed 2026-12-16T02:37Z after the first run ended on provider errors)

skills loaded: qubes-code-quality debe010d, qubes-description-quality 05feccfa, clear-human-communication bb48f5b4, qubes-submission-council cbac893b, qubes-maintainer-review 988273c9 2026-12-16T02:39Z
guide read: qubes-core-admin (references/repos/qubes-core-admin.md e20b9509, references/families/core-admin.md 657e667a) 2026-12-16T02:39Z
Model: anthropic/claude-opus-5-5 (PI_MODEL of this session; family.note: writer gate, Fable unavailable at 02:37:00Z).

State found at the start: the first run ended at 02:30:23Z ("20 assistant turns in a row ended in an error": ECONNRESET, then 502 from the provider) while it was building PR-1015/body.md. It had queued #1000, #1029 and #1032. No VM, build or job of this lane was left running; aws3 and aws4 still don't answer ssh.

### The three items queued by the first run, checked again

For #1000, #1029 and #1032: `git bundle verify` ok in the work clone; head and tree equal the item's `head_commit` and `tree_hash`, which are the trees of the clean shape rounds (#1032: rework round 3); every commit authored and committed by faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers, unsigned (the judge signs). Bodies: security grounds first, Testing fold of five sentences ending in PROOF_URL, decisive lines folded, the issue line, then the one-sentence disclosure, true for each PR (#1029: users reported the bug, qubes-issues#6829). `style-check --kind pr-body`: 0 failures on all three.

### #1015

body.md is the round-2 cut text with one sentence deleted and the disclosure added. The deletion follows the council's step for the author: the round-2 reader skipped two sentences; the commit-split sentence holds no required fact (and D2.5 keeps a commit recap out of the visible text), so it went; the default-preloading sentence holds the precondition's prevalence (security grounds) and stayed. The fourth draft existed because the third draft's first sentence did not say what the attacker controls in the words the fact sheet requires for this PR. The proof README's model line had the placeholder PROSE_CRITIC; it now names GPT 6.3 Astra, the critic of both prose rounds (round SUMMARY.md files, "actual" column). Queued at 03:0xZ as RESUBMIT-V3-core-admin-PR-1015 (pr-revision, tree e5f5982c, head c4620d81). The GitHub snapshot of 03:03:15Z shows the five PRs unchanged since 14 Dec, no comment or review by a person.

### #1036: the live run of the tree that ships

- Lab: private nested lab lab-rv3ca on e2e1 (`lab-capacity.sh 12`: CAPACITY OK at 02:41Z and 02:43Z, load 2.29 and 2.12 of 6), 4 vCPUs, 12 GiB, overlay on base-20261212.qcow2; dom0 ready after 107 s. KSM on at L0, off in dom0. Access through its own mux master (lab2's mux key, ServerAliveCountMax 60 so an S3 sleep does not end it).
- Package: qubes-core-dom0-4.3.53-4.rv3ca.fc41 from tag v4.3.53 plus the three commits cherry-picked (clean; the fix hunk is identical to the one on main), `rpmbuild --nodeps` in localhost/rcca-f41-rpm (a9daf8f9; the first image tried had no python3-sphinx for the man pages). sha256 40cfba62eecebe7108b78fb45db0fba9910ce78ab5b827d04195d4ddb72e77e0. Against the signed 4.3.53-1 (a76c08f5...): only internal.py, its test, one man page and .pyc files differ; file list, scriptlets and requires identical.
- Versions: `current` has qubes-core-dom0 4.3.53-1 as newest, `security-testing` has none; `current-testing` has 4.3.54 and 4.3.55, whose changes to internal.py, firewall.py and vm/mix/net.py don't touch SuspendPost or the firewall timer and save code.
- Harness: the published one (tracker proofs/QubesOS__qubes-core-admin__expire-on-resume, tools/ and tools/final-run/), with lab, qube and lane names changed, the finding-02 tools left out, host names dropped from log lines, and new swap.sh, arm.sh, chain.sh. Arms: stock as installed, patched, signed stock again; each arm: dom0 reboot, bring-up, the no-suspend run (40 s and 70 s rules), the S3 run (rule A 300 s, rule B 405 s, 40 s before the suspend request, wake-up 45 s after A's end, 300 s observed).
- #999's head 31f22512 (open) merges with this branch without conflict; qubes/tests/api_internal.py and qubes/tests/firewall.py pass on the merged tree (61 passed, 2 xfailed). The three commits cherry-pick onto release4.3 d092db8b without conflict.


### #1036, end of the live run and the text (session 2)

- Chain: stock arm 03:02Z to 03:30Z. The first patched attempt stopped at the disk passphrase prompt after its reboot (typed once, before the prompt was drawn; screenshot in the proof folder). It was stopped at 03:50Z, unlocked at 03:52Z, and `unlock-lab.sh` now retries until "Switch Root" shows on the serial console. `chain2.sh` then ran the patched arm (03:53Z to 04:13Z) and the stock-again arm (04:13Z to 04:32Z), each from a fresh reboot. The results are in PR-1036/DECISION.md ("Live run of this tree") and in proof-for-publish/QubesOS__qubes-core-admin__1036-r3/README.md, with every number taken from the runs' summary.json files.
- `swap.sh` prints "lines of this fix in internal.py: 0" for both packages: the phrase it counts is split over two comment lines. The installed `internal.py` hash identifies the package instead (c95c4324... is v4.3.53 plus the commits, 397d6103... the signed one); the proof page says so.
- Lab removed at 04:37Z with all its qubes; the run folder on e2e1 keeps the packages and logs.
- Text: `prose_writer.py` ran on Claude Fable 5.1 (the writer gate had it up at 04:39Z; MODEL.txt `claude-fable-5-1`). Prose round 1 (GPT 6.3 Astra) was clean. One cut stated the bug's extent wrongly, and the reader asked about it, so the correct fact was restored; two skipped sentences without a required fact were deleted; the disclosure was added. `style-check --kind pr-body`: 0 failures, 5 warnings, answered in the round's RESPONSES.md.
- The #1015 prose round 2 had no RESPONSES.md (the first session stopped first). It is written now and copied to the council record on the lab host.
- Queued RESUBMIT-V3-core-admin-PR-1036 (pr-revision, tree 4207ceb7, head 2a29fa62, replaces d3b98311).

### Transcript check (before STATUS)

Session 1 (`attempt-1/out.jsonl`): 233 assistant messages, all `claude-opus-5-5`, and 20 that stopped on provider errors. Session 2 (`PI_SESSION_FILE`): 140 assistant messages by 04:44Z, all `claude-opus-5-5`. No refusal fallback answered. The texts' writers are in each PR folder (WRITER-SOURCE.txt, WRITER-MODEL.txt); the critics' models are in each round's SUMMARY.md.

### #1000 after the priority verdict (session 2)

ORCHESTRATOR-DECISIONS.md (03:33Z) and PRIORITY-11318/VERDICT.md: tag `[sec:mid]` for QubesOS/qubes-issues#11318 and #1000, and titles and leads must say "named disposables" (only those were shown to lose the rules in the firewall qube). The queued item RESUBMIT-V3-core-admin-PR-1000 was unclaimed; it was moved out of `items/` (kept as PR-1000/ITEM-before-priority-verdict.json). Then the title went to `[sec:mid]`, FACTS.md was corrected (tag, "named disposable" in the grounds and the first sentence, no claim about other disposables, the commit-split sentence marked X), and the proof README's lead now says "named disposable". `prose_writer.py` wrote the text again (Claude Fable 5.1); prose round 2 (GPT 6.3 Astra) was clean. One skipped sentence (the after-result, which the Testing fold has) was deleted, the disclosure added, and style-check gave 0 failures and 2 warnings (round-2 RESPONSES.md). The item went back into `items/` with the new title, body, council record and notes. Code, commits, tree and bundle are unchanged. The round-1 body is kept as PR-1000/body-before-priority-verdict.md.

Transcript check, final: session 2 has 160 assistant messages by 04:50Z, all `claude-opus-5-5`.

## Session 3 (resumed 2026-12-16T17:08Z, writer gate: Claude Fable 5.1)

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review 2026-12-16T17:20Z (re-read before the Xen and stubdomain work below)
Model: anthropic/claude-fable-5-1 (family.note 17:08:10Z).

State found: the lab hosts aws3, aws4 and e2e1 and the nested labs still don't answer ssh from aws2 (connect timeouts at 17:11Z); perf3bm and perf2bm answer. No VM, build or job of this lane was running. The PR-1000 attribution step of 15:44Z (PENDING-AWS.md) had uploaded only round-3 RESPONSES.md before the outage.

### PR-1000-rules hold, finished at 17:13Z
Backups in PR-1000/rules-attrib/ (proof-before-attrib/, ITEM-before.json, body-before.md), the plan and the three council responses there (PLAN.md, RESPONSES-round1..3.md, CONTEXT-round3.md), the updated proof files copied into proof-for-publish/QubesOS__qubes-core-admin__1000-r3/ (README.md, ci.md, commits.patch, merge-tests.txt, arms.txt), and upd1000.py run: the item's models record has 15 keys from attribution.json, proof points at the lane folder, body.md has PROOF_URL once. Item file is newer than its hold. style-check --kind issue on the page: see below.

INFO S3 agentless_passive: [low] line 66: "was not run" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 67: "is removed" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 67: "is removed" -> name the actor as subject: `qubesd removes the rule`
result: 0 failures, 0 warnings

## Session 16 Dec 17:08Z (after the lab-host outage): Claude Fable 5.1

skills loaded: qubes-description-quality (D6, tools/style-check) 2026-12-16T17:22Z; no repository edit and no writer run in this session. Model: anthropic/claude-fable-5-1, then ai-gateway-anthropic/claude-fable-5-1 (same model, other route) after a provider failure at about 17:14Z. Work: the #1000-rules hold answered and the item re-touched (17:20Z); the #1029 reply left held by the orchestrator's 17:01Z decision; bundles and proof logs the 16:54Z restore dropped put back from the aws2 mirror with sha256 checks. Details in SUMMARY.md.

- 2026-12-16 18:16Z skills loaded: qubes-description-quality, qubes-code-quality, clear-human-communication (resume, hold of 18:13Z on PR-1000-rules; body corrected, item updated 18:38Z)
