# Council RESUBMIT-V3-core-admin-1029-ben3-reply, round 1 (reply, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.txt: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 31 s |
| reader reply.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-ben3-reply/round-1/cut-reply.txt` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The default_netvm loop no longer stops at the first qube that fails." WITH "One qube's failure no longer stops the `default_netvm` loop."
- REPLACE "A new first commit catches the error for each qube in `on_property_set_default_netvm()`, logs it on that qube's log and goes on with the others." WITH "In the new first commit, `on_property_set_default_netvm()` catches each qube's error and writes it to that qube's log."
- REPLACE "The Admin API call then returns and the new default is saved, so one failed detach no longer keeps the qubes after it on the old net qube." WITH "The Admin API call returns and the new default is saved. A failed detach no longer leaves later qubes on the old net qube."
- REPLACE "The qube whose detach failed can still keep its old interface, also when the new default is none, and setting the same default again doesn't retry the detach." WITH "After a failed detach, the qube can keep its old interface even when the new default is none. Reapplying the same default doesn't retry the detach."
- REPLACE "(nothing in qubesd does that today)" WITH "(qubesd doesn't do this today)"

### Reader

1. Changing the default net qube should still update the other qubes if one fails to detach. The PR remains a draft because the author wants a decision on whether to block traffic through the old net qube when that happens.

2. A failed detach leaves later qubes using the old net qube. The qube that failed can also retain its old interface even when the user sets the default to none. Reapplying the same default doesn't retry the detach.

3. The handler catches and logs errors per qube, continues updating the remaining qubes, and lets the Admin API call return and save the new default.

4. It follows the existing error handling for attachment failures when a net qube starts. Whether logging alone is sufficient for a failed detach remains open.

5. Can the affected qube still send traffic through the old net qube after the default changes to none? How would the user notice and recover from that state? I'd want those answers before deciding whether a warning is enough.

6. “Written with AI assistance (change, tests and live runs by Claude Opus 5.5 and reviewed by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and trimmed by GPT 6.3 Astra).”

7. There's no “Testing and verification” section in this reply. I'd open it on the PR to check whether the live tests measured actual traffic after a failed detach, rather than just confirming that the old interface remained.
