# Council RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11400, round 3 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11400/round-3/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Deleting a qube's last firewall rule fails. `qvm-notes --delete` also fails to clear its notes." WITH "Deleting a qube's last firewall rule fails, as does clearing its notes with `qvm-notes --delete`."
- REPLACE "Both deletions fail with `qubesadmin.exc.ProtocolError: expected payload`, the rule list still shows `action=accept`, and the notes still show `hello`." WITH "Both deletions fail with `qubesadmin.exc.ProtocolError: expected payload`. The rule remains `action=accept` and the notes remain `hello`."
- REPLACE "QubesOS/qubes-core-admin#1019 lets both methods accept an empty payload again." WITH "QubesOS/qubes-core-admin#1019 restores support for empty payloads in both methods."
- REPLACE "After clone and restore, I checked only the rule lists. The qube had no net qube, so I couldn't test traffic." WITH "After clone and restore, I checked only the rule lists. Without a net qube, I couldn't test traffic."
- REPLACE "Qube names and paths are shortened and tracebacks cut below. I read the restored qube's rule list after dom0 was back on 4.3.53 (`restore-check.txt`)." WITH "Below, qube names and paths are shortened and tracebacks cut; I read the restored qube's rules after dom0 returned to 4.3.53 (`restore-check.txt`)."

### Reader

1. This reports a regression in R4.4 development where qubesd rejects empty firewall rule lists and notes. It also means cloned or restored qubes can inherit the default accept rule instead of keeping an empty rule list.

2. Users running the affected development build can't delete their last firewall rule or clear their notes. Users cloning or restoring a qube with an empty rule list get an `action=accept` rule instead. R4.3 is unaffected.

3. QubesOS/qubes-core-admin#1019 restores support for empty payloads in both the firewall and notes setter methods.

4. The client already sends an empty payload to clear either value. Accepting it again restores the R4.3 behavior.

5. I'd check that both setters still reject malformed nonempty payloads, that cloning and restoring preserve empty rule lists with the fix, and that a connected qube enforces the expected firewall policy. The report establishes the stored rules but doesn't establish the traffic impact.

6. “Full output and the before/after table are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/19e5bebabf5ae3c9e7f31ae73afb4b4c6f660f6d/proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md).”

   “Written with AI assistance: an AI reproduced the bug and wrote this text, but no person re-ran the steps.”

7. There is no “Testing and verification” section in the rendered issue. I'd open the clone and restore fold because those cases aren't covered by the visible reproduction steps, and the restored rules were read after switching dom0 back to R4.3.
