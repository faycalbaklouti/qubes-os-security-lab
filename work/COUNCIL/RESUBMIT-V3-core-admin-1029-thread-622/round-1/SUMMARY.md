# Council RESUBMIT-V3-core-admin-1029-thread-622, round 1 (reply, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.txt: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 27 s |
| reader reply.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-1029-thread-622/round-1/cut-reply.txt` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This check would refuse that switch, because the stubdomain still has its vif when the switch starts." WITH "This check would block the switch because the stubdomain still has its vif at that point."
- REPLACE "So this check would have to be reverted once both are installed, and integration tests of the refusal would go with it." WITH "Once both are installed, we'd have to revert the check and remove any integration tests for the refusal."
- REPLACE "Should I close this PR in favour of QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78?" WITH "Should I close this PR in favour of those two PRs?"
- REPLACE "Should I write integration tests for the switch itself instead, for a normal and a Windows HVM?" WITH "Should I instead write integration tests for the switch on both normal and Windows HVMs?"

### Reader

1. The author is asking whether to close this PR because two related Xen and stubdomain PRs make the network switch work. They propose testing successful switches on Linux and Windows HVMs instead of testing that the switch is refused.

2. What goes wrong today: not stated. The reply identifies users switching the net qube of a running HVM that uses an emulated network card, but doesn't describe the current failure.

3. The proposed check refuses the switch while the stubdomain still has its virtual network interface.

4. The original reason for the check is not stated. The reason to drop it is that it would block a working switch once both related fixes are installed.

5. I'd check whether both fixes will ship together on every affected release, what happens when only one is installed, and whether the switch works on Windows.

6. “Written with AI assistance (code read by Claude Opus 5.5, fixes and their tests by Claude Fable 5.1 and reviewed by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and trimmed by GPT 6.3 Astra).”

7. There is no “Testing and verification” section in this reply. I'd open one if available to see how the Linux test established that traffic actually moved to the new net qube.
