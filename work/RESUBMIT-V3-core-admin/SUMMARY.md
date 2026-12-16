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
