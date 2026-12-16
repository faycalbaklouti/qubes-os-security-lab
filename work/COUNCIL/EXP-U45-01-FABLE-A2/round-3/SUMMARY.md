# Council EXP-U45-01-FABLE-A2, round 3 (prose, QubesOS/qubes-ansible), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut pr-title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 28 s |
| reader pr-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |
| cut pr-body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 56 s |
| reader pr-body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 47 s |
| cut commit-messages.txt: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 43 s |
| reader commit-messages.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## pr-title.txt

Cut text: `/srv/lanes/council/EXP-U45-01-FABLE-A2/round-3/cut-pr-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The proxy should create a fresh management disposable every time. The title marks this as a medium-priority security fix.

2. Not stated. The title suggests the proxy can reuse a disposable, but doesn't say what goes wrong or who is affected.

3. The proxy always creates a new management disposable.

4. Not stated.

5. When does the proxy currently reuse a disposable? What security boundary does that compromise? I'd also check that the new disposable is cleaned up on both success and failure.

6. None. I read the whole title.

7. Yes. I'd want to see what security impact was demonstrated and whether ordinary playbook runs still work.

## pr-body.md

Cut text: `/srv/lanes/council/EXP-U45-01-FABLE-A2/round-3/cut-pr-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The proxy strategy runs a play in any existing qube named `disp-mgmt-<target>`, as if it were the target's management disposable." WITH "The proxy strategy accepts any existing qube named `disp-mgmt-<target>` as the target's management disposable."
- REPLACE "Plays from a management qube aren't affected, because the policy helper grants rules only to disposables that the management qube created." WITH "Plays from a management qube aren't affected: the policy helper grants rules only to disposables it created."
- REPLACE "I showed this on Qubes OS 4.3.2 with qubes-ansible 1.4.3: the restored qube's own service ran a command as root in the target and read its inventory variable." WITH "On Qubes OS 4.3.2 with qubes-ansible 1.4.3, the restored qube's own service ran a command as root in the target and read its inventory variable."
- DELETE ", such as one that failed to start,"
- REPLACE "If a qube with the new name exists anyway, qubesd refuses to create it and the play fails for that host." WITH "If the name is already in use, qubesd refuses creation and the play fails for that host."
- REPLACE "Once the disposable has started, the proxy also undoes each completed setup step in reverse order when a later setup step fails." WITH "After the disposable starts, the proxy undoes completed setup steps in reverse order if a later setup step fails."
- REPLACE "Currently a failure while adding the qrexec rules leaves the disposable running, and with a new disposable per run each such failure would leave one more behind." WITH "Currently, adding the qrexec rules can fail and leave the disposable running. With a new disposable per run, each such failure would leave another behind."
- REPLACE "A disposable that fails to start still stays behind, halted, with qubesd 4.3.53." WITH "qubesd 4.3.53 leaves a disposable halted if it fails to start."
- REPLACE "The private volume of that qube carries its own `qubes.AnsibleVM`." WITH "Its private volume carries its own `qubes.AnsibleVM`."
- REPLACE "With this branch, a second run passed, and so did one play for two hosts, one of them with a 31-character name." WITH "On this branch, a second run and a play for two hosts both passed. One host had a 31-character name."
- REPLACE "The two new tests fail with 1.4.3, main and main again, and pass with this branch. All 18 tests in `tests/qubes/test_proxy.py` pass with this branch, and the 16 old ones pass on main." WITH "The two new tests fail on 1.4.3 and both runs of main. All 18 tests in `tests/qubes/test_proxy.py` pass on this branch, and the 16 old ones pass on main."
- REPLACE "Not tested: qubesd 4.3.55, so the sentence about it comes from the source of QubesOS/qubes-core-admin@3b2dcc1b. The other modules of `tests/qubes/` didn't run either." WITH "Not tested: qubesd 4.3.55 (source only: QubesOS/qubes-core-admin@3b2dcc1b) and the other modules of `tests/qubes/`."

### Reader

1. This fixes a trust problem in how qubes-ansible chooses a management disposable. A play run from dom0 can give an existing, untrusted qube root access to the target. The proxy will instead create a fresh disposable for each run and clean up after setup failures.

2. Users who restore an untrusted backup, even in paranoid mode, and subsequently run Ansible plays from dom0 can give a restored qube root access to an existing target and expose its inventory variables. This requires the optional qubes-ansible package in dom0. Plays run from a management qube aren't affected.

3. The proxy creates a new disposable with a randomized name for every run. If creation fails because the name is taken, the play fails for that host. The proxy also reverses completed setup steps if a subsequent step fails after startup. Policies and scripts that rely on the old fixed name will need updating.

4. Creating the disposable establishes that the proxy owns it. Randomizing the name prevents leftovers from blocking subsequent runs. Cleanup matters because otherwise repeated setup failures would accumulate disposables.

5. I'd check whether the naming change affects any shipped policies or documented workflows, whether cleanup handles partial setup correctly, and which failed-start behavior was actually observed on each qubesd version. The word “should” leaves the last point open.

6. I would have skimmed these two sentences:

   > Since QubesOS/qubes-core-admin@3b2dcc1b, in 4.3.55, qubesd should delete it.

   > Written with AI assistance: AI models found the bug, wrote the fix, the tests and this text, and ran the tests on Qubes OS 4.3.2, with no step checked by hand (models: code by Claude Opus 5.5; commit messages by Claude Fable 5.1 and Claude Opus 5.5; text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon).

7. Yes. The description makes the security impact clear enough to warrant checking the evidence. I'd particularly want to see the before and after results, the normal management-qube workflow, and what happened when setup or startup failed.

## commit-messages.txt

Cut text: `/srv/lanes/council/EXP-U45-01-FABLE-A2/round-3/cut-commit-messages.txt` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The qubes_proxy strategy accepts" WITH "qubes_proxy accepts"
- REPLACE "Create a new disposable on every run, named" WITH "Name each run's new disposable"
- REPLACE "Unlike a fixed name, the random part means that a" WITH "With a random suffix, a"
- DELETE ", such as one that failed to start,"
- REPLACE "Once the disposable has started" WITH "After the disposable starts"
- REPLACE "also when a later setup step fails" WITH "even if a later setup step fails"
- REPLACE "instead of in that qube" WITH "instead"
- DELETE ", which left it running before"

### Reader

1. The proxy trusts an existing qube based on its name alone. The change makes each play use a fresh management disposable and cleans it up if setup fails.

2. Someone who restores an untrusted backup, even in paranoid mode, and later runs an Ansible play from dom0 can give a restored qube root access to a target outside the backup. The restored qube also receives the play and the target's variables.

3. The proxy creates a new disposable with a randomized name, fails the play for that host if the name is taken, and undoes completed setup steps in reverse order. Two tests cover reuse of an existing qube and cleanup after a policy setup failure.

4. Creating a fresh disposable avoids trusting an existing qube. The random suffix keeps leftovers from blocking later runs, and cleanup prevents failed runs from accumulating disposables.

5. I'd check that cleanup removes the temporary qrexec rules as well as stopping the disposable, and that the naming change is documented for users with custom policies or scripts.

6. I would have skimmed this sentence: “Name each run's new disposable disp-mgmt- plus up to 12 characters of the target name, a hyphen and 8 random hex digits (31 characters at most).”

7. Yes. I'd want to see the before-and-after results on a live Qubes system and confirm that ordinary plays still work. The rendered commit messages don't include a “Testing and verification” section.
