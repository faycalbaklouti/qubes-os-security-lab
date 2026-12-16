1. A successful sdwdate run can leave the replay protection minimum hours ahead of UTC. Even after the sources return to the correct time, sdwdate rejects them until UTC catches up.

2. Users running a version with the eight-hour grace can hit this if two of the three pools report a sufficiently advanced time in the same run. The harness reproduced a lockout of 9 hours and 50 minutes. The Whonix Gateway template checked predates the grace change.

3. The proposed patch caps new minimum values at Tor's `consensus/valid-after` and never lowers an existing minimum. This is an issue asking for a design decision, not a pull request.

4. Tor authenticates `valid-after`, so a time accepted under the grace period cannot push the minimum beyond that timestamp. The trade-off is weaker replay protection by up to the age of the consensus.

5. I'd check whether the old `valid-until` cap already allowed a shorter lockout, whether the weaker replay protection is acceptable, and how an installation with a future minimum recovers. I'd also want to confirm the behavior across a reboot.

6. “After a successful run, `time_replay_protection_file_write()` stores the current clock in /var/lib/sdwdate/time-replay-protection-utc-unixtime.”

   “Written with AI assistance: AI models found the bug, ran the harness and the live check and wrote this text; nobody re-ran them by hand.”

7. There’s no “Testing and verification” section. I'd open “Decisive lines from the harness and the live check” to see which parts of the failure were reproduced with the actual sdwdate code and what the live check established.
