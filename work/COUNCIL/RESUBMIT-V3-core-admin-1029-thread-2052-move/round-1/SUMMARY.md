# Council RESUBMIT-V3-core-admin-1029-thread-2052-move, round 1 (reply, QubesOS/qubes-core-admin), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.txt: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 35 s |
| reader reply.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-thread-2052-move/round-1/cut-reply.txt` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Done in MOVE_PR_URL, opened as a draft." WITH "Done in draft PR MOVE_PR_URL."
- REPLACE "Moving the detach also fixes" WITH "This also fixes"
- REPLACE "every running qube that uses the default" WITH "every running qube using the default"
- REPLACE "That PR is a draft because a libvirt error while detaching now comes after the new value is stored." WITH "It's a draft because libvirt can now fail to detach after netvm is stored."
- REPLACE "Should a failed detach there be a reported error, as a failed attach is today, or should it fail closed and cut the qube off?" WITH "Should we report detach failures as we do attach failures, or fail closed and disconnect the qube?"

### Reader

1. The draft moves network detachment from the pre-set handler to the set handler. It fixes an unintended disconnection but leaves an unresolved question about what to do when libvirt fails to detach the old interface.

2. Setting `default_netvm` to its current value disconnects every running qube that uses the default. The pre-set handler detaches their interfaces, but the reset handler sees no change and never reattaches them.

3. The pre-set handler only validates the new net qube. The set handler detaches the old interface immediately before attaching the new one and records the deferred change for paused qubes.

4. Moving detachment prevents a no-op reset from disconnecting qubes. The trade-off is that detachment can now fail after the new `netvm` value has been stored.

5. I'd check whether a failed detach can leave traffic flowing through a net qube the user believes they've removed. How would we reliably disconnect the qube if libvirt refuses the detach? I'd also want a recovery path that works when the user repeats the operation. `MOVE_PR_URL` still needs the actual draft link.

6. “Done in draft PR MOVE_PR_URL.”

   “Written with AI assistance (change and tests by Claude Opus 5.5, reviewed by GPT 6.3 Astra, reply drafted by Claude Fable 5.1 and trimmed by GPT 6.3 Astra).”

7. Yes, but there's no such section in this reply. I'd look for it in the draft PR to check the no-op reset, paused qubes, and the behavior after a failed detach.
