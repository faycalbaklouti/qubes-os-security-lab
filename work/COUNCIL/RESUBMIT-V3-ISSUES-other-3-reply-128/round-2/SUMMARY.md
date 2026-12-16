# Council RESUBMIT-V3-ISSUES-other-3-reply-128, round 2 (reply, mirage/mirage-net-xen), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 32 s |
| reader reply.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-3-reply-128/round-2/cut-reply.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Only an unknown TX response status still ends `listen`:" WITH "Only an unknown TX response status still does:"
- REPLACE "when the grant copy fails, the backend replies ERROR for that fragment, then fails." WITH "on a grant copy failure, the backend replies ERROR for that fragment, then fails."
- REPLACE "`check_reply` explicitly matches DROPPED, NULL and ERROR and calls failwith" WITH "`check_reply` matches DROPPED, NULL and ERROR and calls failwith"
- REPLACE "We can run these reproducers against your PR as we did for mirage/shared-memory-ring#47. Log of today's run against it:" WITH "We can run these reproducers against your PR too. Today's run against mirage/shared-memory-ring#47:"

### Reader

1. This is a follow-up on three network driver failure cases after retesting with mirage/shared-memory-ring#47. That fix addresses part of the first case, but the remaining failures still reproduce.

2. The frontend stops listening on an unknown TX response status. A backend grant copy failure leaves the second packet fragment unanswered. The frontend also sends exceptions from recognized non-OK write responses to the asynchronous exception hook. The effect on users of the affected unikernels is not stated.

3. With shared-memory-ring#47, an oversized RX batch and `req_prod = 9999` no longer stop `listen`. The author isn't proposing a PR.

4. Not stated.

5. There's nothing to merge here. I'd ask what the affected unikernel does when the exception reaches the hook, and whether the unanswered fragment stalls subsequent traffic.

6. “Written with AI assistance (code reading and harness re-run, Claude Opus 5.5; text, Claude Fable 5.1 with code links added by Claude Opus 5.5; review, GPT 6.3 Astra).”

7. There is no “Testing and verification” section. I'd open the linked rerun results to see which failures the harness observed with #47 and which conclusions come from reading the code.
