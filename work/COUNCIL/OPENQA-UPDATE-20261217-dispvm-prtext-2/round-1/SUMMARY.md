# Council OPENQA-UPDATE-20261217-dispvm-prtext-2, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut pr-title.v2.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 26 s |
| reader pr-title.v2.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |
| cut pr-body.v2.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 40 s |
| reader pr-body.v2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## pr-title.v2.txt

Cut text: `/srv/lanes/council/OPENQA-UPDATE-20261217-dispvm-prtext-2/round-1/cut-pr-title.v2.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is about the interaction between starting and cleaning up a disposable qube. It proposes making cleanup wait for an ongoing start to finish.

2. Not stated.

3. `DispVM.cleanup()` waits for a start already in progress.

4. Not stated.

5. What happens today if cleanup runs during startup? Does cleanup still complete if startup fails or is cancelled? Is there a regression test that reproduces the race?

6. None. The title is the only text.

7. Yes, to see how the race was reproduced and whether cleanup succeeds after both successful and failed starts. No testing section is visible in the supplied text.

## pr-body.v2.md

Cut text: `/srv/lanes/council/OPENQA-UPDATE-20261217-dispvm-prtext-2/round-1/cut-pr-body.v2.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A preloaded disposable can be deleted while it is still starting. When the preload limit goes down, the preload code calls `DispVM.cleanup()` on a preload that hasn't created its domain yet." WITH "Lowering the preload limit can delete a disposable while it starts. The preload code calls `DispVM.cleanup()` before the disposable has a domain."
- REPLACE "`kill()` then reports it as not running, so `cleanup()` deletes it at once, and the start goes on with a qube that qubesd no longer tracks." WITH "`kill()` reports it as not running, so `cleanup()` deletes it immediately. Startup continues without qubesd tracking the qube."
- REPLACE "Here `cleanup()` takes the qube's startup lock instead, as `admin.vm.Remove` does. So it waits until the start is done before it checks whether the qube still exists." WITH "Like `admin.vm.Remove`, `cleanup()` now takes the qube's startup lock. It waits for startup to finish before checking whether the qube still exists."
- REPLACE "In the failed openQA job on 4.3.55 ([job 209536](https://openqa.qubes-os.org/tests/209536))" WITH "In [openQA job 209536](https://openqa.qubes-os.org/tests/209536) on 4.3.55"
- REPLACE "I tested on a bare-metal Qubes OS 4.3.2 machine, comparing the signed `qubes-core-dom0` 4.3.55 from current-testing with this branch built as an RPM." WITH "On bare-metal Qubes OS 4.3.2, I compared signed `qubes-core-dom0` 4.3.55 from current-testing with this branch's RPM."
- REPLACE "A disposable starts too quickly there for `test_016` to hit the race with either package." WITH "With either package, startup was too fast for `test_016` to hit the race."
- REPLACE "TC_21 and TC_20 on `fedora-44-xfce` give the same results with both packages. TC_21's `test_021` fails on both because the machine has no net qube, and TC_20's two GUI tests fail on both with the same errors." WITH "TC_21 and TC_20 on `fedora-44-xfce` give identical results with both packages. TC_21's `test_021` fails because the machine has no net qube. TC_20's two GUI tests fail with the same errors."
- REPLACE "I changed one line in the installed test harness for both packages, because its cleanup reads `default_netvm.name`." WITH "Both packages needed a one-line change to the installed test harness because cleanup reads `default_netvm.name`."
- REPLACE "Also not tested: TC_20 on the Debian and Whonix templates and its `test_100`, and main." WITH "Not tested: TC_20 on Debian and Whonix templates, its `test_100`, and main."

### Reader

1. Lowering the preload limit can remove a disposable from qubesd while it is still starting. The fix makes cleanup wait for startup to finish, following the same locking pattern as `admin.vm.Remove`.

2. Users who lower the preload limit while a disposable is starting can end up with a running domain that qubesd no longer tracks and volumes that can't be removed. This also breaks openQA's `system_tests_dispvm` from `test_016_preload_race_less` onward.

3. `DispVM.cleanup()` acquires the qube's startup lock before checking whether the qube still exists.

4. The release4.3 backport omitted the changes that let `kill()` cancel an ongoing start. Taking the existing startup lock prevents premature deletion without reverting the named disposable fix.

5. Can a failed startup call `cleanup()` while already holding the startup lock? I'd check for deadlocks, verify that concurrent cleanup calls are safe, and run the full `system_tests_dispvm` job in openQA.

6. I skimmed these two sentences:

   > As ben asked in the [status room](https://matrix.to/#/#qubes-audit-status:matrix.org/$qiYSW947nmGtbULpR639GB6ozuGr80HTRy121KF_iAA), this fixes the regression that #1005 brought to release4.3 in qubes-core-dom0 4.3.55, instead of reverting it.

   > Written with AI assistance: AI models traced the failure, wrote the patch and this text and ran the tests, with no check by hand (written by Claude Opus 5.5, reviewed by GPT 6.3 Astra).

7. Yes. The full openQA job hasn't run on this branch. I'd want to see whether the targeted test reproduced the race before the fix and verified both domain and volume cleanup afterward.
