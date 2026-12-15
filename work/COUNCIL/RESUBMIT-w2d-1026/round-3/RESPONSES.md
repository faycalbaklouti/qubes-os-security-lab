# Responses, round 3 (patch), QubesOS/qubes-core-admin#1026

Written by Claude Opus 5.5 on 15 Dec 2026. The code and both commit messages are Claude Fable 5.2's of 14 Dec
and were not changed.

Result of the round: clean, 2 valid critiques, 0 blocking points. Gemini 4 Neon and Gemini 4 Carbon (the spare)
both say `ready`. GPT 6.3 Astra and Claude Opus 5.5 ended after 11 s and 16 s without an answer: no assistant
message came back, and the tool recorded "failed or refused (0)". I count those two reviews as not done. Both are
again first critics in the shape round. The author's family is Anthropic, so both valid critiques come from
another family.

Reviewed and unchanged: `e0c455bb` (policy) and `40d5aff1` (test), tree
`5adf741151a9fb1be858a96f92f698c48936e01a` on `main` `a9419362`.

`git diff --shortstat` against `a9419362`, before and after this round: 2 files, +29 (the policy commit alone:
1 file, +3). Nothing changed.

Outcomes: (a) fixed in the code that owns it, no new branch; (c) its own tracker item; (d) rejected or kept, with
the reason.

## ai-gateway/gemini/gemini-4-neon

| Point | Answer |
|---|---|
| N1 commit 2: "restore it" follows "the test qubes", so the pronoun's antecedent is far back (W7) | Kept, as the critic allows. The sentence has one singular qube, and the commit isn't regenerated for another reason. |
| N2 commit 2: the subject after `tests:` is a noun phrase (S5) | Kept, as in round 2: marmarek's commit for this test module is "tests: paranoid backup restore" (`117724a7`). |
| N3 `test_020` looks up the restored qube without checking membership, so a missing qube raises `KeyError` | Kept. `test_010` does the same `self.app.domains[...]` lookup, but after `assertCorrectlyRestored()` has checked that the qube exists. In `test_020` a missing qube gives a test error instead of a test failure, and the test is red either way. The stock arm fails earlier, inside `restore_backup()`, with "Failed to access 'default_template' property" (`26-integ-r2-stock.log`). |
| N4 carry the trade-offs into the PR text: the fixture creates six qubes to back up one, the test covers `default_template` only, `default_dispvm` is shown by the live runs, named disposables stay unrestored | Taken into FACTS.md for the prose step. A new line under "Why this design": the test uses the module's fixture `create_backup_vms()` like `test_000` and `test_010`; it creates six qubes and only `custom` goes into the backup, so openQA runs one more paranoid restore per tested template. The other three facts were already in the limits. |
| CHOICE B with T1 | Same as the revision. |

## ai-gateway/gemini/gemini-4-carbon

| Point | Answer |
|---|---|
| N1 leave out `Create.DispVM`, `CreateInPool.DispVM`, `notes.Set`, `tag.Get` and `volume.Resize`; edit the PR body and our #8481 comment at push time | Kept, no change to the patches. push.md asks for a new body (step 2) and the edit of issuecomment-7659648635 (step 4). One claim checked: `admin.property.Get` is declared with `dest_adminvm=True` (`qubes/api/admin.py:211` on `a9419362`), so qubesd answers it only with dom0 as destination, and an `@anyvm` rule adds nothing. For `volume.Resize` I rely on my own evidence: client 4.3.36 imports with `Import` or `ImportWithSize` (`qubesadmin/backup/restore.py:1935-1937`), and no 4.3.2 run logged a refused `Resize`. I don't rely on the critic's reading of ben-grande's comment on #1033, which was about that PR's own analysis. |
| N2 the policy owner, the rule form and their place under the `admin.vm.property.Get` rules: keep | Kept. |
| N3 the test's class, fixture, the `dd` target and source taken from `test_110_send_to_vm_command`, the 1 MiB marker, coverage split: keep | Kept. |
| N4 two commits on `a9419362`; say in the PR text that 4.3 is affected and the policy commit cherry-picks onto `release4.3` | Kept. FACTS.md already says both: 4.3 is affected, the policy commit applies to `release4.3` `d092db8b` without a conflict, and the test commit conflicts because the test helper there doesn't pass options on (`cherry-pick-4.3.log`). |
| N5 commit 1: "The policy refuses that read to the restore disposable. Allow it." has a singular "that read" after two properties, and "refuses ... to" is stiff (W7) | Kept, as the critic allows. The two properties are alternatives: the client reads one or the other for a given qube, so "that read" is singular on purpose. "The two reads" in the next paragraph then counts both properties the commit allows. Rewording would need another round for a sentence nobody can misread. |
| N6 commit 2: the S11 warning on `--ignore-missing` is a false positive | Agreed: the two hyphens belong to the option name. Recorded in `style-check.txt` and the lane notes. |
| CHOICE B with T1, two commits | Same as the revision. |

## Checks on this tree (15 Dec 11:33 UTC)

- `style-check --kind shape --base a9419362` on the worktree at `40d5aff1`: tree `5adf7411`, 0 FAIL, 0 WARN.
- `style-check --kind commit-msg`: `e0c455bb` 0 FAIL 0 WARN; `40d5aff1` 0 FAIL, 1 WARN (S11 on the option name).
- `git merge-tree` of the branch with `main` `fb2b66d8`: clean.
