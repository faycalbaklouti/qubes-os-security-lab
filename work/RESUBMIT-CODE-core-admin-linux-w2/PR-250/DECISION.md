# Decision: QubesOS/qubes-core-admin-linux#250, not handled in this lane (duplicate work)

Recorded on 15 Dec 2026 by Claude Opus 5.5 (this lane).

## Why this lane stops on #250
Lane RESUBMIT-CODE-core-admin-linux, whose brief lists only #254, is revising #250 as well, at the orchestrator's request (its PR-250/PLAN.md of 11:45 UTC: "the orchestrator asked to rebase on current main and rerun the vmupdate tests"). It has council rounds 1 and 2 (`/srv/lanes/council/RESUBMIT-CODE-core-admin-linux-250/`; round 2 blocking with 3 points), chose to inline the one-caller helper `_parse_progress()` (the same design as this lane's option B), and is running live arms on perf2bm with RPMs from main 2532b67 (SWAP.log NOTE START 14:27:54Z, throwaway templates test-upd-odd and test-upd-normal). Two lanes queueing two revisions of one PR would be a duplicate submission, so this lane queues nothing for #250 and leaves it to that lane.

## What this lane did on #250 before it found that (nothing was pushed or queued)
- PLAN.md and council RCALW2-250 round 1 (plan): incomplete, only GPT 6.3 Astra answered (3 blocking points), the two Gemini critics timed out. RESPONSES.md maps the points to the findings below.
- A prototype of option B on main 2532b67 (local scratch only, tree 5a1a4647, not queued): CI lint, mypy and 50 tests pass in a Fedora 45 image like CI; the 5 new tests fail on main, pass on the prototype and fail with its two commits reverted.
- Real progress feeds of the update agent (main's `vmupdate/agent`, unchanged) on real upgrades in containers (KSM on aws2, so only counts are used, no timing): `HANDOVER.md` and `feeds/`.

## Handover
`PR-250/HANDOVER.md` lists facts that answer the same three blocking points Astra raised (real-update benefit, whole-percent filtering, the GUI total), for the lane that owns #250.
