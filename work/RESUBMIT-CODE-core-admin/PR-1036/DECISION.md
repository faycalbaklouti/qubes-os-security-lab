# QubesOS/qubes-core-admin#1036: keep the code; one commit with a smaller test and a new message

Decision by the code author, Claude Fable 5.2, 14 Dec 2026. The commit was made in session 3 (16:16 to 16:38 UTC, on Fable); session 4 read it again in full and wrote this note. No other model wrote a line of the commit or its message.

## State read on 14 Dec 2026, 19:03 UTC

Open, head d3b98311, one commit on `main` e4f81ba1, +42 lines (15 in `qubes/api/internal.py`, 27 in `qubes/tests/api_internal.py`). No review and no comment by a person, only the codecov bot. `main` is now a9419362; the branch merges into it without conflict and `qubes/tests/api_internal.py` passes on the merged tree (`merge-check/`).

## Who wrote the head

Lane EXP-U27-ver wrote it on 14 Dec on `anthropic/claude-fable-5-2` for every step (its SUMMARY.md, line 4). So the rule "patches by Fable 5.2" was already met; what the head lacked was the shape review and a commit without the `Co-authored-by` trailer.

## The owner note (qubes-code-quality C1.2)

1. Owner: `qubes.firewall.Firewall` holds the rules and their timer. qubesd in dom0 decides when a temporary rule ends and pushes the remaining rules to the net qube's QubesDB; `internal.SuspendPost` is where dom0 learns that the system slept.
2. Reused: `Firewall.save()` already skips expired rules, fires `firewall-changed` (which rewrites the net qube's QubesDB) and schedules the timer for the nearest remaining end. The hook calls it and adds no expiry logic.
3. Siblings: the four loops of `suspend_pre()` and `suspend_post()` walk `self.app.domains` with the same two `isinstance` lines and treat a failing qube with a warning.
4. Places this patch changes: one step in `suspend_post()`, one test and one line of the mock-qube fixture in `TC_00_API_Misc`.

Count for C3.7: the loop over `self.app.domains` with the two filter lines, 4 places on the base, 5 on the head (the gate's one warning, `same-stmt`). Reason: every save has to be finished before the first qube runs again. Folding the save into the existing "first resume/unpause VMs" loop would hold only as long as that loop has no `await` between its `asyncio.create_task(vm.resume())` calls. A step of its own keeps the order visible and has the form of the function's other steps. Without the two filter lines every resume would log a warning for dom0, which has no `firewall`.

## Decision

- `qubes/api/internal.py` stays byte for byte (blob 2035df8d, the same as the live head and as the tree of the published live proof). It is what I would write: one call to the owner's public method per qube that has an expiring rule, before the resume loop.
- The test is smaller. Shape round 1 named setup lines that serve no assertion (`features={"qrexec": True}`, both `is_running` lines, `plain_vm.get_power_state`); they are gone. The expiring rule carries an explicit `expire="2099450306"` instead of a bare mock, and the comment says only what the assertion checks.
- The commit message is written again: no `api/internal:` prefix (this repository's history doesn't use it), present tense, no trailer.

## What I would not change

- `any(rule.expire for rule in vm.firewall.rules)`: saving every qube's firewall on every resume would rewrite every `firewall.xml`, create one for qubes that have none and reload every running qube's rules in its net qube.
- The broad `except`: a qube whose `firewall.xml` can't be parsed must not stop the resume of the others. The earlier run reproduced it on the built package (a halted qube with a truncated file; qubesd logged `Failed to expire firewall rules: Premature end of data in tag rule` and resumed the rest). The errors that can reach this point have no common base class, and `suspend_pre()` uses the same form.
- No new method in `Firewall`: QubesOS/qubes-core-admin#999 reworks the timer; this hook needs only `save()` and stays independent of that PR.

## Sizes

`git diff --shortstat` against the base: 42 insertions before, 42 after (15 non-test lines, 27 test lines; gate: 7 non-test and 18 test code lines).

## Verification on the final tree dbab1ff6

- Unit arms: `test_002_suspend_post_expire_firewall_rules` fails on the base with only the test file added, passes on the commit, fails with `qubes/api/internal.py` reverted (`unit-arms/arms.txt`).
- The repository's CI commands in a Fedora 41 container: 1073 passed against 1072 on `main`; the same 50 failing or erroring test ids as `main` (storage and pool tests the container can't run); pylint 10.00/10; mypy no issues; black leaves every file unchanged (`ci-head/`).
- Live: the published proof (stock 4.3.53-1, the package built from v4.3.53 plus this change to `qubes/api/internal.py`, the signed stock package again, about four minutes of S3 each, plus the must-keep-working list) was made with this exact `qubes/api/internal.py`. Nothing in the shipped code changes, so it stands and was not repeated.
- `style-check --kind commit-msg`: 0 failures, 0 warnings. `style-check --kind shape`: 0 failures, 1 warning (`same-stmt`, answered above); tree dbab1ff64554b1127b77c81dad792e62ac75a9d6.

## Council

Shape round 1 on tree 39ec465f (the live head's tree): clean, three `ship`; its removal points were applied to the test. Shape round 2 on tree dbab1ff6, the commit that ships: clean, three `ship` (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5). Record: `COUNCIL/RESUBMIT-CODE-core-admin-1036/`.
