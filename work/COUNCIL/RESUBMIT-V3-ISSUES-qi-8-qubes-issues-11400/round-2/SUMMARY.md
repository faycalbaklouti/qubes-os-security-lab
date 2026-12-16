# Council RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11400, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 28 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11400/round-2/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Deleting the last firewall rule of a qube fails with `ProtocolError: expected payload`, and the rule stays. `qvm-notes --delete` fails the same way, so a qube's notes can't be cleared." WITH "Deleting a qube's last firewall rule fails. `qvm-notes --delete` also fails to clear its notes."
- REPLACE "As on R4.3: the rule list is empty, and the notes are cleared." WITH "As on R4.3, the rule list and notes are empty."
- REPLACE "But the client sends an empty payload to ask for an empty rule list or empty notes." WITH "The client sends that payload to clear the rule list or notes."
- REPLACE "After clone and restore, I only read the rule lists. I didn't test network traffic, because the test qube had no net qube." WITH "After clone and restore, I checked only the rule lists. The qube had no net qube, so I couldn't test traffic."
- REPLACE "In the fold below, I shortened qube names and paths and cut the tracebacks. I read the restored qube's rule list after dom0 was back on 4.3.53 (restore-check.txt on the proof page)." WITH "Qube names and paths are shortened and tracebacks cut below; I read the restored qube's rule list after dom0 was back on 4.3.53 (`restore-check.txt`)."

### Reader

1. On R4.4 development builds, qubesd rejects the empty payload that clients send to clear firewall rules or notes. This also means cloning or restoring a qube with no firewall rules leaves the new qube with the default accept rule. R4.3 is unaffected.

2. Users trying to delete the last firewall rule or clear a qube’s notes get a protocol error, and the old values remain. Users cloning or restoring a qube with an empty rule list get `action=accept` instead. The effect on network traffic was not tested.

3. Not stated. The issue links to qubes-core-admin#1019 but doesn't describe the change.

4. Not stated.

5. I'd check that the fix accepts empty payloads for both setters without changing how they handle nonempty values. I'd also want to see clone and restore preserve the empty rule list on the patched build, and confirm the resulting firewall behavior with a connected qube.

6. “Full output and the before/after table are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/19e5bebabf5ae3c9e7f31ae73afb4b4c6f660f6d/proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md).”

   “Written with AI assistance: an AI reproduced the bug and wrote this text, but no person re-ran the steps.”

7. There is no “Testing and verification” section. I'd open the clone and restore fold because the visible reproduction steps cover only the two deletions, and the restored rule list was read after switching dom0 back to R4.3.
