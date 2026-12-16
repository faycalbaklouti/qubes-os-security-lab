# Council RESUBMIT-V3-ISSUES-other-4-sdwdate-60, round 2 (prose, Kicksecure/sdwdate), author Claude Fable 5.1 (prose_writer.py), edits by Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 34 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-4-sdwdate-60/round-2/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "After one sdwdate run accepts a time several hours ahead, every later run rejects every correct time source as `slow` until the real clock catches up with the stored minimum." WITH "If sdwdate accepts a time several hours ahead, subsequent runs reject all correct sources as `slow` until the real clock catches up with the stored minimum."
- REPLACE "The accepted time is the median of the three pools, so two of the three pools have to report a time that far ahead in the same run." WITH "Since sdwdate takes the median of three pools, two must report a time that far ahead in the same run."
- DELETE "The code is here: "
- REPLACE "Steps, in a harness that imports the real sdwdate modules from master 8bc75a5:" WITH "Steps in a harness importing sdwdate modules from master 8bc75a5:"
- REPLACE "I didn't test what happens at the next boot with a minimum in the future, and I didn't test against real onion services." WITH "I didn't test rebooting with a future minimum or using real onion services."
- REPLACE "The whonix-gateway-18 template I checked has 3:28.5-1, which has no grace; there the stored minimum is limited by valid-until itself." WITH "The whonix-gateway-18 template I checked has 3:28.5-1, where `valid-until` caps the stored minimum without grace."
- REPLACE "The cost is that the stored minimum can then trail the real clock by the age of the current consensus, so it protects a little less against replayed times." WITH "The minimum can then lag the real clock by the age of the current consensus, slightly weakening replay protection."
- REPLACE "In the harness the correct source is accepted with this change, and a normal run still moves the minimum forward." WITH "In the harness, the patch accepts the correct source and normal runs still advance the minimum."
- REPLACE "The patch is on the proof page; I'm not offering it as a pull request." WITH "I'm not proposing the patch as a pull request."
- REPLACE "Harness against master 8bc75a5 (3:29.7-1), result lines only:" WITH "Harness against master 8bc75a5 (3:29.7-1):"

### Reader

1. A successful sdwdate run can leave the replay protection minimum hours ahead of UTC. Even after the sources return to the correct time, sdwdate rejects them until UTC catches up.

2. Users running a version with the eight-hour grace can hit this if two of the three pools report a sufficiently advanced time in the same run. The harness reproduced a lockout of 9 hours and 50 minutes. The Whonix Gateway template checked predates the grace change.

3. The proposed patch caps new minimum values at Tor's `consensus/valid-after` and never lowers an existing minimum. This is an issue asking for a design decision, not a pull request.

4. Tor authenticates `valid-after`, so a time accepted under the grace period cannot push the minimum beyond that timestamp. The trade-off is weaker replay protection by up to the age of the consensus.

5. I'd check whether the old `valid-until` cap already allowed a shorter lockout, whether the weaker replay protection is acceptable, and how an installation with a future minimum recovers. I'd also want to confirm the behavior across a reboot.

6. “After a successful run, `time_replay_protection_file_write()` stores the current clock in /var/lib/sdwdate/time-replay-protection-utc-unixtime.”

   “Written with AI assistance: AI models found the bug, ran the harness and the live check and wrote this text; nobody re-ran them by hand.”

7. There’s no “Testing and verification” section. I'd open “Decisive lines from the harness and the live check” to see which parts of the failure were reproduced with the actual sdwdate code and what the live check established.
