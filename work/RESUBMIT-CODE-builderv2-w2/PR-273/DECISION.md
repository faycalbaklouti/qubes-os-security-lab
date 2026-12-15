# QubesOS/qubes-builderv2#273: decision

Decision: **withdraw**. Close #273 with one short comment that points to #275. No code is rewritten or pushed.

Written by Claude Opus 5.5 (lane RESUBMIT-CODE-builderv2-w2, 15 Dec 2026; the writer gate chose Opus 5.5 while Fable 5.2 access is constrained).

## State, read on 15 Dec 2026 between 13:40 and 13:50 UTC

| Item | State | Source |
|---|---|---|
| #273 (ours) | open, head `988b6b6a5ebef0d3127759fd134e6ab34536e525` on `12fc331`, one commit changing `qubesbuilder/plugins/installer/Makefile` (+3 -1); no review, only the Codecov comment | anonymous API `pulls/273`, GitHub snapshot of 13:06 UTC |
| #275 (fepitre) | open, not merged, head `7821487e2ee879810172543fb7e29aaa73eb45ed` on `12fc331`: `4a983213` "installer: verify templates cache signatures" and `7821487e` "tests: add installer template signature tests"; body: "Supersedes https://github.com/QubesOS/qubes-builderv2/pull/273", "Closes https://github.com/QubesOS/qubes-issues/issues/11391" | anonymous API `pulls/275`, `git ls-remote` refs/pull/275/head |
| `main` | `12fc331b832e7384ceeba902a2af6978464857cc` (1 Dec), so the fix is not merged | `git ls-remote` refs/heads/main |
| qubes-issues#11391 | open (state_reason `reopened`): fepitre closed it on 14 Dec 12:49 UTC by a commit in his fork (`b462830d`) and reopened it on 15 Dec 10:05 UTC ("It should have never closed the issue while wrongly closing PR on my repo"); labels `C: builder`, `P: major`, `security`, `needs diagnosis`, `pr submitted`, `affects-4.3` | anonymous API issue and timeline |

The orchestrator's note named commit `b462830d`; #275 now carries the same change as `4a983213` (the fork commit that closed the issue by mistake). Either way, `main` doesn't have it.

## Why withdraw

1. A maintainer replaced our PR with his own implementation and said so in its body ("Supersedes #273"). The repository guide lists this as the usual end of such PRs ("a maintainer implemented a different design", #150 and #250, #233). Leaving ours open only adds a superseded PR to the review queue (ben: "Less PRs, but more quality").
2. Reworking #273 toward #275 would compete with a maintainer's open PR on the same code (`qubes-maintainer-review` 0b.3), and the orchestrator's note says not to rework or force-push it.
3. Nothing is lost: the finding, the proof and our patch stay in the tracker (`proofs/QubesOS__qubes-builderv2__273/`), and fepitre can reopen #273 if he wants it.
4. The code on #273 was written by Gemini 4 Carbon (`RESUBMIT-ATTRIB/attribution.json`: "Carbon adversarial verify ISO template sigcheck" wrote all 3 added lines of `988b6b6a`). Under the rules of 14 Dec it would need a rewrite by Fable or Opus before going out again; withdrawing makes that moot.

## What the comment says, and doesn't

One sentence that #273 is closed in favour of #275, then the disclosure line. It doesn't say the fix is merged (it isn't), doesn't recap the PR, and doesn't comment on #275's code (no unsolicited review). It goes on #273 only, not on #275 or #11391.

## Related queue items

`SEC-KIND-SWEEP-20261214-QubesOS-qubes-builderv2-273` and `SEC-KIND-XFAM-QubesOS-qubes-builderv2-273` (retitle #273 to `[sec:high]`) are held as "do not apply" by their judge (`held/*.md`). Closing #273 makes them moot; this item doesn't touch them.

## No shape round

No tree ships for #273, so there is no patch or shape round; the council ran on the plan and on the comment (records under `COUNCIL/RESUBMIT-CODE-builderv2-w2-273/`).
