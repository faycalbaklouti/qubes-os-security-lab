# Round 2 responses (author anthropic/claude-opus-5-5)

Critic: openai/gpt-6.3-astra (cut and reader). RESULT: clean. Diff before this round: 7 files, 633 added lines.

## Cuts

1. Shorter advisory title. Accepted as "a net qube applies old rules for seconds when an address it served connects
   again" ("an address reconnects" also has to cover a new qube that takes the address over). The audit page's
   results table uses the same words.
2. "then stock again". Accepted.
3. "Same switch with IP rules while `qubes-firewall` resolves another qube's hostname rule (3 s)". Accepted.
4. "After the test restart, the command printed nothing ...". Accepted as "After the restart in the test, the command
   printed nothing, and the net qube had no chain for the address."
5. "The service resolves `dsthost=` names". Accepted.
6. "only after its current work ends". Accepted.
7. "Rules published before the fix was installed stay ...". Accepted.
8. DELETE "The audit also found a security issue." Rejected. The kind of the main finding is the fact a reader of the
   lead needs. Without the sentence, the lead names the issue but never says it is a security issue.
9. The sentence about the `main` commits. Deleted instead (reader answer 6), and the fact moved into the column
   header: "`main`, checked on 14 December".
10. "In 10 first-pass runs, a qube returned to a firewall qube ...". Accepted.
11. "Advisory 77 uses the proof of the fix for its counts and verdict ...". Accepted as "Advisory 77 and this verdict
    rest on the proof of the fix, because the logs of the verification pass aren't public."
12. "`qvm-start` can fail with". Accepted. The section heading carries the condition.
13. DELETE "The fix stays in this tracker." Accepted. The results table says "tracker only".
14. "Fuzzing." Accepted.
15. New first line of the proof README. Accepted in part, as "**This bug has no security impact.** On stock Qubes OS
    4.3.2, `qvm-start` failed in all 5 attempts to start a qube while its net qube shut down, with this message:". The
    cut dropped the condition, which is what the page shows.
16. "The test ran on bare-metal Qubes OS 4.3.2 with stock packages." Accepted.
17. "The test starts `c1` behind `fw1`, an app qube providing its network." Accepted.
18. "Only the test qube names changed in these files, to `c1` and `fw1`." Accepted, with "and both logs cover only this
    test" in the same sentence (see reader answer 6).

## Reader

- 5a, one case open against the gaps listed later: fixed. The opening now says "The fix doesn't close every case, and
  going by the code the workaround covers the rest too". The Fix state names the two gaps, and What was not tested
  names the cases that only the code shows. Going by the code, a restart of the net qube clears all of them, because
  qubesd then writes rules only for the running qubes.
- 5b, "every Qubes OS 4.3.2 system": fixed. The sentence now gives its source: "Going by the code, qubesd in Qubes OS
  4.3.2 never removes these entries."
- 5c, "not a leak" after the packet count: fixed. The audit page now says why it isn't a security issue: only root in
  the firewall qube can stop or restart the service. Advisory 05 covers it as a mismatch with the documentation.
- 6, sentences the reader would skim:
  - "The precondition is a running net qube that holds older rules for the address.": kept, one of the four security
    grounds.
  - "So it doesn't meet the bar of folder `01`.": deleted. The Classification row gives the folder and the reason.
  - "KSM was off, and the results differ by seconds ...": deleted from the advisory. The proof README states the KSM
    state, as the brief asks of proof pages.
  - "The verification pass also checked the cited code at the upstream `main` commits listed above.": deleted, see
    cut 9.
  - "Where the two passes disagree, ...": kept. The brief requires the page to say that the verifier's verdict wins.
  - "Both recounts of the 77 runs matched the proof page.": kept. It is the only sentence with the outcome of the
    recounts, which the verdict "confirmed by the verification pass" rests on.
  - "KSM (kernel samepage merging) was off, ...": kept in the proof README, which the brief requires to state it.
  - "The same machine and session ran the second check ...": deleted.
  - "Both logs cover only this test.": kept, joined to the sentence on the renamed qubes. It tells the reader that the
    logs are excerpts.
- 7, no Testing and verification fold: not taken, as in round 1. These are tracker pages, not PR bodies.
