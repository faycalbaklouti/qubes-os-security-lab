# Round 4 (patch), RESUBMIT-w2a-PR1011: answers

Written on 15 Dec 2026 by Claude Opus 5.5, the lane's writer while Fable 5.2 access is constrained.

Round 4 judged commit ac9afc58 (tree 6ac8737048fed14eda851b9e87b47ac9f9fced37). Result: incomplete. GPT 6.3 Astra
gave the only valid critique (0 blocking points, "ready after the non-blocking changes"); Gemini 4 Neon and
Gemini 4 Carbon timed out after 900 s without a review. So round 4 counts as not done, and round 5 repeats it
on the commit below.

`git diff --shortstat a9419362` before and after this round: `2 files changed, 51 insertions(+)` both times.
Only the commit message changed. The new commit is 93780d0352560a44733e534b865f9e39a760c9f2, with the same tree
6ac8737048fed14eda851b9e87b47ac9f9fced37 and the same parent a9419362; `git diff ac9afc58 93780d03` is empty.

## GPT 6.3 Astra

No blocking points. Its non-blocking points, in order:

1. Keep the single `domain-pre-start` handler beside `on_pre_spawn`. Agreed; no change.
2. One pass over `connected_vms`, `self` skipped, `None` excluded, both address families, power state checked
   only on a match. Agreed; no change.
3. `QubesVMError` with the net qube's name. Agreed; no change.
4. One numbered test in the existing fixture with sequential asserts. Agreed; no change.
5. R5 and R5c: a refused refill is the intended consequence; add a clause to the PR text, state that on the
   4.3.53 backport the refused refill stayed halted in the preload list, leave preload bookkeeping out, and don't
   claim main's behaviour. Accepted for the PR text (FACTS.md); no code change.
6. Keep the simultaneous-start limitation visible and distinguish 4.3 from main. Accepted for the PR text.
7. The dropped checks on live `ip`, `ip6`, `netvm` and `default_netvm` changes contradict our 11 Dec answer on
   QubesOS/qubes-issues#11365; correct it in the reply. Already planned (FACTS.md, text 2).
8. Commit opening (W1, W9, T1). Split:
   - Lead with the effect instead of the mechanism: accepted. The body now opens with what happens to the
     running qube's rules, then says where the netvm keeps them.
   - "net qube" instead of "netvm": rejected for the commit message. The repository's own commit messages use
     "netvm": 38 mentions in people's commits since Dec 2024 and 0 of "net qube" (`git log --since=2024-12-14
     --no-merges` on main; for example Ben Grande's "Fix deferred netvm detachment" and Marek's "Add tests for
     changing netvm"). The repository guide says the guide's commit conventions win (qubes-code-quality C0.0,
     C2.1). The PR text, which users read, says "net qube".
9. "This happens, for example, ..." hides the action (W2, S3): accepted. Now: "For example, a clone keeps the
   manually set IP of the original qube."
10. The disposable sentence leaves out the shared net qube: accepted. Now: "Disposables inherit a manually set IP
    from their template, so a second one can't start on the same netvm while the first runs."
11. Keep traces and disclosure in the PR, name the live package as a 4.3.53 backport, report the same 50 storage
    failures on both trees, and fold the logs. Accepted for the PR text; the commit stays without them.

`style-check --kind commit-msg` on the new message: 0 failures, 0 warnings; two [low] INFO prompts on passives
whose subject is the topic ("before storage is started and firewall rules are written"), which S3 allows.

## Gemini 4 Neon, Gemini 4 Carbon

Both timed out (900 s) with no review: not done. Round 5 gives them a shorter context: the patch, a short note on
what changed since round 3, these answers, the unit arms, CI's results and the patched arm of the live run.
