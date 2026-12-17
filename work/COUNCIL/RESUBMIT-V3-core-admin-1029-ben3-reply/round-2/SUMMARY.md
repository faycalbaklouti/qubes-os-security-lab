# Council RESUBMIT-V3-core-admin-1029-ben3-reply, round 2 (reply, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply-r2.txt: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 36 s |
| reader reply-r2.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply-r2.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-ben3-reply/round-2/cut-reply-r2.txt` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A libvirt error for one qube no longer stops the `default_netvm` loop." WITH "One qube's libvirt error no longer stops the `default_netvm` loop."
- REPLACE "catches each qube's error and writes it to that qube's log." WITH "catches each error and writes it to the qube's log."
- REPLACE "`on_domain_started_net()` already does the same for an attach error when a net qube starts." WITH "`on_domain_started_net()` already handles attach errors this way when a net qube starts."
- REPLACE "That's why the PR is still a draft." WITH "So the PR stays a draft."

### Reader

1. The PR changes how qubesd handles libvirt errors when switching the default net qube. It stays a draft because a qube whose detach fails can retain its old network connection, and the author wants a decision on whether to block that traffic.

2. A failed detach stops the loop, leaving later qubes on the old net qube. Users who set the default to `none` can also have a qube retain its old interface. Reapplying the same default doesn't retry the detach.

3. The handler catches and logs each qube's libvirt error, continues processing the remaining qubes, and lets the Admin API call return and save the new default.

4. The existing `on_domain_started_net()` handler already treats attach errors this way. One qube's failure shouldn't prevent the others from switching.

5. Can the failed qube still send traffic through the old net qube after the default is set to `none`? How does the caller learn that the change only partially succeeded, and how can the user retry the detach?

6. “Written with AI assistance (change, tests and live runs by Claude Opus 5.5 and reviewed by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and trimmed by GPT 6.3 Astra).”

7. Yes. I'd want to see whether the live test checked actual traffic after a failed detach, as well as whether the remaining qubes switched. There's no “Testing and verification” section in this reply.
