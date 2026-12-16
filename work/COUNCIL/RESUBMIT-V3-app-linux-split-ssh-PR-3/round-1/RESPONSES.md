# Round 1 (plan): responses by Claude Opus 5.5

Critic: GPT 6.3 Astra (the only critic of this round, 4 blocking, 10 non-blocking).

## BLOCKING

1. Reusing the earlier boot test. Accepted. The revised packages get a fresh run on a private test dom0: shipped 1.1.0, the fix commit's build, the tests commit's build, and 1.1.0 again, on Fedora 44 (enforcing) and Debian 13. It covers the client view after a vault boot with keys limited by `-c`, `-h` and `-t` plus one key without an option file that must sign. The w2 run of 15 Dec stays as supporting evidence only. If no lab has capacity before the lane ends, the item isn't queued and STATUS says why.
2. The service failure path has no test. Accepted, fixed in the tests commit. A third test in `TC_00_Direct`, `test_100`: a dangling option link, service restarted, the journal of `split-ssh-agent@work` must name the file and the agent must offer no keys. Then the link is removed, and the agent must come back with the key within a bounded wait. On `main` the service loads the key and logs nothing, so the test fails there. The mode-000 case stays in the CLI test.
3. The negative assertions can pass for the wrong reason. Accepted. `ssh-add -l` exits 1 when it reaches an agent that holds no identities and 2 when it can't reach the agent (ssh-add(1)). test_090 and test_100 assert exit status 1 and that the fixture key's comment is absent. test_080 asserts that `ssh-add -T` fails with "agent refused operation" in stderr, after a bounded wait until the vault agent lists the key.
4. The testing fold combines summary and traces. Accepted. The body has the bold `Testing and verification` fold with three to five sentences (where it ran, before and after, regression check, untested scope, proof link). Below it come plain folds with only the decisive lines of each run. Full logs stay on the proof page.

## NON-BLOCKING

1. Both loops in scope. Accepted, including the wording: "the same rule at the two existing places", not "one shared check".
2. The symlink check is necessary. Accepted. The commit message explains `-L`.
3. Stopping the service trades availability. Accepted. The body and the commit message state the consequence; the restart policy, `ssh-add` handling and askpass stay unchanged.
4. Defer the labelling. Accepted. The reply asks DemiMarie directly.
5. Keep test_080 in the vault. Accepted. The cross-qube claim comes from the live client run (blocking 1).
6. Commit order and a baseline. Accepted. The new tests run on `main` (shipped 1.1.0, built from `main`), on the fix, and on 1.1.0 again; the Debian result of test_080 is recorded separately (it passes on `main`). Shellcheck is compared with the baseline.
7. `Fixes` against `Related to`. Accepted: `Related to QubesOS/qubes-issues#11396` in the body, because DemiMarie counts the labelling as part of the issue. The commit ends with the bare `QubesOS/qubes-issues#11396`.
8. Opening sentence overstates scope (W11, S1, T1, T7). Accepted for the body. The visible claim names only the limits the new proof shows. Each of `-c`, `-h` and `-t` is shown separately in the client run, so all three can be named once that run exists, and not before.
9. "restarts every 5 s" as a guarantee (W4, S4). Accepted: "the unit is set to restart it after 5 seconds".
10. Title, body after the shape review, reply in its thread. Accepted. DemiMarie's comment is a top-level PR comment, not a review thread, so the reply is one top-level comment.
