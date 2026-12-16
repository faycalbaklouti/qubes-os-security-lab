# Council RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11378, round 3 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11378/round-3/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "If a qube registers an argument for a service name containing a plus sign, the policy daemon can no longer load the policy. qrexec then refuses calls from qubes." WITH "If a qube registers an argument for a service name containing `+`, the policy daemon can't load the policy, so qrexec refuses calls from qubes."
- REPLACE "This requires a rule that allows the qube to call `policy.RegisterArgument` for any service name." WITH "This requires a rule allowing the qube to call `policy.RegisterArgument` for any service name."
- REPLACE "The service checks the argument, but it" WITH "The service checks the argument but"
- REPLACE "Removing just that line should work because the error names only that line, but I didn't test it." WITH "Removing that line alone should work (untested): it's the only line the error names."
- REPLACE "To avoid the problem, don't allow `policy.RegisterArgument` with a wildcard service." WITH "Prevention: don't allow `policy.RegisterArgument` with a wildcard service."

### Reader

1. A qube allowed to register arguments for arbitrary services can write an invalid service name into the qrexec policy. The policy daemon then fails to load the policy, breaking unrelated qrexec calls too.

2. Users who allow `policy.RegisterArgument` with a wildcard service name can have qrexec calls from qubes refused. Default installations are unaffected.

3. QubesOS/qubes-core-qrexec#262 validates both the service name and the argument before writing them to the policy file.

4. The registration service already checks the argument but writes the service name unchecked. Validating both before writing prevents an invalid registration from breaking the shared policy.

5. I'd check that the fix rejects the invalid registration without changing the existing policy, that valid registrations still work, and that unrelated calls continue to succeed. I'd also ask whether removing just the offending line restores service.

6. I skimmed the longer command sequences in steps 3 and 5. I would have skipped these sentences:
   - “To clean up, remove the two qubes, `/etc/qubes/policy.d/30-test.policy` and `/etc/qubes/policy.d/60-registered-arguments.policy`.”
   - “The [proof page](PROOF_URL) has the steps, script and full log.”
   - “Written with AI assistance: AI models found the bug, ran the steps on a Qubes OS 4.3.2 test install and wrote this text, and nobody checked it by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive output” to check that the daemon's load error identifies the newly registered service name and that the unrelated call worked immediately before registration.
