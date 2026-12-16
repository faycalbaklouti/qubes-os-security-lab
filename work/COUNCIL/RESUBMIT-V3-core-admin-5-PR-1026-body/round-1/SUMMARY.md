# Council RESUBMIT-V3-core-admin-5-PR-1026-body, round 1 (prose, QubesOS/qubes-core-admin), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 31 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 23 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-5-PR-1026-body/round-1/cut-body-r1.md` (11 cuts applied, 0 not found in the text).

### Cuts

- DELETE "So one missing template costs the whole restore, including the qubes whose templates exist."
- REPLACE "This happens, for example, when app qubes are restored on a new installation whose templates have other names." WITH "For example, a new installation may have different template names."
- REPLACE "It can already list every qube, and the two reads only tell it which of them are the defaults." WITH "It can already list every qube. These reads only identify the defaults."
- REPLACE "With `--skip-broken`, the qube is skipped and the rest is restored." WITH "`--skip-broken` skips that qube and restores the rest."
- DELETE "One limitation remains."
- REPLACE "A named disposable whose disposable template is missing is still skipped, because the policy doesn't allow creating disposables. The rest of the backup is restored." WITH "The restore still skips a named disposable with a missing disposable template because the policy forbids creating disposables, but restores the rest."
- DELETE "The second commit adds an integration test."
- REPLACE "Only the policy commit cherry-picks onto `release4.3`, because the 4.3 test helper doesn't pass options on to the restore." WITH "Only the policy commit cherry-picks onto `release4.3`: its test helper doesn't pass restore options."
- REPLACE "I ran it on Qubes OS 4.3.2 in QEMU/KVM guests, not on real hardware, in three steps:" WITH "I tested on Qubes OS 4.3.2 in QEMU/KVM guests, not on hardware:"
- REPLACE "The same holds for `default_dispvm`, and the new integration test fails, passes and fails again in step with the packages." WITH "The same holds for `default_dispvm`. The new integration test fails, passes and fails again, respectively."
- REPLACE "The branch itself, on main, got lint and unit tests but no live run, and `test_000_basic_backup` didn't finish on the test system, so it gives no result." WITH "On main, I ran lint and unit tests only. `test_000_basic_backup` didn't finish on the test system."

### Reader

1. Paranoid mode restores fail when a qube needs a template that’s neither installed nor in the backup. The fix lets the restore disposable look up the system defaults so it can handle the missing template as requested.

2. Anyone restoring such a backup in paranoid mode loses the entire restore, even if they specify `--ignore-missing` or `--skip-broken`. The restore tries to read a default property before applying either option, and policy denies the read.

3. It allows the restore disposable to read `default_template` and `default_dispvm` from dom0. `--ignore-missing` substitutes the default template, while `--skip-broken` skips the affected qube. A named disposable with a missing disposable template is still skipped because creating disposables remains forbidden.

4. The restore disposable can already list every qube. The two additional reads tell it which ones are the defaults, without granting permission to create disposables.

5. I’d check that the policy grants only those two reads to the restore disposable. I’d also check both options with a backup containing a restorable qube alongside the broken one, and verify the named disposable case separately. Does the policy change work on `release4.3` without the test changes?

6. I would have skimmed these sentences:
   - “For example, a new installation may have different template names.”
   - “Written with AI assistance: a user reported the bug, and AI models wrote the patch and this text and ran the tests on Qubes OS 4.3.2 test systems, with no check by hand.”

7. Yes. Both visible trace labels refer to `--ignore-missing`. I’d open “Testing and verification” to see whether `--skip-broken` and the named disposable case were also tested, and whether the unaffected qubes were actually restored.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-5-PR-1026-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This concerns restoring a backup in paranoid mode. The change would let the restore process read the default templates.

2. Reading default templates appears to be blocked during paranoid mode restore. Who is affected and how the restore fails are not stated.

3. It allows reading default templates during paranoid mode restore. The mechanism is not stated.

4. Not stated.

5. Which template information does the restore process need? What fails without it? Does the change preserve the isolation that paranoid mode is meant to provide? What warrants high priority?

6. None. Only the title was visible.

7. Yes. I’d want to see the original failure, a successful restore after the fix, and a check that access remains limited to what the restore needs. No such section was visible.
