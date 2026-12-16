# Council RESUBMIT-V3-core-qrexec-2-PR-262-body, round 1 (prose, QubesOS/qubes-core-qrexec), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 37 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 22 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-qrexec-2-PR-262-body/round-1/cut-body-r1.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "`policy.RegisterArgument` appends a rule to `60-registered-arguments.policy` using the service name from the call's argument, and it doesn't check that name. If the name contains `+` or is empty, the line it writes is one the policy parser rejects. After that the policy doesn't load, and qrexec denies every call that needs it until someone fixes the file." WITH "A bad registration can prevent the policy from loading. Until someone fixes the file, qrexec denies every call that needs that policy. `policy.RegisterArgument` appends a rule to `60-registered-arguments.policy` without checking the service name from the call's argument. The parser rejects the rule if the name contains `+` or is empty."
- REPLACE "This can only happen if a policy lets a qube register arguments for any service name." WITH "This requires a policy that lets a qube register arguments for any service name."
- REPLACE "With this change, the script formats the rule first and checks it with the parser's one-line check, `Rule.from_line()`." WITH "The script now formats the rule and checks it with `Rule.from_line()`."
- REPLACE "If the rule doesn't parse, the script refuses the registration with the parser's reason, the same way it refuses a duplicate, and writes nothing." WITH "On a parse error, the script refuses registration as it would a duplicate, reports the parser's reason and writes nothing."
- REPLACE "Before the change, the 4.3.15 script and the one on `main` both wrote the line for a name with `+` and for an empty name, and the parser then rejected the file." WITH "Both 4.3.15 and `main` wrote rules for names containing `+` and for empty names. The parser rejected the resulting file."
- REPLACE "With the change, the script refused both names, wrote nothing, and the policy still loaded. With the dom0 package built with the change, a normal registration still wrote the rule, the registered call ran, and registering the same argument again was still refused." WITH "The fixed script refused both names, wrote nothing and left the policy loadable. With the patched dom0 package, a normal registration wrote the rule, the registered call ran and duplicate registration was refused."
- REPLACE "I kept the bad line out of the machine's own policy, so I didn't see every call get denied; that part follows from the source. Full logs are on PROOF_URL." WITH "I kept the bad line out of the live policy, so the denial of all affected calls follows from the source, not the run (full logs: PROOF_URL)."

### Reader

1. A qube allowed to register arguments for arbitrary services can accidentally or deliberately break qrexec policy loading. The change checks the generated rule with the policy parser before writing it.

2. An empty service name or one containing `+` produces an invalid rule. Everyone whose calls depend on that policy gets denied until someone repairs the file. The documented `+u2f.Authenticate` configuration is unaffected.

3. The script passes the formatted rule to `Rule.from_line()`. If parsing fails, it rejects the registration, reports the reason and leaves the file untouched.

4. Using the policy parser checks the exact rule that would be written and avoids duplicating its validation logic. The latter is implicit.

5. Does `Rule.from_line()` apply the same checks as loading the policy file? I'd check that both malformed inputs leave the file unchanged, valid registrations still work, and duplicate registrations retain their existing behavior.

6. “Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a container, with nothing checked by hand.”

7. Yes. I'd want to see that the live test reproduced the policy failure before the fix and that unrelated calls continued to work after a rejected registration.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-qrexec-2-PR-262-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This concerns how `policy.RegisterArgument` handles a policy rule. The proposal is to check the rule before writing it.

2. Not stated.

3. It checks the rule before writing it. What the check covers is not stated.

4. Not stated.

5. What invalid rule can be written today? What happens when it is written? Does the change use the existing policy parser, leave the policy untouched on failure, and still accept valid rules?

6. None.

7. Yes. I'd want to see the failing case and confirm that valid registrations still work. No such section was visible in the supplied text.
