# Council RESUBMIT-V3-core-qrexec-2-PR-262-body, round 2 (prose, QubesOS/qubes-core-qrexec), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 26 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-qrexec-2-PR-262-body/round-2/cut-body.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A bad registration can prevent the policy from loading. Until someone fixes the file, qrexec denies every call that needs that policy." WITH "If a bad registration prevents the policy from loading, qrexec denies every call that needs it until someone fixes the file."
- REPLACE "The script now formats the rule and checks it with `Rule.from_line()`." WITH "The script now checks the formatted rule with `Rule.from_line()`."
- REPLACE "On a parse error, the script refuses registration" WITH "On a parse error, it refuses registration"
- REPLACE "Both 4.3.15 and `main` wrote rules for names containing `+` and for empty names. The parser rejected the resulting file." WITH "4.3.15 and `main` wrote rules for empty names and names containing `+`, but the parser rejected the file."

### Reader

1. `policy.RegisterArgument` can write a malformed rule that prevents qrexec from loading its policy. The change validates the rule with the policy parser before writing it.

2. A qube allowed to register arguments for arbitrary services can supply an empty service name or one containing `+`. This breaks policy loading for everyone who needs that policy until someone repairs the file. The documented `+u2f.Authenticate` rule is unaffected.

3. The script calls `Rule.from_line()` on the formatted rule. If parsing fails, it refuses registration, reports the parser error and leaves the file untouched.

4. Using the policy parser checks the actual rule that would be written against the same syntax requirements it must meet when loaded.

5. I'd check that both malformed names leave the file unchanged, that valid registrations and duplicates retain their existing behavior, and that the parser sees exactly what the script would append.

6. I skimmed: “Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a container, with nothing checked by hand.”

7. Yes. I'd want to see that a bad registration actually disrupted unrelated calls before the fix, and that those calls and normal U2F registration still work afterward.
