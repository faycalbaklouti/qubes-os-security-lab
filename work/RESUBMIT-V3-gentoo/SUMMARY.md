# RESUBMIT-V3-gentoo: QubesOS/qubes-gentoo#41 brought to the 15 Dec standard

| PR | keep or rewrite | commits | diff before and after (against `b166e17`) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-gentoo#41](https://github.com/QubesOS/qubes-gentoo/pull/41) `[sec:low]` | rewrite, narrowed to the eclass security fix | 3 (`e122cb9`) to 1 (`08a4d7e`, tree `3a34d48e`) | 2 files, +81/-32 to 1 file, +8/-2 | no test suite in the repository; Portage end to end in a gentoo-minimal qube on Qubes OS 4.3.2 and a Gentoo stage3 container: stock accepts the moved tags, the fix refuses them, the revert accepts them again; regression and live builds unchanged | `proof-for-publish/QubesOS__qubes-gentoo__41-tagcheck-20261216/` (to be published; body has `PROOF_URL`) | `JUDGE-QUEUE/items/RESUBMIT-V3-gentoo-PR-41.json` (`pr-revision`) |

## What changed and why

- The old head's code was written by Gemini 4 Carbon (RESUBMIT-ATTRIB/attribution.json, lane L8-e2e-build-boot), so I rewrote it in this lane. Details are in PR-41/DECISION.md.
- The fix lives in the owner, `qubes_verify_sources_git()`. It looks only at tags on the checked-out commit, and for a release it requires the signed name inside the tag object to equal the requested tag. The old head's temporary keyring, its five copies of the cleanup and its extra diagnostics are gone.
- The two ebuild commits are no longer in the PR: the gentoo-minimal net qube support and the `/etc` cleanup fix. Both are non-security, and both were found by code analysis with no user report. They live in `TRACKER-NOTE-gentoo-net-qube.md`, with their diff and the 12 Dec proof.
- Council round 1 raised a pre-existing, untested lead: the trust check ignores `git verify-tag`'s exit status. It went to `TRACKER-NOTE-gentoo-eclass-exit-status.md` instead of into the PR.
- The title becomes `qubes.eclass: check the signed release name on HEAD [sec:low]`, and the body is new (prose_writer.py, then a clean prose round). No reply, since nobody commented on or reviewed #41.

## Council record

| Item and round | Kind | Critic | Result |
|---|---|---|---|
| RESUBMIT-V3-gentoo-PR-41 round 1 | plan | GPT 6.3 Astra | blocking, 4 points, all answered in RESPONSES.md |
| RESUBMIT-V3-gentoo-PR-41 round 2 | patch | GPT 6.3 Astra | clean (message rewording taken) |
| RESUBMIT-V3-gentoo-PR-41 round 3 | shape | GPT 6.3 Astra | ship, tree `3a34d48e68638974edfc95607c21bf510a1679ee` |
| RESUBMIT-V3-gentoo-PR-41-body round 1 | prose (body and title) | GPT 6.3 Astra (cut and reader) | clean |

What I changed after the prose round's cuts, as RESPONSES.md records:

- Restored the "what was shown" ground. Without it the security-grounds check failed.
- Restored "still" for live ebuilds.
- Deleted one skimmed sentence that held no required fact.
- Cut one clause whose claim the proof page shows only under a condition.

## Models used, per step (from transcripts and attribution.json)

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (audit session of 11 Dec; attribution.json entry of QubesOS/qubes-issues#11387, the issue this PR fixes; the PR's own entry says unknown) |
| verification | Claude Opus 5.5 (L8-e2e-build-boot, 12 Dec, old head); Claude Opus 5.5 (this lane, 16 Dec, new tree) |
| code | Claude Opus 5.5 (this lane; transcript `/srv/lanes/RESUBMIT-V3-gentoo/out.jsonl` on aws2, every assistant message `claude-opus-5-5`, no fallback) |
| review | unknown before 16 Dec; GPT 6.3 Astra (council rounds 1-3 and the prose round) |
| text | Claude Fable 5.1 (prose_writer.py), cuts by GPT 6.3 Astra, restorations and the disclosure sentence by Claude Opus 5.5 |
| proof page | Claude Opus 5.5 (this lane) |
| kind judgement | GPT 6.3 Astra with Gemini 4 Neon fallback (SEC-KIND-SWEEP, 120 and 215 messages); Claude Opus 5.5 (SEC-KIND-XFAM); unchanged here |

## Checks (style-check)

| Text | Result |
|---|---|
| commit message | 0 failures, 1 warning |
| branch shape | 0 failures, 0 warnings |
| PR body with title | 0 failures, 0 warnings |
| proof README | 0 failures, 0 warnings |

Answer to the one warning (WARN prefix `qubes.eclass:`): this follows Gentoo's `<name>.eclass:` form, since an eclass has no `category/package` prefix. The maintainer's own eclass commit (`271ed79`) used a topic prefix as well.

All 35 lines in the body's code blocks are verbatim in the published `template-run.log`. No file in the proof folder matches the tracker's `.gitignore`.

## For the judge and the orchestrator

- The queued issue edit `RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11387` was written against the old head, and two of its lines go stale once this revision is pushed:
  - "The PR also covers the `gentoo-minimal` net qube problem." is no longer true.
  - Its `e122cb9` result line now prints `die: Signature verification failed!`, and the upstream tag is accepted only when checked out. `push.md` has the details.
  - This lane didn't touch that item.
- Duplicates: none. #41 is our own PR (tracker `docs/submissions.md`), and the judge queue holds only its two applied kind items for it.

## Cleanup

- Throwaway qube `e2e-rv3gentoo-portage` on perf3bm: created 04:12Z, removed 04:15Z, both logged in `/root/e2e/SWAP.log`. No dom0 package, policy or global setting changed. KSM was off in that dom0.
- The podman containers on aws2 are removed, and the portage image is unmounted.
