# Council EXP-U69-netback-zc-addendum, round 2 (mail, xen-project/xen), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut mail.txt: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 37 s |
| reader mail.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## mail.txt

Cut text: `/srv/lanes/council/EXP-U69-netback-zc-addendum/round-2/cut-mail.txt` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The fault also shows up on Linux 6.12.122" WITH "The fault also occurs on Linux 6.12.122"
- REPLACE "With routing, as in the Qubes OS net qube I tested with its inter-qube forwarding rule," WITH "With the Qubes OS net qube routing under its inter-qube forwarding rule,"
- REPLACE "The finding, the new proof and the tracker that holds them are public:" WITH "The finding, new proof and tracker are public:"
- REPLACE "The attacker is still a guest that disconnects its own vif" WITH "The attacking guest disconnects its own vif"
- REPLACE "The net qube ran the 6.12.122-1 kernel package of Qubes OS R4.3" WITH "The net qube ran the Qubes OS R4.3 kernel package 6.12.122-1"
- DELETE " as before"
- REPLACE "With the RCU section added," WITH "With the RCU section,"
- REPLACE "That is why routed packets completed in the RX thread on 6.18." WITH "So routed packets completed in the RX thread on 6.18."

### Reader

1. This is a follow-up to a xen-netback use-after-free report. It extends the reproduction to Linux 6.12.122 with bridged networking and explains why routed networking behaved differently on 6.12 and 6.18.

2. A guest disconnecting its network interface while the backend forwards its packets can cause the backend kernel to write to freed memory and crash. The reported crashes required an artificial delay. The author didn't test bridged disconnects without it.

3. The mail reports that adding an RCU read-side critical section prevented the observed faults. What the section covers is not stated.

4. Not stated. The mail explains the difference between bridged and routed networking, but assumes I remember why the proposed RCU section fixes the race.

5. There's no patch here to merge. I'd check the original report for the lifetime argument behind the RCU fix and ask whether the fault has ever occurred without instrumentation. I'd also distinguish the versions tested from the affected ranges inferred from source.

6. I skimmed these sentences:

   > There is still no embargo.

   > The finding, new proof and tracker are public: PROOF_URL

   > Written with AI assistance: Claude Opus 5.5 flagged the 6.12 package, checked the source and wrote this mail, Gemini 4 Neon ran the 6.12 tests on bare metal, and GPT 6.3 Astra reviewed the plan and the text.

7. There is no "Testing and verification" section to open. I'd follow the proof link to check the crash trace and the evidence that the delay fired with the RCU fix in place.
