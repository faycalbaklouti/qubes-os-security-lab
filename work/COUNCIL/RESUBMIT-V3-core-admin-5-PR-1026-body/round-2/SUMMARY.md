# Council RESUBMIT-V3-core-admin-5-PR-1026-body, round 2 (prose, QubesOS/qubes-core-admin), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r2.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 35 s |
| reader body-r2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-5-PR-1026-body/round-2/cut-body-r2.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A paranoid mode restore aborts and restores nothing if a qube's template is missing from both the backup and the system." WITH "A paranoid mode restore restores nothing if a qube's template is missing from both the backup and the system."
- REPLACE "`--ignore-missing` and `--skip-broken` don't help. Before the restore applies either option, it reads" WITH "Before applying `--ignore-missing` or `--skip-broken`, the restore reads"
- REPLACE "Allow the restore disposable to read `default_template` and `default_dispvm` from dom0." WITH "Allow the restore disposable to read both properties from dom0."
- REPLACE "It can already list every qube. These reads only identify the defaults." WITH "It can already list every qube; the reads only identify the defaults."
- REPLACE "The restore still skips a named disposable with a missing disposable template because the policy forbids creating disposables, but restores the rest." WITH "Policy still forbids creating disposables, so the restore skips a named disposable with a missing disposable template and restores the rest."
- REPLACE "With the change, `--ignore-missing` restores the qube on the default template, `--skip-broken` skips it and restores the rest, the same holds for `default_dispvm`, and the test passes." WITH "With the change, both options work as described above, including for `default_dispvm`, and the test passes."
- REPLACE "On main I ran only lint and four unit test modules, and the existing `test_000_basic_backup` didn't finish on the test system." WITH "On main I ran only lint and four unit test modules. `test_000_basic_backup` didn't finish on the test system."

### Reader

1. Paranoid mode backup restores can fail entirely when a qube's template is missing. The PR lets the restore disposable read the system defaults so the existing restore options can take effect.

2. Users restoring a backup in paranoid mode lose the entire restore if a template is missing from both the backup and the system. The policy denies a property read before the restore can handle the missing template.

3. It allows the restore disposable to read `default_template` and `default_dispvm` from dom0. `--ignore-missing` substitutes the default template, and `--skip-broken` skips the affected qube. Named disposables with missing templates are still skipped.

4. The restore already knows how to handle missing templates. It just needs permission to read the defaults. The disposable can already list all qubes, so the additional information is which ones are the defaults.

5. I'd check that the rules grant only those two reads to the restore disposable. I'd also check both options with a mixed backup, what happens when no default is set, and whether the named disposable case was tested on 4.3.

6. I skimmed these sentences:
   - “Only the policy commit cherry-picks onto `release4.3`, whose test helper doesn't pass restore options.”
   - “Written with AI assistance: a user reported the bug, and AI models wrote the patch and this text and ran the tests on Qubes OS 4.3.2 test systems, with no check by hand.”

7. Yes. The trace summaries mention `--ignore-missing` only. I'd open “Testing and verification” to see whether `--skip-broken` and the named disposable case were also exercised, and whether the unaffected qubes actually restored.
