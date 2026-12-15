# Round 1 (shape) responses, REV-999-SHAPE

Author of the patch and of these answers: anthropic/claude-fable-5-2 (lane REV-999-DEDUP). Every point of the three
critics is answered with one of the four outcomes: fixed in the owner, fixed with a new branch, out of scope, or
rejected. "Rejected (no change)" also marks a point where the critic itself asks for no change; the evidence that
none is needed follows it.

| | commit | tree | `git diff --shortstat` against main `54618967` |
|---|---|---|---|
| Round 1 | `8369478a128421e5a2371509d23d2b4cfd92de24` | `26583ee539b0037fc5e9b918e4331a4bd422d55f` | 4 files changed, 116 insertions(+), 14 deletions(-) |
| After these answers | `8ec7b5ccad37beccddc9c6610dbf6289621c434e` | `66e8a93b8dc23cb6823d4fa5112b6f765243a8ed` | 4 files changed, 111 insertions(+), 14 deletions(-) |

The diff shrank by 5 lines and no branch was added. Only `qubes/tests/vm/mix/net.py` and the commit subject
changed. `qubes/firewall.py`, `qubes/vm/mix/net.py` and `qubes/tests/firewall.py` are the same blobs in both commits
(`32a3084a`, `4b7b0243`, `8af83978`).

Evidence paths are relative to the lane dir `/srv/qubes-lab/runs/completion-20261212/REV-999-DEDUP/`. "Revert
check" is `logs/unit/arms/run.txt`: the two touched test modules, run with one piece of the change removed at a
time. The same check on the round-1 tree is `logs/prev-8369478a/arms/run.txt`.

## What changed in the tree

1. `test_190_domain_load_firewall` is deleted (4 lines and the blank line after it).
2. The remaining handler test took its number: `test_190_domain_load_firewall_broken`. Every group in that file
   starts at a multiple of ten (140, 150, 160, 170, 180), so a lone `test_191` would read as a leftover.
3. The comment above that test's last assertion now says what the assertion checks.
4. The commit subject is `firewall: schedule rule expiry on load and clone`. The body is unchanged.

## openai/gpt-6.3-astra (verdict: shrink)

Blocking

1. Delete `test_190_domain_load_firewall` (`qubes/tests/vm/mix/net.py:410-413`). FIXED IN THE OWNER: deleted. My
   own round-1 revert check agrees with the critic. With `load()` not arming the timer, only
   `test_008_load_auto_expire_rules` went red and `test_190` stayed green. With the handler removed, the broken-file
   test went red as well. On the new tree the handler is still covered: `no-domain-load` turns
   `test_190_domain_load_firewall_broken` red (`AssertionError: no logs of level WARNING or higher triggered`), and
   on main's code that test is one of the 5 that fail.

Non-blocking

2. Smallest fix (the production diff does it, in line with Marek's two review comments). REJECTED (no change): none
   asked. The two links are now in `NOTES.md`, because another critic could not find the second comment.
3. State ownership ("No production hunk needs deleting"). REJECTED (no change): none asked.
4. Existing helpers (`Expire.expired` reused; the other three expiry tests filter output, not stored state).
   REJECTED (no change): none asked.
5. Guard coverage (keep `test_010_auto_expire_removed_vm`; keep the malformed-file test "because startup must
   succeed while subsequent firewall access still fails"). REJECTED (no change): both tests stay. The second half
   of that sentence is the last assertion of the malformed-file test; see point 2 of the next section.
6. Scope (the `<` comparison, defaults and offline condition are unchanged; `save()` replaces the list in memory; an
   expiry writes a disposable's remaining rules to disk; `test_006` uses wall time). REJECTED (no change): none
   asked. `NOTES.md` lists these under "Decisions a reviewer might question", and the commit message names the
   `test_006` change.

## anthropic/claude-opus-5-5 (verdict: shrink)

Blocking

1. Delete `test_190_domain_load_firewall` and the blank line after it (`qubes/tests/vm/mix/net.py:410-414`). FIXED
   IN THE OWNER: the same deletion as above. The coverage claim holds: after the deletion all 6 statements the
   commit adds to `qubes/vm/mix/net.py` and all 12 it adds to `qubes/firewall.py` are executed by the two test
   modules (`logs/patch-coverage.txt`).

Non-blocking

2. `qubes/tests/vm/mix/net.py:430-432` passes on base code; drop the three lines, or keep them with a comment that
   says what is checked. FIXED IN THE OWNER, the second alternative: the lines stay and the comment is corrected.
   It said "starting the qube must still fail", and the test starts no qube. It now reads
   `# using the firewall must still fail, not give the default rules`. Why the lines stay:
   - The handler is the first place in qubesd that catches a firewall load error. If it ever fell back to the
     default rules, a qube with a damaged `firewall.xml` would get "accept". The revert check has a new variant that
     makes this change on purpose (`domain-load-defaults`): the only red test is
     `test_190_domain_load_firewall_broken`, at this assertion (`AssertionError: QubesVMError not raised`,
     `logs/unit/arms/domain-load-defaults.txt`).
   - GPT 6.3 Astra asks to keep the test for this reason (its point 5).
   - `.qdb_entries()` stays although the error comes from `vm.firewall`. This test file is one of the few that
     pylint checks (`.pylintrc`, `ignore-paths`), and with a bare `vm.firewall` statement pylint 4.2.0 reports
     `W0104: Statement seems to have no effect` and rates the file 9.96/10 (probe run in the same container, on a
     throwaway copy).
3. Stacked timers can run `save()` twice for one expiry; no change. REJECTED (no change): none asked, and agreed.
   Main arms a timer in every `save()` and keeps no handle. `logs/probe-stacked-timers.txt` runs two `save()` calls
   on one object, on main and on the revision: both arm two timers, both timers fire at the expiry with one more
   `firewall-changed` each, the rule is gone and no timer is left. The two outputs are the same.
4. The subject's "resync" is nowhere in the body, and "load/clone" is a slash pair. FIXED IN THE OWNER: the subject
   is now `firewall: schedule rule expiry on load and clone` (47 characters). The PR title still has the old
   wording, so `planned/push.md` asks the judge to rename the PR to the new subject plus ` [sec:mid]`.
5. A disposable's cloned rules live only in memory, so after a qubesd restart it gets the default rules; check and
   file separately. OUT OF SCOPE, and it already has its own items: QubesOS/qubes-issues#11318 and our open PR
   QubesOS/qubes-core-admin#1000 ("dispvm: save inherited firewall on domain-create-on-disk"), whose commit message
   describes this case. Nothing new is filed, because that would be a duplicate. The two changes do not collide:
   #1000 touches only `qubes/vm/dispvm.py` and its test, and `git apply --check` of its diff passes on this
   revision. `NOTES.md` now says that a disposable created before a qubesd restart is not covered by this fix
   until #1000 is in.

Points from its numbered answers

6. The clone hunk goes past issue #11319, which reports the restart case. REJECTED (kept): the issue names
   `Firewall.clone()` in its cause ("Neither `domain-load` / `Firewall.load()` nor `Firewall.clone()` schedules the
   timer") and in its expected behaviour ("On `domain-load` and `Firewall.clone()` ..."), the PR has covered both
   since it was opened, and the live proof has a disposable case (`proof-for-publish/.../README.md`, check B).
7. `save()` now walks the rules twice. REJECTED (no change): main walked once and the PR three times. One pass
   would need the earliest expiry computed in `save()`'s loop and again for `load()` and `clone()`, which is the
   duplication the revision removes. `NOTES.md` says so.
8. "The notes credit this to Marek's #999 review; I couldn't see that comment." FIXED (in the notes, no code):
   `NOTES.md` links both comments, `discussion_r4892618763` (passes and duplication) and `discussion_r4892909983`
   ("It's okay to simply always load firewall on domain load").
9. The timer no longer re-reads `firewall.xml`, so a hand edit made while qubesd runs is overwritten at the next
   expiry. REJECTED (no change): the reload cannot stay, because a disposable has no `firewall.xml` and a reload
   would replace its inherited rules with the default one (`reload-in-timer` turns `test_009` red).
   `admin.vm.firewall.Set` already writes the file from memory (`qubes/api/admin.py:2374-2375`). `NOTES.md` says so.

## ai-gateway/gemini/gemini-4-neon (verdict: ship)

Blocking: none.

Non-blocking

1. `test_010_auto_expire_removed_vm` calls the private `_expire_rules()` directly; delete only if a maintainer
   prefers that, otherwise keep. REJECTED (kept): it is the only test that fails without the removed-qube check
   (`no-removed-check`), it checks two visible effects (no event, no file), and the other two critics ask to keep
   it. No maintainer comment asks for the opposite, and the repository's own tests call private methods directly
   (`qubes/tests/vm/dispvm.py` calls `dispvm._update_ephemeral_storage()` ten times).

Points from its numbered answers

2. `TestEmitter` and `assertEventFired` exist, and the diff mocks `fire_event` instead. REJECTED (no change):
   `TestVM` in `qubes/tests/firewall.py` is a plain object with its own `fire_event`, not an `Emitter`. Using the
   other helpers would change the fixture of every test in that file. Opus 5.5 reached the same conclusion.
3. `save()` drops expired rules from memory before the file is written, so a failed write still drops them.
   REJECTED (no change): every reader already skips expired rules (`Rule.rule`, `Rule.api_rule`, `qdb_entries()`),
   so nothing can use them.
4. Any process that loads `qubes.xml` online now loads every firewall and arms timers. REJECTED (no change): this
   is what Marek's second comment asks for, and `NOTES.md` lists it.

## Checks on the new tree

All in the same Fedora 41 container as before (Python 3.13.9, pytest 8.3.4, pylint 4.2.0, black 26.12.0,
mypy 1.16.0).

| Check | Result | Log |
|---|---|---|
| The 5 new or changed tests on main's code | 5 failed, 65 passed | `logs/unit/arms/base.txt` |
| Both test modules with the commit | 70 passed, 1 skipped, 2 xfailed | `logs/unit/arms/fix.txt` |
| One piece of the change removed at a time (9 variants) | each turns its test red | `logs/unit/arms/run.txt` |
| black `-l80`, pylint, mypy | 134 files unchanged; 10.00/10 with 0 messages; no issues | `logs/lint/lint-rev.txt` |
| Whole suite | 14 failed, 1076 passed, 36 errors; the same 50 failing tests as main (1072 passed) | `logs/unit/full/rev.txt`, `main.txt` |
| #1036's commit on top | applies with the same patch-id; 75 passed, its own test included | `logs/stack-1036.txt` |
| Backport on `v4.3.53` and on the `release4.3` head | 75 and 76 tests run, OK; 5 fail on the unchanged code | `logs/release43.txt` |

No new live run: the change is in one test file. The package that was tested live was built from the backport
`434fe072`; the backport of the new commit, `274c99c5`, differs from it only in `qubes/tests/vm/mix/net.py`
(`proof-for-publish/.../backport-equivalence.txt`).
