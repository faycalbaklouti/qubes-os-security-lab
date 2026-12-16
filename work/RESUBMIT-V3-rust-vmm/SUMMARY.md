# RESUBMIT-V3-rust-vmm: SUMMARY

Writer and lane model: Claude Opus 5.5 (`anthropic/claude-opus-5-5`; Fable 5.2 access constrained). Every assistant message in this lane's transcript (aws2 `/srv/lanes/RESUBMIT-V3-rust-vmm/out.jsonl`) is Claude Opus 5.5, with no refusal fallback.

| PR | keep or rewrite | commits | diff before and after (`--shortstat` vs `os-handle`) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/rust-vmm#1](https://github.com/QubesOS/rust-vmm/pull/1) | rewrite (old code by Gemini 4 Carbon) | 1 -> 7 (6 fixes, then 1 tests-only commit) | 4 files +337 -46 -> 3 files +185 -38 (fixes +74 -38, tests +111) | 6 new unit tests: fail on base, pass on branch, each fails again with its fix reverted (5 of 6 fixes; the wrapping-arithmetic fix has no observable outside Miri). Every commit passes vm-memory `--all-features` and `--features xen,backend-bitmap`. Live on bare-metal Qubes OS 4.3.2, Xen 4.19.6, KSM off: stock and fixes-reverted crash or panic in 6 cases, branch passes all, guest sees the writes | `proof-for-publish/QubesOS__rust-vmm__1__rework/` (README.md + logs + harness) | `JUDGE-QUEUE/items/RESUBMIT-V3-rust-vmm-PR-1.json` (pr-revision, tree `39d6c238565bd47029e57145c600ebc5c8ff3639`, head `f013c2af`) |

## Council record

- `COUNCIL/RESUBMIT-V3-rust-vmm-PR-1`: round 1 plan (blocking, 8 points answered), round 2 patch (blocking, 4 points: 2 fixed, 2 rejected with evidence), round 3 shape on the final tree (ship, 0 blocking). Critic in every round: GPT 6.3 Astra.
- `COUNCIL/RESUBMIT-V3-rust-vmm-PR-1-body`: round 1 prose, cut-only, clean. Body = cut text byte for byte plus one restored sentence ("Ordinary mappings behave as before."), recorded in RESPONSES.md. An earlier one-word change ("code" -> "bug") was reverted on 16 Dec after the pre-judge hold, as ORCHESTRATOR-DECISIONS.md asks. Title = cut text, unchanged.
- Every round has its RESPONSES.md.

## Steps and models

| step | model |
|---|---|
| finding | unknown (DEEP-ATTRIB) |
| verification | Claude Opus 5.5 (earlier, L8-e2e-build-boot); Claude Opus 5.5 (this lane) |
| code (patch and tests) | Claude Opus 5.5, this lane |
| review | unknown (earlier); GPT 6.3 Astra (plan, patch, shape, prose rounds) |
| text (body) | Claude Opus 5.5 via prose_writer.py, cut by GPT 6.3 Astra; disclosure sentence by this lane |
| kind judgement | Claude Opus 5.5, bug:mid |

## For the judge

- Routing: the repository guide says general vm-memory bugs go upstream. The same bug is in rust-vmm main (rust-vmm/rust-vmm#221), but upstream requires a real-name DCO sign-off, so the fork PR was reworked as tasked. Withdrawing it is the orchestrator's call.
- No `Signed-off-by:` on the commits, and no reply (nobody reviewed or commented). Keep the PR a draft: Qubes OS 4.3.2 has no vhost-user Xen-grant frontend.
- On `os-handle` itself, clippy `-D warnings`, rustdoc, the Windows check, the non-xen feature sets, virtio-queue and Miri don't build. The branch adds no new findings (ci-base.log against ci-branch.log).
- Tracker note, not submitted: `PR-1/TRACKER-NOTE-safety-docs.md` (the `# Safety` docs of the `with_bitmap` constructors don't describe lazy mappings; this is on base and upstream).

## style-check WARNs answered

- Shape: `size` counts the inline `mod tests` as non-test code (the real non-test diff is +74 -38). `same-stmt` on `check_permanently_mapped()` is one helper with three callers by design. `MmapRange::initialized` is repeated in tests that were already on base.
- Body (run with `--repo QubesOS/qubes-gui-rust`, because `style_check.py` crashes on QubesOS/rust-vmm, which has no merged-PR stats): lead/T1 names the mapping mode because the bug exists only under it; W11 names the three public methods whose behaviour changes. Commit messages: no FAIL or WARN. Proof README: 0/0.

## Cleanup

The throwaway qube `rvmm-lane-grant` on perf2bm was removed after each run (count 0), along with the lane dir there. No nested lab was started.
