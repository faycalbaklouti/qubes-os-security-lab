# RESUBMIT-V3-core-admin: our five open PRs in QubesOS/qubes-core-admin brought to the 15 Dec standards

Lane on aws2, two sessions on 16 Dec 2026: 00:39Z to 02:30Z, which ended on provider errors, then 02:37Z to 04:45Z. Both sessions ran on Claude Opus 5.5, because the writer gate had Fable unavailable at their start (`family.note`). Nothing was pushed, posted or mailed.

Every PR has a decision, a clean shape round on the tree that ships, and a queue item. No PR has a review or comment by a person (GitHub snapshot of 16 Dec 03:03Z: only the codecov bot), so no reply is owed and no item has `reply_file`. Every item supersedes the held RESUBMIT-CODE item of the same PR. The branch heads the items replace match `git ls-remote` of the fork at about 03:40Z.

| PR | keep or rewrite | commits | `git diff --shortstat` against the base: PR head, then this revision | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#1000](https://github.com/QubesOS/qubes-core-admin/pull/1000) `[sec:mid]` | rewrite: the earlier rework's code (Claude Fable 5.2), split into fix and tests | 2: ae7d01ba fix, 5f7be13f tests | +219, then +26 (10 non-test) | new test fails on the base, passes, fails with the fix reverted; CI's commands on each commit give the base's results | `proof-for-publish/QubesOS__qubes-core-admin__1000-r3`: live runs of 14 Dec on this tree | `RESUBMIT-V3-core-admin-PR-1000`, pr-revision, tree f8a23152 |
| [#1015](https://github.com/QubesOS/qubes-core-admin/pull/1015) `[sec:mid]` | rewrite: the earlier rework's code (Claude Fable 5.2), split into fix and tests | 2: 63bc72b5 fix, c4620d81 tests | +88, then +32 (3 non-test) | as #1000 | `proof-for-publish/QubesOS__qubes-core-admin__1015-r2`: live runs of 14 Dec on this tree | `RESUBMIT-V3-core-admin-PR-1015`, pr-revision, tree e5f5982c |
| [#1029](https://github.com/QubesOS/qubes-core-admin/pull/1029) `[sec:mid]` | rewrite: the earlier rework's code (Claude Fable 5.2), split into fix and tests | 2: 2e83cc6b fix, 0a6ccb7c tests | +169 -12, then +109 -12 (42 non-test, 31 of them re-indented) | as #1000 (two tests) | `proof-for-publish/QubesOS__qubes-core-admin__1029-r3`: live runs of 14 Dec; the two non-test files are the same blobs | `RESUBMIT-V3-core-admin-PR-1029`, pr-revision, tree 655b64f8 |
| [#1032](https://github.com/QubesOS/qubes-core-admin/pull/1032) `[sec:low]` | rewrite: shape round 1 said shrink; the new tag folded into `test_001`'s tuple, then split | 2: c04dd0e2 fix, e68566e9 tests | +28 -1, then +13 -2 | as #1000 | `proof-for-publish/QubesOS__qubes-core-admin__1032-r3`: live runs of 14 Dec; `qubes/ext/admin.py` is the same blob | `RESUBMIT-V3-core-admin-PR-1032`, pr-revision, tree cae9b0d6 |
| [#1036](https://github.com/QubesOS/qubes-core-admin/pull/1036) `[sec:low]` | rewrite: shape round 1 said shrink; the save folded into the resume loop, a fixture commit, a test of the order across qubes | 3: 9a518573 fixture, 534bc99e fix, 2a29fa62 tests | +42, then +42 (non-test 15, then 9) | as #1000 | `proof-for-publish/QubesOS__qubes-core-admin__1036-r3`: new live run of this tree, 16 Dec | `RESUBMIT-V3-core-admin-PR-1036`, pr-revision, tree 4207ceb7 |

No diff grew. #1032 shrank, and #1036 kept its size with fewer non-test lines.

## What the second session did

- Checked the three items the first session had queued (#1000, #1029, #1032): bundles verify; heads and trees equal the items and the clean shape rounds; author and committer faycalbaklouti, unsigned, no trailers; bodies end with the issue line, then the one-sentence disclosure; 0 failures in `style-check --kind pr-body`.
- #1015: built `body.md` from the round-2 cut text, as NOTES.md and the round's `RESPONSES.md` describe. Fixed the proof README's model line, which still had a placeholder, and queued the item.
- #1036: ran the live test its hold asked for, on the tree that ships, on a private nested lab on e2e1 (`lab-capacity.sh 12`: CAPACITY OK; aws3 and aws4 didn't answer ssh). Three arms, each from a fresh dom0 boot, each with an S3 sleep of about three minutes:

| `qubes-core-dom0` | rule A left the firewall qube's QubesDB | packets only rule A allowed, after its end |
|---|---|---|
| 4.3.53-1, signed | 157.8 s after the wake-up | 655 UDP, 132 SYN |
| 4.3.53 plus the three commits | 1.1 s after the wake-up | 26 UDP, 5 SYN |
| 4.3.53-1, signed, again | 131.0 s after the wake-up | 238 UDP, 51 SYN |

  Every must-keep-working check passed with the fix: a still-valid rule, permanent rules, all qubes running, a broken `firewall.xml`, and expiry without a suspend. `rpm -V` was clean after the last swap. The first attempt of the patched arm stopped at the disk passphrase prompt after its reboot. The unlock script now retries, and the two remaining arms ran again from a fresh reboot; the proof page says so. Then FACTS.md, the text by `prose_writer.py`, one clean cut-only round with one fact restored and two skipped sentences deleted (round `RESPONSES.md`), and the item.
- Also for #1036: the branch merges with the open head of [#999](https://github.com/QubesOS/qubes-core-admin/pull/999) without conflict, and both affected test modules pass on the merged tree. The commits apply to `release4.3`.
- Removed the lab and all its qubes at 04:37Z (`logs/remove-lab-rv3ca.log` in the proof folder). No VM, monitor or job of this lane is left.
- #1000 after the orchestrator's decision (ORCHESTRATOR-DECISIONS.md, 03:33Z): the skeptical priority judge set `[sec:mid]` and requires leads to say "named disposables". The queued item was taken out of `items/` while unclaimed. Then the title went to `[sec:mid]`, the fact sheet and the proof README's lead were corrected, `prose_writer.py` wrote the text again, prose round 2 was clean, and the item went back with the new body (round-2 `RESPONSES.md`). Code, tree and bundle are unchanged.

## Proof folders to publish

`proof-for-publish/QubesOS__qubes-core-admin__1000-r3/`, `..._1015-r2/`, `..._1029-r3/`, `..._1032-r3/` and `..._1036-r3/`. Each body has one `PROOF_URL` placeholder for its folder's README permalink. Every README was written by Claude Opus 5.5 in this lane. The #1036 folder has binaries: six pcap captures and one PNG screenshot of the lab's console.

## Which model did what

From the transcripts: session 1 (`attempt-1/out.jsonl`) had 233 assistant messages, all `claude-opus-5-5`, plus 20 that stopped on provider errors. Session 2 (this one) had 160 by 04:50Z, all `claude-opus-5-5`. No refusal fallback answered in either session.

| Step | #1000 | #1015 | #1029 | #1032 | #1036 |
|---|---|---|---|---|---|
| Finding | a model the records don't name | a model the records don't name | users (QubesOS/qubes-issues#6829) | Claude Opus 5.5 and Gemini 4 Neon | Claude Opus 5.5 |
| Patch | Claude Fable 5.2 | Claude Fable 5.2 | Claude Fable 5.2, about 14 test lines by Claude Opus 5.5 | Claude Fable 5.2 and Claude Opus 5.5 | Claude Fable 5.2 (first form), Claude Opus 5.5 (this form) |
| Commit split, tests message | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 |
| Live test | Claude Opus 5.5 and Claude Fable 5.2 (14 Dec) | Claude Fable 5.2, restart case by Claude Opus 5.5 | Claude Opus 5.5 and Claude Fable 5.2 (14 Dec) | Claude Opus 5.5 and Claude Fable 5.2 (14 Dec) | Claude Opus 5.5 (16 Dec, this tree) |
| Unit arms, CI per commit | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 |
| Shape round on the final tree | GPT 6.3 Astra | GPT 6.3 Astra | GPT 6.3 Astra | GPT 6.3 Astra | GPT 6.3 Astra |
| PR text (`prose_writer.py`) | Claude Fable 5.1 (after the priority verdict) | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 | Claude Fable 5.1 |
| Cut-only round and reader test | GPT 6.3 Astra (2 rounds) | GPT 6.3 Astra (2 rounds) | GPT 6.3 Astra | GPT 6.3 Astra | GPT 6.3 Astra |
| Decision, facts, proof README, push notes, item | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 |

The earlier councils of 14 Dec (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5) are in each item's `models.review`. `council.py` accepts a critic's answer only when the model that answered is the one asked, so the GPT rows are not fallbacks.

## style-check warnings, one sentence each

- Bodies: #1000 W12 and S6 (cut text: whose rules are cloned, and the semicolon of the limit sentence); #1015 S6 (the opening sentence carries attacker, control and boundary, as its fact sheet requires); #1029 S6 and W12 (same opening; "the stubdomain's interface" is the cause in one clause); #1032 `lead` (the attacker's opt-in action, a paranoid restore, is the precondition and has to be in the first sentence); #1036 W12, S6 and T6 (cut text the round may not rewrite, the shown result kept whole, and the merge order with #999). Each round's `RESPONSES.md` has the full answer.
- Shapes: #1015 `test-copy` (the new integration test repeats the set-up of its three siblings, as that file does); #1029 `size` and `prod-copy` (31 of the 54 changed lines are the existing loop re-indented, and the repeated block is the existing `fire_event` call); #1032 `old-tests` (black splits `test_001`'s tag tuple once the new tag joins it); #1000 and #1036 none.
- Commit messages: 0 failures and 0 warnings on all eleven commits.
- Proof READMEs: `models-line` and S6 on the `Models used:` line of all five (the per-step list belongs on the proof page); #1036 also W11, S6, S11 and W12 in its method and file sections, which name the logs and files a reader opens.

## Left for the orchestrator, not folded in

- QubesOS/qubes-issues#11372 asks for firewall and tags. Once #1015 is updated, the issue text should say the firewall half is fixed at hand-out time.
- QubesOS/qubes-issues#11318 still carries `[sec:high]` in its title; the priority judge's verdict moves it to `[sec:mid]` together with #1000 (an issue edit, not part of this lane's items).
- Tracker notes still open: `TRACKER-NOTE-api-internal-suspend-test-order.md` (on `main`, `test_001_suspend_post` depends on the file `test_000` writes), the client's handling of `backup-restore-` tags (limit of #1032), tags of preloaded disposables and discarding one that is still starting (#1015), and the timer of a removed disposable (#1000).

## Maintainer replies (16 Dec, after the PR items)

| thread | question | answer | queue item | models |
|---|---|---|---|---|
| [#1000 review comment 4946685083](https://github.com/QubesOS/qubes-core-admin/pull/1000#discussion_r4946685083) (ben-grande, 13:34Z) | "`isinstance`?" on `qubes/vm/dispvm.py:655` | The line compares rules, not types (`Firewall.__eq__`, `Firewall(self)` loads from disk), and the reply offers to spell out `.rules`. No code change. | `RESUBMIT-V3-core-admin-PR-1000-reply-ben`, reply, council round 1 clean | facts: Claude Opus 5.5; text: Claude Fable 5.1; cut: Gemini 4 Neon |
| [#1029 comment 7773044561](https://github.com/QubesOS/qubes-core-admin/pull/1029#issuecomment-7773044561) (ben-grande, 13:54Z) | "Interested in doing that?" (the real fix in libxl and the stubdomain) | Yes to a separate qubes-vmm-xen-stubdom-linux PR tested end to end; we can't send patches to xen-devel, so he chooses between a xen-devel report without a patch and a qubes-vmm-xen patch. Sized in `PR-1029/reply-ben/FACTS-libxl.md`. | `RESUBMIT-V3-core-admin-PR-1029-reply-ben`, comment, council round 1 clean (7 cuts taken) | source reading and facts: Claude Opus 5.5; text: Claude Fable 5.1; cut and reader: GPT 6.3 Astra |

style-check --kind reply on the #1029 reply: 0 failures, 0 warnings. Neither the stubdomain nor the libxl change has been started: they wait for ben's answer, and `TRACKER-NOTES.md` holds the plan for the follow-up lane (where each change goes, the PCI precedent in libxl, the gateway channel the stubdomain needs, and the test arms). No VM or throwaway qube was started in this session.


## Resume 16 Dec 14:08-14:25 UTC: #1000 revision after ben-grande's ".rules / Firewall.save" comments

skills loaded: qubes-code-quality (repo guide qubes-core-admin.md), qubes-description-quality 2026-12-16T14:12Z. Lane model this run: Claude Opus 5.5 (PI_MODEL=claude-opus-5-5).

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #1000 | rewrite of one line: compare `.rules` in dispvm.py; Firewall.save() left as is | 99466c34 fix, 9c1a42fd tests; tree 4a031e1883fe | 26 insertions, 2 files -> 26 insertions, 2 files | CI commands per commit in the Fedora 41 container: failing ids identical to base (50); pylint, mypy, black 0; new test fails on base, passes on head (PR-1000/rules/ci.md) | r3 still holds: behaviour identical (Firewall.__eq__ compares .rules) | RESUBMIT-V3-core-admin-PR-1000-rules (pr-revision) and RESUBMIT-V3-core-admin-PR-1000-rules-reply (reply, in_reply_to 4946685083, depends_on the revision) |

Why not inside Firewall.save(): Firewall._expire_rules() (qubes/firewall.py:510-515) calls load() and then save(); an expired rule still compares equal (Rule.__eq__ uses api_rule, None after expiry), so the skip would leave expired rules in firewall.xml and never fire firewall-changed. Shown by a scratch run (PR-1000/rules/FACTS-save.md, expire_demo.py). The body has no sentence about the comparison, so it is unchanged.

Councils: shape RESUBMIT-V3-core-admin-PR-1000-rules-shape round 1, GPT 6.3 Astra, ship, 0 blocking; reply RESUBMIT-V3-core-admin-PR-1000-rules-reply round 1 (cut-only), GPT 6.3 Astra, clean. RESPONSES.md in both round dirs.
style-check: shape 0/0, commit-msg 0/0, reply 0 failures and 2 W11 warnings (identifiers are the answer to his code question; RESPONSES-reply.md).

Models: .rules change, FACTS-save.md, scratch check, CI, queue items: Claude Opus 5.5. Fix and test commits otherwise from Claude Fable 5.2 (14 Dec). Reply text: Claude Fable 5.1 (prose_writer.py). Shape and cut reviews: GPT 6.3 Astra.
The #1029 reply to ben (RESUBMIT-V3-core-admin-PR-1029-reply-ben) was already queued by the previous run and is unchanged.
No VMs or labs were started in this run.


## Resume 16 Dec 17:08-17:45 UTC: the two pre-judge holds, after the lab-host outage

Lane model this run: Claude Fable 5.1 (`anthropic/claude-fable-5-1`, chosen by the writer gate at 17:08Z; the session moved to `ai-gateway-anthropic/claude-fable-5-1`, the same model on another route, after a provider failure at about 17:14Z). No Gemini or GPT answered any step of this run. Skills: qubes-description-quality (D6 row 12 and `tools/style-check`) read at 17:22Z; no repository file was edited and no prose for the writer was produced, so no repository guide was needed.

What the outage did. From about 15:20Z to 16:54Z no AWS host answered from aws2 (`PENDING-AWS.md`). The lab host came back with this lane dir and the queue restored from a backup (every file dated 16:54Z): the council rounds of 15:02-15:08Z had survived, but the restore dropped every `.bundle`, `.log`, `.raw`, `.pcap`, `.png` and `.sha256` under the lane dir, among them the bundle of the open item `RESUBMIT-V3-core-admin-PR-1000-rules` and the 1036 proof logs. Put back from the copies on aws2: the rules bundle (sha256 `7e61f987db1d...` as the item records; head 9c1a42fd, tree 4a031e18, parent 99466c34 checked by fetching it into the lane's checkout), the five bundles of the done items (each sha256 equal to its item's `bundle_sha256`), and the proof-folder logs and captures (`rsync --ignore-existing` from the aws2 mirror, nothing newer overwritten). After that, no open item in the whole queue lacks a planned file (read-only check over `items/`, 17:38Z). `RESUBMIT-ATTRIB/attribution.json` is also gone from the lab host after the restore; only `attribution-v1.json` (which has no finding or patch model for #1000) and `DEEP-ATTRIB.md` remain, and the latter names the same models as the entry quoted in `PR-1000/rules-attrib/CONTEXT-attrib-r3.md` section 3.

### Hold of 14:32Z on RESUBMIT-V3-core-admin-PR-1000-rules: answered

| point of the hold | done |
|---|---|
| models record from attribution.json | 15 keys, one per step, from the attribution entry for this PR (`PR-1000/rules-attrib/models1000.json`): finding Gemini 4 Carbon; verification Kimi K3 and Claude Opus 5.5; replaced first commit Claude Opus 5.5 and Gemini 4 Carbon; replaced first PR text Gemini 4 Carbon, edited by Claude Opus 5.5; patch Claude Fable 5.2 with the `.rules` line by Claude Opus 5.5; text Claude Fable 5.1 with the cut-only round by GPT 6.3 Astra; reviews GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5; live test Claude Opus 5.5 and Claude Fable 5.2 |
| let models_step.py republish the page | the item's `proof` points at `proof-for-publish/QubesOS__qubes-core-admin__1000-r3/` with `proof_author_lane` set, so proof_step.py republishes the folder once this STATUS reads `done` and models_step.py appends the per-step table; the page itself has no model line (plan decision 3). The page says the 14 Dec live test ran the earlier form of commit 1 and that the shipped form decides the same way by `Firewall.__eq__`, gives the shipped tree 4a031e18, and carries the revision's `commits.patch` and `ci.md` plus `merge-tests.txt`. `style-check --kind issue`: 0 failures, 0 warnings |
| re-point the body's proof link | the permalink became `PROOF_URL` (once); the pipeline fills it |
| no other change, same tree | code, commits, tree 4a031e18 and title unchanged. One sentence changed beyond the link: the closing disclosure now names the models, because style-check's rule of 16 Dec (D6 row 12, in the tool since 16:19Z) FAILs a PR body whose last sentence names none, and nothing goes out with a FAIL. The sentence is the lane's own, from the models record (the brief: "one sentence that you add from your records, never the writer"); `PR-1000/rules-attrib/PLAN.md` decision 4 records the options. `style-check --kind pr-body`: 0 failures, 3 warnings, one sentence each below |

The council for the plan (`COUNCIL/RESUBMIT-V3-core-admin-PR-1000-attrib`, critic GPT 6.3 Astra) ran its three rounds before the outage; round 3 blocks on points that need the orchestrator (a live re-run of the revised package, body changes beyond the link), recorded in the item's notes and in `PR-1000/rules-attrib/RESPONSES-round3.md`. No fourth round was run. The item file (17:20Z) is newer than its hold verdict (16:54Z), so the pipeline judges it again.

WARNs on the body: W12, two possessives in the cause paragraph, and S6, the semicolon in the migration sentence, are in the text the 06:30Z verdict accepted and stay as posted; S6 long_sentence on the disclosure, which the rule requires to be one sentence and which names every model the record has.

### Hold of 14:12Z on RESUBMIT-V3-core-admin-PR-1029-reply-ben: superseded, not requeued

The orchestrator held the item again at 17:01Z for a different reason: marmarek's comment of 15:27Z insists on the proper libxl and stubdomain fix, and the proper-fix brief rewrites this reply. The two inline replies the first hold asked for were posted at 14:53Z (`#discussion_r4947856162` on `net.py:622`, `#discussion_r4947852989` on `app.py:2052`; done records restored from ACTIONS.md). ben-grande answered both at 15:00Z and 15:13Z with new requests (the commit message should say PV drivers unplug the card at boot; integration tests for a plain and a Windows HVM; move `detach_network()` to `property-set:netvm`), and marmarek's comment answers our channel question (upstream preferred, a parallel qubes-vmm-xen PR is fine). All three are in `TRACKER-NOTES.md` with what they imply, for the proper-fix lane; nothing of that work was started here.

### The other PRs

ben-grande's review of #1015 (13:39Z) has two observations ("Looks alright." on `dispvm.py:627`; the empty-rule test works "because the default is not empty" on `tests/vm/dispvm.py:1196`) and no question or request, so no reply is owed. #1032 and #1036 have no comment by a person. The items of #1000, #1015, #1029, #1032 and #1036 are done (pushed 07:26-08:16Z); `RESUBMIT-V3-core-admin-PR-1000-rules-reply` waits on the rules revision.

### VMs

None started in this run. The only lab of this lane, `lab-rv3ca` on e2e1, was removed at 04:37:27Z (`proof-for-publish/QubesOS__qubes-core-admin__1036-r3/logs/remove-lab-rv3ca.log`: qemu stopped, `/srv/e2e/lab-rv3ca` removed, `ls /srv/e2e` without it). e2e1 did not answer ssh from aws2 at 17:30Z (connection timed out, like aws3 and aws4 earlier today), so the list could not be read again.

### Models used in this run

Survey, record checks, bundle verification, the models record, the proof-folder update, the PLAN addendum, the disclosure sentence and this summary: Claude Fable 5.1. Nothing else was written; no council or prose_writer run was started.


## Hold of 18:13Z on RESUBMIT-V3-core-admin-PR-1000-rules (answered 16 Dec 18:38 UTC)

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #1000 | keep (body corrected only) | 2, unchanged (head 9c1a42fd, tree 4a031e18) | 2 files, +26 / 2 files, +26 | unchanged, CI per commit as base | tracker f85ca0e2, proofs/QubesOS__qubes-core-admin__1000-r3 (unchanged) | items/RESUBMIT-V3-core-admin-PR-1000-rules.json, updated in place, "priority": "maintainer" |

- Point 1: no live re-run, as decided; the text attributes the live test to the earlier form and gives the Firewall.__eq__ reason.
- Point 3: fixed in the fold sentence and the after-fold title.
- Points 2 and 4: run details and CI results moved into the bold Testing and verification fold; the visible grounds keep one clause of what was shown ("The bypass was shown for pings on Qubes OS 4.3.2."). Plain folds quote the run script's lines with verbatim log output (31 lines checked by script) and the CI summary and exit codes per commit.
- Point 5: accepted as is.
- Councils: plan RESUBMIT-V3-core-admin-PR-1000-rules-body-plan rounds 1-3 (round 3 blocking on two fold-evidence points, both fixed before writing; named in the item notes for the orchestrator); cut-only prose round RESUBMIT-V3-core-admin-PR-1000-rules-body round 1 clean (9 cuts, 0 open points).
- style-check pr-body: 0 failures, 2 warnings. W12: possessives on a qube and a person, allowed by the skill, kept so nothing changes after review. S6: the disclosure must be one sentence.

Models for this step: plan, fact sheet, checks and item update by Claude Opus 5.5 (this session); text by Claude Fable 5.1 (prose_writer.py, writer.log); plan rounds 1-3 and the cut-only round by GPT 6.3 Astra. No refusal fallback answered.
Files: PR-1000/rules-body/ (PLAN.md, FACTS.md, RESPONSES*.md, style-body.txt, writer logs, body-before-1813.md, ITEM-before-1813.json).
