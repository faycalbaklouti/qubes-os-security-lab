# IF8-qubes-core-admin-client-10313: held for spacing only (all quality gates passed, ready to post)

Item: new PR to QubesOS/qubes-core-admin-client for QubesOS/qubes-issues#10313 (`qvm-start-daemon` in an AudioVM gets a cached `xid=-1` when a qube starts, so that qube gets no audio). Judge: JQ-IF8, 2026-12-13, about 01:30 UTC. Nothing was posted or pushed.

## Decision

Not posted now, to space it out. The spacing facts are the same as for IF8-qubes-core-admin-client-10960: #547/#548 opened at 00:35 UTC, #546 yesterday, IF7-8188 scheduled for 2026-12-14T00:40Z, and IF8-10960 for 2026-12-15T00:40Z. None of our 9 open PRs in this repo has maintainer activity, and marmarek hasn't answered the user's 00:25 UTC question yet.

Re-queued as /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/IF8-qubes-core-admin-client-10313-spaced.json with not_before 2026-12-16T00:40:00Z, 24 h after the #10960 item. It comes second because only custom least-privilege policies hit it. If #10960 opens later than its slot, this one moves to 24 h after that. Release it earlier only if marmarek answers on Matrix that we should continue. Keep holding if any message from an ITL account asks to stop or slow down.

## Gates

- Gate 1, pass. The issue is open and unassigned, filed by a user (andrekwakernaak, 2025-10-11), labelled `needs diagnosis`, `C: core`, `C: audio`, `affects-4.3`. marmarek asked whether the AudioVM has `admin.Events` access, "crucial for proper cache invalidation". The reporter answered with a policy that allows `admin.Events` only for `+domain-start`, `+domain-stopped`, `+domain-shutdown` and `+connection-established` on audio-tagged qubes, plus `admin.vm.property.GetAll`. No maintainer has replied since, so the question is still open, and the PR body answers it. The timeline has no PR, commit or assignment, and no QubesOS PR mentions the issue. IF8 is the only claimant.
- Gate 2, pass (maintainer view). I checked the mechanism in the sources.
  - qubes-core-admin fires `property-reset:xid`, `:stubdom_xid` and `:start_time` right after the libvirt domain is created (before `domain-spawn`) and again in its `domain-stopped` handler. It never fires `property-reset:stubdom_uuid`.
  - The default `qvm/sys-audio.sls` policy grants `admin.Events *` for audio-tagged qubes, so default setups get these resets. The reporter's policy filters them out while GetAll caches `xid=-1` for halted qubes.
  - The client fix ties invalidation of the four runtime properties to the power events the dispatcher already handles, so the cache no longer depends on those resets.
  - The two events added to `POWER_EVENTS` match what qubesd reports at that moment. `set_power_state()` keeps `_power_state` at "Transient" from before `domain-pre-start` until just before `domain-start`, and `on_libvirt_domain_stopped()` sets "Halted" before `domain-stopped` fires.
  - `POWER_EVENTS` has no users outside this repo (GitHub code search over QubesOS). It was made public by @ben-grande in 6543311 "Cache more power events", which left these two events out without a stated reason.
  - `qvm-shutdown --wait` still ends on `domain-shutdown` (events/utils.py), so a cached "Halted" at `domain-stopped` doesn't shorten any wait.
  - The change is 14 lines plus two tests. I first questioned the `POWER_EVENTS` extension as scope creep. I kept it because it is consistent with qubesd and contained to this repo, and the body now explains it in one sentence.
  - The test sits in `TC_10_FeatureTagEvents`, a class named for feature and tag events. That is a naming nit and doesn't block.
  - Overlaps: `git merge-tree` finds new textual conflicts with #333 (@ben-grande) and #538 (hippalectryon-0) in app.py and events/__init__.py. Both branches still carry an old copy of the commit that added `POWER_EVENTS` (identical blob d258186..16cd030), and their own changes don't touch these lines, so a rebase of either removes the conflict. No new conflict with our #541 (power-state cache) or any other open PR.
- Gate 3, pass. The live before/after ran on Qubes OS 4.3.2 (nested lab, dom0 boot_id b654d481) with a Fedora 44 AudioVM using the reporter's policy and a regular AppVM that was halted when the daemon started. Before, stock 4.3.36 logged `Skipping AUDIO start: invalid XID (-1)` (real xid 14) and recorded `peak=0 nonzero=0`. After, the change ported to release4.3 logged `Starting AUDIO` with `pacat-simple-vchan -l 25` and recorded `peak=14999 nonzero=173636`. R1 restarted the AppVM (new xid 26): the old pacat stopped, a new one started and audio worked.
  - Caveat: release4.3 has no `POWER_EVENTS` list or `TC_10_FeatureTagEvents`, so the live build carried a port of this change, not this exact commit, and IF8 didn't keep that port or the RPMs. The body says so plainly. On main the change is covered by the tests and my rerun.
  - My rerun on aws4 (/srv/qubes-lab/runs/completion-20261212/JQ-IF8/evidence/recheck-aws4/): the published patch matches the lane's (sha256 59869228...). `git am` on main gives tree 2ca5c23d33247403ef08c9c1be411ed306bc2428, author and committer faycalbaklouti noreply. With main's code the new test fails for all six events while the keep-test passes; with the fix both pass. The full suite with CI's command under xvfb-run gives 892 OK on main and 894 OK with the change. pylint 4.2.0 shows the same messages as on main. Cherry-picking to release4.3 conflicts in app.py, events/__init__.py and tests/events.py.
- Gate 4: same check as for #10960 (01:13:58Z and 01:27:22Z): no `:invisiblethingslab.com` message after 2026-12-13 00:25 UTC, and the logger was running.

## Priority: [bug:low] (lane planned [bug:mid])

Only a hand-written least-privilege `admin.Events` policy that leaves out the `property-reset` events (and allows GetAll) hits it. The default sys-audio policy gets the resets. Allowing those events in such a policy should avoid it too (untested). One user reported it, more than a year ago, and there is no security impact. The issue's `P: default` comes from the bug template.

## Title and body changes

- Title: only the suffix changed, `[bug:mid]` to `[bug:low]`.
- The lead was rewritten in plain words: who hits it, what the daemon logs, and why disposables work.
- The cause paragraph now walks through GetAll caching `xid=-1`, qubesd's `property-reset:xid` being what clears it, and the reporter's policy filtering it out. It adds that the default sys-audio policy gets these resets, which is what marmarek's question was about.
- The fix paragraph explains why `domain-spawn` and `domain-stopped` join `POWER_EVENTS` (qubesd's own state at those events). The claim "stubdom_uuid stays stale everywhere" is cut down to one sentence that is true: qubesd never resets it.
- The Tested paragraph states that the live run used a release4.3 port and drops "KSM on at L0" and the `if8fix2` tag from the visible text.
- The table loses the dom0 cache row, whose stock side was never run live (the before log's dom0 section is empty). The restart row's stock cell now says "not run" instead of "Stale XID", which nothing observed.
- The before fold loses that empty trailing section header. The after fold gets a one-line, neutral description of R2: its script wasn't kept, so I describe only what it printed. The unit fold has pylint's tables replaced by the rating line and the full-suite counts added.
- The untested scope names HVM qubes, and the release4.3 sentence says the commit doesn't cherry-pick and offers a release4.3 PR.
- Kept: the key-lines block, the verbatim traces, `Fixes QubesOS/qubes-issues#10313`, and `Written with AI assistance.` last.

## Ready to post

- Title: /srv/qubes-lab/runs/completion-20261212/JQ-IF8/planned/pr-10313-title.judged.txt
- Body: /srv/qubes-lab/runs/completion-20261212/JQ-IF8/planned/pr-10313-body.judged.md (20,723 bytes, 3 balanced folds).
- Commit: IF8's unsigned dfa52512 in /srv/qubes-lab/runs/completion-20261212/IF8/patches/fix2-10313-main.patch. Apply it with `git am` on main 9bd168a, committer faycalbaklouti noreply. Check tree 2ca5c23d33247403ef08c9c1be411ed306bc2428, sign with C639016166787AC6 (`git commit --amend --no-edit -S`), and check the tree again. Push to branch fix/events-invalidate-runtime-properties and open against main.
- Before posting, re-check: the issue is open with no PR and no new maintainer reply that changes the diagnosis; upstream main and `POWER_EVENTS` are unchanged (otherwise rebase and rerun run.sh); spacing; the Matrix inbox.

## Backport

No release4.3 PR, and the body offers one. If a maintainer asks for it, port the change again (it conflicts on release4.3) and rerun the AudioVM check before pushing, because the earlier port was not kept.

## What unblocks it

Time (not_before 2026-12-16T00:40Z, or 24 h after the #10960 PR actually opens), or marmarek saying in the status room that we should continue.
