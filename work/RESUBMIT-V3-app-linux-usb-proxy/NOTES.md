# Lane notes: RESUBMIT-V3-app-linux-usb-proxy

Lane host aws2. Model: Claude Opus 5.5 (anthropic/claude-opus-5-5, PI_MODEL; the writer gate chose it while Fable 5.2 access is constrained). Transcript: /srv/lanes/RESUBMIT-V3-app-linux-usb-proxy/out.jsonl (every assistant message so far claude-opus-5-5).

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T04:44Z
guide read: qubes-app-linux-usb-proxy (references/repos/qubes-app-linux-usb-proxy.md) 2026-12-16T04:44Z

## Work log
- WORKING: RESUBMIT-V3-app-linux-usb-proxy - survey. GitHub snapshot (taken 2026-12-16T04:07:35Z) and anonymous API (2026-12-16T04:45:16Z): #65 open, head a6c13960, mergeable_state dirty (CONFLICTING), 0 comments, 0 reviews, no labels. qubes-issues#11379 open, 0 comments, labels P: default, C: usb proxy, needs diagnosis, pr submitted, affects-4.3.
- Lab clone /srv/qubes-lab/repos/qubes-app-linux-usb-proxy fetched: origin/main 9d4e53d72a82 (marmarek, 2026-12-15T03:50:56+01:00, Revert "Query attachments from cache", reverting fbe494a2). Nothing after it. fbe494a2: branches origin/main, origin/master only; tags mm_4591e95c, mm_9d4e53d7 only (no version tag, not on release4.3).
- AST comparison of core3ext.py functions (this lane): get_all_devices, on_device_list_attached, attachment, _load_interfaces_from_qubesdb, on_device_detach_usb are identical on v4.3.6, v4.3.8 and origin/main 9d4e53d; get_all_devices and on_device_list_attached differ on 4591e95 (the base #65 was written against).
- Earlier rework RESUBMIT-CODE-app-linux-usb-proxy-w2 (Claude Opus 5.5, 15 Dec) decided to withdraw #65 and close #11379 (plan council RESUBMIT-CODE-usb-proxy-w2-PR65, round 3 RESULT: clean, choice A) but wrote no comments, no STATUS and no queue item. Its EVIDENCE-65.md is reused (unit arms on aws4-lab-dom0, revert reason on #58); I re-checked the facts above myself.
- RESUBMIT-V3-ISSUES-qi-7 skipped #11379 (SKIPPED.md: bug gone upstream) and left the comment/close decision to the orchestrator. No queue item for #65 or #11379 exists in items, done, held or claimed.
- Attribution (RESUBMIT-ATTRIB/attribution.json, DEEP-ATTRIB): #65 patch a6c13960 written by Gemini 4 Carbon (26 of 28 added lines). Under the 14 Dec rule it could not ship without a Claude rewrite; withdrawing makes that moot.
skills loaded: qubes-code-quality qubes-description-quality qubes-submission-council clear-human-communication 2026-12-16T17:28:59Z; guide read: qubes-app-linux-usb-proxy 2026-12-16T17:28:59Z

## Resume 16 Dec 17:27 UTC: ben-grande's questions on #65 (Claude Opus 5.5)
- Read: #65 inline 4950078642 and review 6376499969 (ben, 17:16/17:20 UTC), marmarek 7770456718 (12:22 UTC), revert 9d4e53d of fbe494a, ben's merged PRs #56 (a0f4b05, a9dc337) and #58 (c607f41, fbe494a); #57 closed unmerged.
- Event map (FACTS-65-ben.md): domain-delete needs nothing (core-admin deletes only halted qubes, after domain-shutdown cleared both sides; scratch test shutdown-then-delete.log). Missing in fbe494a: frontend in the listed Port (the #65 bug), failed attach not undone, failed detach not undone.
- Tests test_031..033 in TC_30_USBProxy_core3: fail on 4591e95, pass with fixes (unit-arms.log). Duplication count: cache write per operation 1 on base, 1 on head (plus 1 rollback each, new behaviour).
- ben's other commits: a9dc337 AST-identical; c607f41 same usb.ids table (3423 vendors, 20464 devices); a0f4b05 no problem.
- Replies queued: JUDGE-QUEUE/items/RESUBMIT-V3-app-linux-usb-proxy-PR-65-ben-inline.json (reply, in_reply_to 4950078642) and -ben-comment.json (comment, post after the inline reply).

## Resume 16 Dec ~18:40 UTC: ben answered, continuation queued (Claude Opus 5.5)
skills loaded: qubes-code-quality qubes-description-quality qubes-submission-council clear-human-communication (in context from the earlier attempt; rules re-read in the brief) 2026-12-16T18:40Z
- ben 17:20 UTC (review 6376499969): fine to reopen and continue; 18:31 UTC on qubes-core-admin#855: take the cache events from #65. Orchestrator held -ben-comment (question answered) and reopened #65. #65 read anonymously ~18:40 UTC: open, head a6c13960, updated 18:36:41Z.
- Bundle re-verified in the checkout (prerequisite 9d4e53d = origin/main, head 59d32b4, tree 30078581, sha256 ec43f62c... same on aws2 and the lab host).
- mypy (CI command, mypy 2.5.0) clean on 9d4e53d and 59d32b4; mypy.log added to the proof folder, README got two sentences (also the proof of the revision; mypy line).
- Body: prose_writer.py ran on Claude Fable 5.1 (WRITER-OUT model=claude-fable-5-1), plan rounds 1-3 and prose rounds on it (COUNCIL/...-PR-65-cont-plan, ...-PR-65-cont-body). Comment -ben-comment-2: prose_writer on Claude Fable 5.1, reply round 1 clean (GPT 6.3 Astra), final = cut text.
- Queue items: -PR-65-cont (pr-revision, priority maintainer), -PR-65-ben-comment-2 (comment, depends_on -PR-65-cont).

## Continuation: queued 16 Dec (was: ready, not queued, waiting for ben's answer)
- Branch cache-restore on main 9d4e53d, bundle PR-65/cache-restore.bundle (origin/main..cache-restore):
  76f979f Query attachments from cache (ben's fbe494a cherry-picked unchanged, author Ben Grande)
  d6a5723 q-dev: list cached attachments with the backend qube (Fixes QubesOS/qubes-issues#11379)
  55f67c5 q-dev: undo the cache update when attach or detach fails
  59d32b4 q-dev: add tests for attachments listed from the cache
  head 59d32b42d2754887fd6c359dbb74dc1fa86131eb, tree 30078581ca317da59eab9275ae63d926fcf9a918; diff vs main: 2 files changed, 75 insertions(+), 16 deletions(-).
- Every commit passes TC_30 on its own (15/15/15/18); mypy clean; black output on the touched files equals black's output on the untouched base (black 26 vs the repo's older black); commit messages style-check 0/0; shape style-check 0/0.
- Shape council: round 1 (GPT 6.3 Astra) shrink, 1 blocking point (detach rollback must reuse the map it updated) fixed; round 2 ship on tree 3007858. Records: COUNCIL/RESUBMIT-V3-app-linux-usb-proxy-PR-65-cont/round-1, round-2.
- End to end, bare-metal perf3bm (Qubes OS 4.3.2, Xen 4.19.6, qubes-core-dom0-4.3.53, KSM off, boot_id 7824a2b8...): stock 4.3.6 works, cache-only 76f979f fails A-D, head 59d32b4 works in all four cases (e2e/v3-*.txt). LOCK taken, SWAP.log START/SWAP/END lines written, stock package restored with rpm -V clean, throwaway qubes e2e-v3usb-back/front removed (0 left), after both runs.
- If ben says "#65 brings the cache back": orchestrator reopens #65; a pr-revision item needs FACTS.md for the body, prose_writer --kind pr-body, a prose round, and the bundle above (branch fix/attached-device-backend-port, base main). Note the PR's base changed since a6c13960 (main is now 9d4e53d), so it is a force-push of a new history. If ben restores the cache himself: rebase d6a5723..59d32b4 on his commit, re-run the arms and the shape round on the new tree.
