# Council RESUBMIT-V3-core-admin-2-PR-1041-body, round 2 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 55 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 45 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 18 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-2-PR-1041-body/round-2/cut-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Lines starting with `policy:` evaluate the installed policy with the qrexec policy parser." WITH "`policy:` lines show the qrexec parser's evaluation of the installed policy."
- REPLACE "The event lines list what an `admin.Events` client received." WITH "Event lines show what an `admin.Events` client received."
- REPLACE "The policy evaluator and the event listener are defined at the top of [the script]" WITH "Both are defined at the top of [the script]"
- REPLACE "In A5 and B5, halted qubes still pick up a new template at once." WITH "In A5 and B5, halted qubes switch templates immediately."
- REPLACE "In E, a running disposable with `auto_cleanup` enabled still refuses the change." WITH "In E, a running disposable with `auto_cleanup` enabled refuses the change."
- REPLACE "Section G changes the template of the halted disposable template, so the new code returns at once for that change." WITH "In G, the disposable template is halted when its template changes, so the new code returns immediately."
- REPLACE "I repeated section G with this commit. The two shutdowns took 12 s and 8 s" WITH "On repeating G with this commit, shutdowns took 12 s and 8 s"
- REPLACE "Once timestamps and disposable names are normalized, this log differs from the one with the installed package only in the run label and the package release." WITH "After normalizing timestamps and disposable names, only the run label and package release differ from the installed package's log."
- REPLACE "Unit tests on main, with the new test, with the fix and with the fix reverted" WITH "Unit tests: main, new test only, fix applied and fix reverted"
- REPLACE "The black and mypy output is complete. The pylint and `./run-tests` output is cut to its end, with a link to each complete log." WITH "Black and mypy output is complete. Only the end of each pylint and `./run-tests` log is shown."
- REPLACE "The logs of the fix are in `fix-02e01cde`, the commit that was tested, which has the same tree as this one." WITH "The logs are in `fix-02e01cde`. The tested commit has the same tree as this one."
- REPLACE "Both runs end with the same 14 failures and 36 errors, all in storage pool tests. In both logs, 37 of them can't find a `mkfs` tool, 4 can't find an unused loop device, and 9 find a test directory that already exists." WITH "Both runs have the same 14 failures and 36 errors in storage pool tests: 37 lack a `mkfs` tool, 4 lack a free loop device, and 9 find an existing test directory."

### Reader

1. A running qube can get the policy permissions of its next template while it still runs the old one. This PR fixes the order in which Qubes records a deferred template change and updates the qube's tags.

2. On Qubes OS 4.4.1 (development), switching a running Whonix-Workstation to Fedora immediately lets it read the dom0 clock, which Whonix policy forbids. The tag mismatch also affects Kicksecure and changes in the opposite direction. Qubes OS 4.3 is unaffected.

3. It records the old template as `active_template` in `property-pre-set:template`, before the extensions update their tags. The tags then follow the new template at shutdown.

4. The current handlers run in the wrong order. Recording the active template earlier gives every handler the same view of what's running and follows the existing pattern for deferred NetVM changes.

5. I'd check what happens if a later pre-set handler rejects the change, whether switching templates several times before shutdown preserves the original active template, and whether leaving `gui-events-max-delay` unset after switching back is intentional.

6. I would have skimmed these sentences:

   > I installed `qubes-core-dom0` built from `main` with and without this commit.

   > Without this commit, the call above succeeds right after the template change.

   > The two updated unit tests fail on `main` and pass with this commit, and lint passes.

   > Written with AI assistance: AI models found the bug, wrote the patch, tests and this text, and ran them in a Qubes OS 4.4.1 virtual machine and a container, with no check by hand.

7. There is no collapsed “Testing and verification” section in the rendered text. Its contents appear to be visible already. If it were collapsed, I'd open it to check the policy decision before and after shutdown and see what the Kicksecure test actually covered.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-2-PR-1041-body/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This changes when `active_template` is set. The title suggests an ordering bug during template changes.

2. Not stated.

3. Set `active_template` before changing the template.

4. Not stated.

5. What observes the wrong value today? Does setting `active_template` earlier leave it incorrect if the template change fails?

6. None.

7. Yes. I'd want to see the failure this fixes and how the new ordering prevents it. No “Testing and verification” section is visible in the supplied text.
