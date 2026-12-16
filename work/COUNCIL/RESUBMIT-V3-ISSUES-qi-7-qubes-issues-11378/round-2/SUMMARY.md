# Council RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11378, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 18 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 2 | not stated: 2, 3 | 23 s |

RESULT: blocking (2 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11378/round-2/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When a qube uses `policy.RegisterArgument` to register an argument for a service name that contains `+`, the policy daemon can no longer load the policy." WITH "If a qube registers an argument for a service name containing `+` through `policy.RegisterArgument`, the policy daemon can no longer load the policy."
- REPLACE "After that, qrexec refuses calls from qubes, such as `qubes.GetDate`." WITH "qrexec then refuses calls from qubes."
- REPLACE "This needs a rule that allows the qube to register arguments for any service name." WITH "This requires a rule allowing the qube to register arguments for any service name."
- REPLACE "Run these in dom0. Step 3 expects that no arguments are registered yet, so `ls` reports that the file is missing." WITH "Run in dom0 with no arguments registered. In step 3, `ls` should report a missing file."
- DELETE "The policy then fails to load at that line."
- REPLACE "I didn't try removing only the bad line, but I think it works too, because the error names only that line." WITH "Removing just that line should work because the error names only that line, but I didn't test it."
- REPLACE "The fix is in QubesOS/qubes-core-qrexec#262, which validates the service name and the argument before writing them." WITH "QubesOS/qubes-core-qrexec#262 fixes this by validating the service name and argument before writing them."
- REPLACE "Today the file is created `-rw-------` and owned by user." WITH "Currently, the file is created `-rw-------`, owned by user."
- REPLACE "The steps, the script and the full log of this run are on the [proof page](PROOF_URL)." WITH "The [proof page](PROOF_URL) has the steps, script and full log."

### Reader

1. A qube with unrestricted argument registration can write an invalid service name into the qrexec policy. The policy daemon then fails to load the policy, disrupting unrelated calls from qubes.

2. Users who allow a qube to register arguments for any service name can lose qrexec functionality across qubes. Default installations are unaffected.

3. QubesOS/qubes-core-qrexec#262 validates the service name and argument before writing them. It also changes the generated file's permissions to `0664` and its group to `qubes`.

4. Validating both fields prevents invalid entries from reaching the policy file. The permissions change follows the policy admin API's convention, but the text doesn't explain why it belongs in this fix.

5. I'd check that invalid registrations leave the existing policy intact, valid registrations still work, and unrelated calls continue to succeed. I'd also ask why the permissions change is necessary and whether removing just the offending line restores service.

6. I would have skimmed these sentences:
   - “The PR also creates the file with mode 0664 and group qubes, as the policy admin API does.”
   - “Currently, the file is created `-rw-------`, owned by user.”
   - “The proof page has the steps, script and full log.”

7. There is no “Testing and verification” section. I'd open “Decisive output” to see the policy parser error and confirm that the failed date request followed the successful registration.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11378/round-2/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "with a plus sign" WITH "containing '+'"

### Reader

1. A qube registers an argument for a service whose name contains `+`. After that, qrexec refuses calls.

2. qrexec refuses calls. Which callers and services are affected is not stated.

3. Not stated.

4. Not stated.

5. Does the failure affect only that service, all calls involving that qube, or other qubes too? How long does it last? Does the fix preserve valid service names and arguments?

6. None.

7. Yes, if available. I'd want to see which calls fail before the fix and whether ordinary calls still work afterward. The title alone doesn't show a testing section.
