# Council RESUBMIT-V3-core-admin-client-2-PR-547-prose, round 1 (prose, QubesOS/qubes-core-admin-client), author claude-fable-5-1+claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 31 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-client-2-PR-547-prose/round-1/cut-body-r1.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Removing several qubes with one qvm-remove command crashes with an AssertionError traceback when a later qube is still in use, instead of saying where it is used." WITH "If a later qube is still in use, `qvm-remove` crashes with an AssertionError traceback instead of reporting where it is used."
- REPLACE "The dependency check then creates a new dom0 object, and reading its class calls `admin.vm.List`, which on dom0 lists all the qubes." WITH "The dependency check recreates the dom0 object. Reading its class calls `admin.vm.List`, which returns all qubes on dom0."
- REPLACE "`klass` now takes the line of the qube itself from the reply, so dom0 gets its class from its own line." WITH "`klass` now reads the requested qube's class from its own line."
- DELETE "Other qubes still get a one-line reply, so nothing changes for them."
- DELETE "The second commit adds a unit test with a two-line reply."
- REPLACE "One limitation: a qube whose policy hides dom0 from `admin.vm.List` now gets a KeyError on dom0's klass where it got an AssertionError before." WITH "If policy hides dom0 from `admin.vm.List`, reading dom0's class now raises KeyError instead of AssertionError."
- REPLACE "I did not test on bare metal, and main itself only through the unit tests." WITH "I ran only unit tests on main and did no bare-metal testing."

### Reader

1. This fixes a crash in `qvm-remove` when removing several qubes in one command. After the first removal clears the cache, looking up dom0's class gets a list of all qubes, but the client expects exactly one entry.

2. Users removing multiple qubes get an `AssertionError` traceback instead of an explanation of where a later qube is still in use.

3. `QubesVM.klass` reads the class from the entry matching the requested qube. If policy hides dom0, the lookup now raises `KeyError`.

4. The reply can legitimately contain multiple qubes. Selecting the requested entry removes the incorrect assumption that the reply contains exactly one.

5. I'd check that the lookup matches the exact qube name, that single-entry replies still work, and that the regression test exercises the cache invalidation. Does the `KeyError` reach the user as another traceback when policy hides dom0?

6. I skimmed the disclosure:

   > Written with AI assistance: a user reported the crash, and AI models found the cause, wrote the fix, the test and this description, and ran the tests in a Qubes OS 4.3.2 lab and in the CI container, with no step checked by hand.

7. Yes. I'd want to see the dependency message after the fix and whether the tests cover the policy-restricted case.
