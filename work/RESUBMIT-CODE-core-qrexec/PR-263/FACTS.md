# Facts for the text of QubesOS/qubes-core-qrexec#263 (revision of 14 Dec 2026)

For the prose step. Written by Claude Fable 5.2 on 14 Dec 2026 at 17:58 UTC from the final diff (commit `f2ac6b7`, tree `ce404c67`), the proof page and the logs in the proof folder. The state of the thread was read again at 19:22 UTC. Nothing here is taken from the body now on the PR.

Each line is one fact with a suggested place: V visible, F fold, P proof folder only, X drop. The letter in brackets is the reason a visible fact has: S symptom, C cause, W why this fix, T verification, L limit, R reference. Every number is in the file named with it.

`https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md` stands for the proof folder once the judge has published it: `proofs/QubesOS__qubes-core-qrexec__263/` in the tracker. In this lane it is `proof-for-publish/QubesOS__qubes-core-qrexec__263/`.

## The change as it is now

- Commit `f2ac6b7e6b684bb69321b3926cabf9fd2ab585b1`, tree `ce404c673990757b8aa7b1de00735face6451a8a`, parent `af105736920a03d5ad1baa4c0406c67578404d20` (`main`, unchanged at 19:22 UTC). It replaces the PR's only commit, `b545286fe3f64a9dad974052978e140a6c5be442`.
- Diff against `main`: 2 files, 44 insertions, 1 deletion. The PR head has 79 insertions and 1 deletion.
- One line changes in `qrexec/policy/parser.py`, in the RemoteVM branch of `AllowResolution.execute()`: `{request.target}` becomes `{target_info['name']}`.
- Two tests are added to `TC_40_evaluate` in `qrexec/tests/policy/parser.py`: `test_135_execute_remotevm_chosen_in_ask` and `test_136_execute_remotevm_redirected_by_uuid`.
- Commit subject, unchanged: "policy: pass the resolved target to the RemoteVM transport". The PR title stays that subject plus ` [sec:mid]`.
- Commit message: `PR-263/commit-msg.txt`. Its first sentence names no file or function, so the text may start from it (D2.1).
- Kind and priority stay `sec:mid`. The judge set them on 14 Dec with the four grounds below. `mid` matches the `P: default` that marmarek gave the issue.

## Security grounds (D4.1), each slot from evidence

| Slot | Fact | Source |
|---|---|---|
| Attacker | A compromised qube. It controls its own qrexec calls, including the target it names. | the test's calling qube, `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/logs/live/setup.txt` |
| Boundary | dom0 decides which RemoteVM a call reaches: the user in the dom0 prompt of an `ask` rule, or `target=` of an `allow` rule. The call reaches the RemoteVM the caller named instead, when that one is behind the same relay qube. | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/logs/live/1-official/G1-filecopy-named-remotevm.txt`; `1-official/regression-test.txt`, line `FAIL redirect` |
| Precondition | RemoteVMs exist (opt-in, set up by hand; a default install has none). One relay qube serves two or more of them. The other system's policy accepts the caller for the qube it named. On the calling system the stock `ask` rule for file copies is enough. | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/logs/live/setup.txt`, `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/kit/policy.in` |
| Shown | On Qubes OS 4.3.2 with official `qubes-core-qrexec` 4.3.15-1: the caller named one RemoteVM, the other one was typed in the dom0 prompt, the policy daemon logged `allowed to` the typed one, and the file landed in the qube the caller named. The same happened with `allow target=`, by name and by UUID. With the change the file lands in the chosen qube. With the official packages installed again the old result is back. | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/README.md`, sections "Result: three runs" and "Other cases, before and after" |

Limits of the claim. They were shown for the PR's first commit and were not run again for this one (tracker `proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/limits-official/limits.txt`):

- An explicit `deny` for the RemoteVM the caller names still denies.
- With the documented `qubesair.SSHProxy` script, a RemoteVM behind another relay or a local qube is not reached this way.
- The other system's policy still applies.

## Fact list

| # | Fact | Place | Source |
|---|---|---|---|
| 1 | A file copy with no target named (`qvm-copy <file>`) fails when the user picks a RemoteVM in the dom0 prompt: "Request refused". This is the issue. | V [S] | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/logs/live/1-official/G2-filecopy-default-target.txt`; QubesOS/qubes-issues#10914 |
| 2 | When the caller names one RemoteVM and the user picks another in the prompt, or an `allow target=` rule redirects to another, the call still goes to the one the caller named, if both are behind the same relay qube. | V [S] | `1-official/G1-filecopy-named-remotevm.txt`; `1-official/regression-test.txt` |
| 3 | Who: only systems with RemoteVMs. Fact 2 also needs one relay qube that serves two or more RemoteVMs. The issue carries `affects-4.3`; `main` has the same line. | V [S] | issue labels (`PR-263/live6/issue_10914.json`); `parser.py:849` on `main` |
| 4 | Cause: dom0 tells the relay qube which RemoteVM to reach in the transport service, `TRANSPORT_RPC+<target>+<service>`. `AllowResolution.execute()` takes `<target>` from the request, not from the resolved target. | V [C] | diff |
| 5 | The change: the relay gets the name of the resolved target. | V [W] | diff |
| 6 | Why the name and not the resolved target as it is: a request or a policy can give the target as `uuid:...`, and the relay looks RemoteVMs up by name. | V [W], only if a maintainer would ask | `doc/qrexec-remotevm.rst`, "Destination lookup"; control in `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/logs/unit/control-raw-target-line.txt` (with the raw resolved target in the line, the UUID test fails) |
| 7 | Behaviour that changes beyond the issue: a request that gives a RemoteVM by its UUID used to hand `uuid:...` to the relay and was refused. Now the relay gets the name and the call runs. | V, one clause (D2.3) | `1-official/uuid-target.txt` and `2-patched/uuid-target.txt`, case `remotevm-by-uuid` |
| 8 | `requested_target=` in the policy answer stays the caller's value, as in the other branches. | X, or one clause if asked | diff context; `qrexec-daemon` uses it only for dom0 targets |
| 9 | Live result, one sentence and the table: three runs on Qubes OS 4.3.2. Official packages: the file lands in the qube the caller named. Packages built with the change: it lands in the qube picked in the prompt. Official packages again: as in the first run. | V [T] | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/README.md`, table "Result: three runs" (3 rows: relay called with, file lands in, regression test FAIL / PASS / FAIL) |
| 10 | The change was installed the way it ships: RPMs of 4.3.15-1 built with it (`qubes-core-qrexec`, `-libs`, `-dom0`), swapped in dom0 with `rpm -Uvh`, `rpm -V` clean after each swap and at the end. | V [T], a few words; details F | `2-patched/install.txt`, `3-official-again/install.txt`, `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/logs/live/cleanup.txt` |
| 11 | The issue's case after the change: `qvm-copy <file>` with the RemoteVM picked in the prompt delivers the file. | V [T] | `2-patched/G2-filecopy-default-target.txt` |
| 12 | A regression test without a prompt (three calls: direct, redirected, redirected from `@default`) prints `RESULT: FAIL`, `PASS`, `FAIL` over the three runs. | F | `*/regression-test.txt`; script `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/kit/repro-run.sh` |
| 13 | Twelve other cases give the same result before and after: calls between local qubes (allow, deny, redirect, prompt), to dom0, to `@dispvm` and `@dispvm:<name>`, direct and relayed RemoteVM calls, file copies. | V [T], one clause; list F | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/README.md`, "Must keep working"; `1-official/must-keep-working.txt`, `2-patched/must-keep-working.txt`, `*/G4-local-ask.txt` |
| 14 | Unit tests: the two new tests fail on `main` with only the tests added, pass with the commit, and fail again with the parser line reverted. | V [T] | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/logs/unit/ci-image.txt` |
| 15 | `xvfb-run ./run-tests` in a Fedora 41 container: 404 passed on `main`, 406 with the commit. The vim tests and `make -C fuzz test` pass on both. | V [T], the two numbers; rest F | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/logs/unit/fedora41-main.txt`, `fedora41-commit.txt`, `fedora41-main-fuzz.txt` |
| 16 | Lint as CI runs it: `black -l80 --check` leaves 43 files unchanged, `pylint` gives 10.00/10 with 0 messages, on `main` and on the commit. | F | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/logs/unit/lint-main.txt`, `lint-commit.txt` |
| 17 | In the project's CI image (Fedora 45) the policy tests give 131 passed on `main` and 133 with the commit. The full suite fails the same 47 GTK prompt tests on both trees, because the container can't start the sandboxed icon loader. | P | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/logs/unit/ci-image.txt` |
| 18 | One earlier pass of the full suite in that image failed one more test on the commit, a socket test of the C agent (`BrokenPipeError`). The commit doesn't touch the agent, and the test passed 30 of 30 repeats on each tree. | P | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/logs/unit/ci-image-earlier-run.txt`, `ci-image-socket-test-30-runs.txt` |
| 19 | The one thing a reviewer would assume was tested and wasn't: the live runs used the same change on 4.3.15, because the test system runs Qubes OS 4.3.2 and no 4.4 system was available. `main` itself has the unit tests and lint. | V [L] | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/README.md`, "What was tested" and "Not covered" |
| 20 | One system played both sides, the way `TC_10_RemoteVM` in qubes-core-admin does. The run across two systems over SSH with `qubesair.SSHProxy` was done for the PR's first commit and not repeated. Both commits give the relay the same string for every kind of target. | P | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/README.md`, "Not covered"; earlier record in the tracker, `proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target/` |
| 21 | Not tested: Debian-based relay qubes, and a GuiVM other than dom0. | P | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/README.md`, "Not covered" |
| 22 | Backport: on `release4.3` the expression sits inside the list of answer lines, so the commit doesn't cherry-pick cleanly. The proof folder has the same change for 4.3 with the same two tests; the live runs used it. | V [R], one clause | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/logs/unit/cherry-pick-onto-release4.3.txt`, `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/patches/remotevm-transport-target-r43.patch`, `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/logs/unit/4.3.15-new-tests-three-runs.txt` |
| 23 | The "before" package, official 4.3.15-1.fc41, was the newest in `current` and `current-testing` on 14 Dec; `security-testing` had none. | P | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/logs/rpm-build/repo-check.txt` |
| 24 | Test system: bare metal, Xen 4.19.6, KSM off. Nothing measured depends on timing or memory. | X in the visible text (D2.5); the release only | log headers |
| 25 | From the shape round, limits: a transport script that expected a literal `uuid:` argument would now get the name. A hand-built system-info entry without `name` would raise `KeyError`; `get_system_info()` sets `name` on every entry. | P | `PR-263/round-4-RESPONSES.md` |
| 26 | Reference line: `Fixes QubesOS/qubes-issues#10914`, in the commit message and in the PR text. | V [R] | commit message |
| 27 | Proof link: `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/README.md`, one link. | V [R] | judge's publish step |

Visible limits: fact 19 is the one limitation sentence. Facts 20 and 21 stay on the proof page (D6 row 5).

## One example (D1.3)

The table of fact 9 is the example. Its three rows, from the proof page:

| dom0 packages | The relay qube is called with | The file lands in |
|---|---|---|
| official 4.3.15-1.fc41 | `test.Relay+rvtest-vault-remote+qubes.Filecopy+` | `rvtest-vault` |
| 4.3.15-1 built with this change | `test.Relay+rvtest-drop-remote+qubes.Filecopy+` | `rvtest-drop` |
| official packages again | `test.Relay+rvtest-vault-remote+qubes.Filecopy+` | `rvtest-vault` |

The command is `qvm-copy-to-vm rvtest-vault-remote /home/user/note.txt` in `rvtest-work`, with `rvtest-drop-remote` typed in the dom0 prompt. In all three runs the policy daemon logs `allowed to rvtest-drop-remote`. `rvtest-*` are the names of the rerun kit: `rvtest-work` calls, `rvtest-relay` is the relay qube, `rvtest-vault-remote` and `rvtest-drop-remote` are RemoteVMs for the qubes `rvtest-vault` and `rvtest-drop`.

## Folds

`https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md/traces.md` holds six folds, ready to paste, 36,623 bytes in all. With the visible text the body stays below GitHub's limit of 65,536 characters.

| Fold | What it shows |
|---|---|
| Test layout and policy | the qubes, the RemoteVM properties and the policy file |
| Before: official qubes-core-qrexec 4.3.15-1.fc41 | regression test FAIL, the prompt case, the issue's case, the UUID cases |
| After: 4.3.15-1 built with this change | package swap, regression test PASS, the same cases |
| Official packages installed again | package swap back, regression test FAIL, the prompt case, the UUID cases |
| Must keep working, with this change | the twelve cases of fact 13 |
| Unit tests and lint | facts 14 to 17 |

The folds carry `rvtest-*` names only. The summaries are suggestions.

## What the body on the PR says that no longer holds

The body was read at 19:22 UTC (`PR-263/live6/pulls_263.json`): 21,414 characters, 461 words before the first fold. Write the text again from this list (D2.9); don't edit the old one.

- "The three new tests" and "407 with this change": now two tests and 406.
- "nested under KVM": this revision was run on bare metal. The visible text needs the release only.
- The qube names `a20-*` in the text, the table and the folds, and the package tag `1.0adv20fix` in the folds: the new logs have neither.
- The embedded screenshot and the proof link point at the first commit's record. The new record is `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md`. Its screenshots show the test machine's own qube prefix, so they fit the proof page better than the PR text; this is not a GUI change.
- The paragraph about two systems over SSH describes a run of the first commit (fact 20).
- The sentence that offers a PR against `release4.3`: state the fact (22) without the offer (T4).
- The `Models used:` line is missing.

## Model record for the `Models used:` line

| Step | Model | Source of the record |
|---|---|---|
| finding | Gemini 4 Carbon, for fact 2. Fact 1 was reported by a person, marmarek, in QubesOS/qubes-issues#10914. | `RESUBMIT-ATTRIB/attribution.json`, entry for this PR (first record of the finding in an audit session of 1 Dec 2026, from that session's transcript; a finding by a person is left out of the line) |
| verification | Claude Fable 5.2 | this lane: every test and live run of the revision ran before 16:07 UTC in the first attempt, whose transcript has 235 assistant messages on `anthropic/claude-fable-5-2` up to that time (`SUMMARY.md`, model record). First commit: lane ADV20-REMOTEVM, Claude Fable 5.2 (same attribution entry) |
| patch | Claude Fable 5.2 | this lane; commit `f2ac6b7` was made at 15:19 UTC |
| review | GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 | council rounds 1 to 4 on plan, patch and shape; twelve critic sessions, each only on its own model (`notes/critic_models.py`, counts in `SUMMARY.md`). The first commit was also reproduced by the judge session JQ-ADV20-REMOTEVM on Claude Opus 5.5 (same attribution entry) |
| text | the model of the prose step | to be filled by that step. The body now on the PR is by Claude Fable 5.2 and Claude Opus 5.5 (same attribution entry) |

Suggested line, with the text step open: `Models used: finding by Gemini 4 Carbon, verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by <model>.`

Gemini 4 Neon answered ten turns of this lane between 16:09 and 16:14 UTC after a provider error. Nothing it wrote is part of the commit, this file, the push note, the bundle, the queue item or the proof folder (`SUMMARY.md`).

## State of the thread

Read anonymously at 19:22 UTC on 14 Dec 2026 (`PR-263/live6/`, every file equal to the 17:54 UTC copy in `live5/`): open, not a draft, head `b545286f`, base `main` at `af105736`, assigned to marmarek. No review, no review comment and no comment by a person; the only comment is the Codecov bot's. The issue QubesOS/qubes-issues#10914 is open with no comments. No other PR in the repository touches this code.
