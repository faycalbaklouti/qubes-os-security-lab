# Council REV-11378-MARMAREK-20261218-reply, round 1 (reply, QubesOS/qubes-issues), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 30 s |
| reader reply.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |
| cut title-11378.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 18 s |
| reader title-11378.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |
| cut title-262.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 24 s |
| reader title-262.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.md

Cut text: `/srv/lanes/council/REV-11378-MARMAREK-20261218-reply/round-1/cut-reply.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Agreed, the wildcard rule is a bad idea." WITH "Agreed."
- REPLACE "I checked with only the one-service rule `policy.RegisterArgument +test.Service backend @anyvm allow target=dom0` on 4.3.2 with qubes-core-qrexec-dom0 4.3.15: registering an argument for `test.Service` was allowed and registering one for `test.Service+x` got" WITH "On 4.3.2 with qubes-core-qrexec-dom0 4.3.15, I limited registration to `test.Service` and could register an argument for it, but `test.Service+x` got"
- REPLACE ", so the bug needs a rule that matches any argument and only the qube that rule already trusts can trigger it" WITH ". Only a qube already trusted by a rule matching any argument can trigger the bug"
- REPLACE "I lowered the tag on this issue and on" WITH "I lowered the tag here and on"

### Reader

1. The author confirms that restricting registration to `test.Service` still prevents a call to `test.Service+x`. They’ve lowered the priority of both the issue and the related PR because triggering the bug requires broader trust.

2. The bug itself and its effect on users are not stated. Only a qube trusted by a rule matching any argument can trigger it.

3. The author changed both tags from `[bug:mid]` to `[bug:low]`. What the code change does is not stated.

4. The narrower trust requirement limits who can trigger the bug, which justifies lowering its priority.

5. I’d check the exact policy rules and the result with a rule matching any argument. I’d also read the linked PR to see what it fixes.

6. “Written with AI assistance (live check run by Claude Opus 5.5, reply drafted by Claude Fable 5.1, checked by GPT 6.3 Astra).”

7. There’s no “Testing and verification” section. I’d open the proof page to check the policy rules behind the priority decision.

## title-11378.txt

Cut text: `/srv/lanes/council/REV-11378-MARMAREK-20261218-reply/round-1/cut-title-11378.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "a service name containing '+'" WITH "a service name with '+'"

### Reader

1. This is a low-priority qrexec bug. Registering an argument for a service whose name contains `+` causes qrexec to refuse subsequent calls.

2. qrexec refuses calls after that registration. Which calls fail and who is affected are not stated.

3. Not stated.

4. Not stated.

5. Does the failure affect only that service or all qrexec calls? How long does it last? I’d check the reproducer and whether the fix preserves existing service argument handling.

6. None.

7. Yes. I’d want to see which calls fail before the fix and succeed afterward. No testing section is visible in the supplied text.

## title-262.txt

Cut text: `/srv/lanes/council/REV-11378-MARMAREK-20261218-reply/round-1/cut-title-262.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This proposes checking a policy rule before `policy.RegisterArgument` writes it. The title labels it a low-priority bug.

2. Not stated.

3. It checks the rule before writing it.

4. Not stated.

5. What invalid rule can be written today, what happens when it is written, and does the check leave the existing policy intact on failure?

6. None.

7. No. There is no “Testing and verification” section in the rendered text.
