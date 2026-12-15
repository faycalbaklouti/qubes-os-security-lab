# Round 1 (plan) responses

Author: anthropic/claude-opus-5-5. Critics: openai/gpt-6.3-astra, gemini/gemini-4-neon, gemini/gemini-4-carbon. All three chose option A.

Diff before this round: none (plan only). Patch written after the round: `git diff --shortstat 81a852b HEAD` = 2 files changed, 44 insertions(+), 29 deletions(-) (commit e39b6680, tree 0b9e2fae).

## Common points (all three critics)

- **Name length (B, all three).** Accepted. The plan text was wrong. The code was already right: it keeps `DISPVM_NAME_MAXLEN - len(suffix) - 1` = 22 characters of `disp-mgmt-<target>`, that is the first 12 characters of the target, then `-` and 8 hex digits, 31 characters at most. PLAN.md now says so. The regression run uses a 31-character target name.
- **Comment on qubes-issues#11412.** Accepted from Neon and GPT, against Carbon: no comment. The `Related to QubesOS/qubes-issues#11412` line in the PR body puts the PR on that issue's timeline, and a comment would answer no open question.

## gemini-4-carbon

- B1 name length: accepted (above).
- B2 three arms keep the new test and run main too: accepted. The branch's `qubes-ansible-tests` package is installed in all three arms and only `qubes-ansible` is swapped. Arms: shipped 1.4.3, a build of main 81a852b, and the branch. The branch has one commit, so "branch with the commit reverted" has the same tree as main (`git diff` empty) and main's build is that arm. The end-to-end run also uses all three.
- B3 PR text plan incomplete: accepted. PLAN.md now gives the title, commit subject, body order (D2.1), folds and trailer lines.
- NB1-NB4 D0 problems in the plan's draft sentences: accepted. These were plan notes, not PR text; the PR text is written from the fact list in D2.1 order, with no identifiers in sentence 1, the attacker as subject, no gloss on paranoid mode, no `our`.
- NB5 test through `run_module`, both CI jobs, exact lint command, compare main and branch: accepted. The test creates the qube with `run_module` and `mark_vm_created`. The memory trick is gone (see GPT B2), so `maxmem` no longer matters. Lint is run as `black -l80 -v --diff --color --check --extend-exclude artifacts/ .`.
- NB6 back the 21-character collision claim with a run or drop it: accepted. A two-host play with targets that share their first 21 characters runs on main's build and on the branch.
- CHOICE A with (i): agreed, see GPT B3.

## gemini-4-neon

- B1 name length: accepted (above).
- B2 random source: accepted. `secrets.token_hex(4)` reads `os.urandom`, so forked workers don't share state. PLAN.md names it.
- B3 test memory and maxmem, banner, decoy untouched: accepted in a different form. The test no longer touches memory. It creates `disp-mgmt-<vm>` (cut with the imported `DISPVM_NAME_MAXLEN`, as main does) through `run_module`, runs a play, and asserts that the play succeeds, that the banner names a `disp-mgmt-` qube, and that it doesn't name the existing one. A "still halted" assertion was left out: main kills the qube it used at the end, so that check passes on main too and can't fail for the bug (GPT's point).
- B4 PR opening blueprint: accepted, as Carbon NB1-NB4.
- NB1 bare issue reference in the commit, subject style: accepted. The commit ends with `QubesOS/qubes-issues#11412`; subject `proxy: always create a new management DispVM` (44 characters, lowercase prefix as in the repository's log).
- NB2 drop the comment: accepted.
- NB3 record the duplicate search: accepted. Done at 10:54 UTC today (tracker submissions list, judge queue, snapshot, GitHub: only open qubes-ansible PR is #57, unrelated); repeated before the queue item is written.
- NB4 option C wording: accepted. PLAN.md now says the policy script runs after the proxy has started the qube, so it can't prevent the start.
- NB5 regression gaps: accepted. Exact lint command; the proxy tests on main and branch; a two-host play with targets longer than 12 characters that share their prefix; after each run check that no `disp-mgmt-*` qube and no matching line in `/run/qubes/policy.d/30-qubes-ansible.policy` remain; delete the marker file in `work` before every run.
- NB6 keep the failed-start note to one clause: accepted.

## gpt-6.3-astra

- B1 name length: accepted (above); a 31-character target is in the regression run.
- B2 test depends on host memory: accepted. Replaced as described under Neon B3. The banner is what the proxy prints for each host (`collect_result`), so the test observes which qube ran the play, with no environmental assumption. On main the existing qube runs the play (its template has `qubes.AnsibleVM` in CI and in the lab) and the third assertion fails; if its template lacks the service, the play fails and the first assertion fails.
- B3 failed start: measured before deciding. The lab compares two failed starts on qubesd 4.3.53 with 1.4.3 and with the branch, then the branch with qubesd 4.3.55 from current-testing. Decision (i), unless 4.3.55 doesn't remove the disposable. Reasons: qubesd owns the disposable's lifecycle and core-admin 3b2dcc1b (v4.3.55) fixes exactly this case; qubesadmin's own `DispVM.cleanup()` only kills a disposable and leaves removal to qubesd's `auto_cleanup` (qubesadmin/vm/__init__.py at 4.3.36 and main), so a client-side delete would go against the client library's design; and (ii) adds a version-specific workaround of about 9 lines to a security fix. The PR states the 4.3.53 leftover in one clause, so the maintainer can ask for (ii).
- B4 test matrix: partly accepted. Lint as in CI. The suites that use the proxy strategy (`test_proxy.py`, and `test_cli.py` and `test_legacy_cli.py`, which load `ansible_proxy_strategy*.cfg`) run in dom0 on main's build and on the branch. Rejected: the other suites (module tests for `qube`, `qube_facts`, `command`, dom0 update) don't import or load the changed file, and C4.6 asks for the touched module's suite. The management-qube job is not run in the lab; the PR says "I haven't tested the strategy from a management qube" instead of citing CI.
- NB1 owner, one finally, no caller rebuilds the name: agreed; `grep` finds no other user of the removed property or flag.
- NB2 nameless creation and the prefix: compared. `DispVM.from_appvm` (`admin.vm.CreateDisposable`) is rejected: the README's and CI's management-qube policies grant `admin.vm.Create.DispVM`, so it would break that setup, and it can hand back an already running preloaded disposable, so `netvm` and `gui` couldn't be set before start. The `disp-mgmt-` prefix stays: the family convention is shared with Salt and it keeps the qube recognisable in `qvm-ls`. A failed creation raises and the proxy never falls back to an existing qube.
- NB3 reject B and C, drop "or remove it": accepted.
- NB4 compatibility cost in the visible text: accepted, worded as a user-visible consequence.
- NB5 references and comment: accepted (no comment).
- NB6 evidence wording: accepted; the plan says results are pending and the PR states only what was observed.
- NB7-NB9 sentence 1, "twin", "any play", terms: accepted; prose uses "management disposable", "app qube", "management qube".
- NB10 CI coverage wording: accepted (see B4).
- NB11 evidence layout: accepted (visible result, limitation, proof link; one fold per run; trailers last).
