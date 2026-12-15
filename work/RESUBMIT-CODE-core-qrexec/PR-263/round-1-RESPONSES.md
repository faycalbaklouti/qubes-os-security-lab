# Round 1 (plan): responses

Author: anthropic/claude-fable-5-2. Critics: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5. Result: blocking, 4 points. All three chose option B for the code line. All three blocked on the plan's single test.

## Decision

Option B (`target_info['name']`, one changed line) with two tests in `TC_40_evaluate`:

1. `@default` request, `ask` rule, RemoteVM picked in the prompt (the case in qubes-issues#10914).
2. A request that names one RemoteVM while `allow target=uuid:...` resolves to another behind the same relay.

The critics differ on the second test: redirect by name (Opus), by UUID (GPT), or both in a `subTest` loop (Gemini). I take GPT's form. A redirect by UUID fails for every implementation the by-name redirect fails for, and it is also the one case that separates B from C (`{target}`), so the reason for reading the name has a test without a third copy of the expected answer. Evidence that maintainers test each case a fix names: bea8916b7b02 (Marek, "Fix handling default_target in ask action": 6 tests for the cases its message names) and qubes-core-qrexec#182 ("each new branch wants testing too"). Evidence for one case per test in this class: `test_087` to `test_089` and `test_120` to `test_134` have no loops; `subTest` appears only in the token and parser-line tests (lines 715, 871, 1237).

## Blocking points

| # | Critic | Point | Outcome |
|---|---|---|---|
| 1 | Gemini | One prompt test leaves the redirect claim and the name-for-UUID behaviour untested; C and an `@default`-only fix would pass | Accepted. Two tests as above. The UUID redirect test fails on the base (`+test2-remotevm2+`) and with C (`+uuid:...+`). Not taken: the `subTest` loop over name and UUID, for the reason under Decision |
| 2 | Gemini | The commit message drops the reason for the name and keeps sentences with S3, W1, W7, S6 and T6 problems | Accepted. The body is written again: what fails first, then the cause with `AllowResolution.execute()` as subject, then the change and why the name. No format primer |
| 3 | Opus | The second claim (caller names another RemoteVM) has no test, and it is the ground for `[sec:mid]` | Accepted, same change as 1. Not taken: keeping the posted `test_135` and `test_136` unchanged; the redirect test uses the UUID form so that one test covers both points, and the prompt test goes through `StringPolicy` (5 setup lines instead of 13) |
| 4 | GPT | B drops the only test that distinguishes it from C | Accepted, same change as 1 |

## Non-blocking points

Gemini:

- Header comments that restate the test: accepted, the new tests carry no comment, like `test_124` and `test_128` to `test_134`.
- black and pylint versions, vchan-socket: accepted and already done on `main`: black 26.5.1 leaves 43 files unchanged, `pylint-3 --ignore=artifacts qrexec` (pylint 4.0.10, with CI's two astroid patches) gives 10.00/10 and no message; `./run-tests` ran with vchan-socket 4.1.0 built, 404 passed.
- Live `allow target=uuid:` case, named must-keep-working list, role names, neutral release tag, source of the baseline RPM, 4.3 cherry-pick check: accepted. The live kit gets a `+uuidredir` rule and case; the list is the earlier proof's 11 cases plus the local prompt case; qubes are `e2e-pr263-<role>` on the shared host and mapped to `<role>` in what is published; the release tag is `1.pr263`; the official RPMs come from `r4.3/current/host/fc41` and equal the installed ones; the cherry-pick result goes into FACTS.md.
- Re-read the PR right before the push: accepted, it is a step in push.md for the judge.
- The body rewrite: accepted as an input for the prose step (FACTS.md); this lane does not write the body.

Opus:

- "Looks the target up twice" holds only for a `uuid:` target, and the qubes-core-admin#999 quote is about another kind of duplication: accepted. PLAN.md's choice section and DECISION.md say it correctly now; the test-size precedent is bea8916, not 3cccbede.
- Commit message wording (S11, T6, S6, S3, W7): accepted, see blocking point 2.
- End-to-end scope: "the same one-line change" on 4.3.15 is an equivalent edit, not the PR tree. Accepted in wording: FACTS.md says "the equivalent change on 4.3.15". Not taken: installing `main`'s 4.4.2 RPMs on the shared bare-metal 4.3.2 dom0. That would put a 4.4 `qrexec-daemon` and `libqrexec-utils` under other lanes' qubes on a shared host. A private R4.4 development lab (the image exists on one KVM host since today) is the right place for the PR tree; that host has no capacity now, a monitor re-checks it every 10 minutes, and FACTS.md records whether that run happened.
- Record the by-UUID call before and after, since A and B both change it: accepted, it is the `remotevm-by-uuid` case in every arm, and FACTS.md lists it as a changed behaviour, not under "unchanged".
- The body goes out with the same push: accepted for push.md.

GPT:

- Keep B in `AllowResolution.execute()` and touch nothing else: accepted.
- "It looks the resolved target up twice" (T7): accepted, corrected as above.
- "Both fail and pass together" (T7): accepted, removed from the plan's reasoning.
- Simplify the prompt setup with `StringPolicy`: accepted.
- Lead with what fails, then the consequence when two RemoteVMs share a relay: accepted for the commit body's first paragraph.
- "The tool subclasses call `super().execute()`" (T7): accepted. `NotifyAllowedResolution` and `LogAllowedResolution` delegate to `AllowResolution.execute()`; `JustEvaluateAllowResolution` returns only `result=allow`. DECISION.md is corrected.
- Keep the subject and the `Fixes` line, keep the reason for the name in the body: accepted.
- Complete the verification matrix, including vchan-socket, Vim and fuzz checks: accepted. `make -C fuzz test` is added to the runs on `main` and on the branch.
- One replacement commit, re-check #263 first, shortstat recorded, exact tree reviewed: accepted.

## Correction (round 2)

The Decision section above says the second test redirects to another RemoteVM "behind the same relay". In the fixture the two RemoteVMs are behind different relays (`test-relayvm1` and `test2-relayvm2`). The test shows which name the transport service carries; the same-relay case exists only in the live run. Found by the GPT critic in round 2.
