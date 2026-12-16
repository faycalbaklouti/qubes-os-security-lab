# Council RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11395, round 3 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11395/round-3/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Clicking OK in the same window saves the firewall again and grants another N minutes of full access from that click, even if the first period has expired." WITH "Clicking OK in the same window restarts the N-minute period of full access, even if it has expired."
- REPLACE "Run `qvm-firewall work-test list` again. The row is gone." WITH "Run the same command again. The row is gone."
- REPLACE "Click OK and run `qvm-firewall work-test list` again." WITH "Click OK and repeat the command."
- REPLACE "The likely cause is that the firewall model keeps its changed flag after the first save and Apply doesn't reload the Firewall rules tab." WITH "The firewall model likely keeps its changed flag after the first save, and Apply doesn't reload the Firewall rules tab."
- REPLACE "So OK rewrites all rules with a new expiry measured from the click." WITH "So OK rewrites all rules with a new expiry from that click."

### Reader

1. Qube Settings renews a temporary firewall exception when the user clicks OK after Apply, even if the exception has already expired. The original rule expires normally, but OK creates a new one.

2. Users who temporarily allow unrestricted outgoing connections for a restricted qube can unintentionally grant another full period of access just by closing the settings window with OK. The net qube accepted the new rule; actual traffic was not tested.

3. No patch is presented. The suggested fix is to reload the firewall model after a successful save.

4. The model may still mark the rules as changed after Apply, causing OK to save them again with a fresh expiry. The Basic and Advanced tabs already reload after Apply.

5. I'd confirm that the changed flag survives Apply and check that OK preserves the original expiry both before and after the rule expires. I'd also check that genuine edits made after Apply still save correctly.

6. I would have skimmed:
   - “This code is the same on main. I only ran the shipped package.”
   - “Full-screen video: Apply, the wait at 10x speed, then OK.”
   - “Written with AI assistance: AI models found the bug, ran the test in dom0 on bare-metal Qubes OS 4.3.2 and wrote this report, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “qvm-firewall output before and after OK” to confirm that the first rule disappeared before the new one appeared.
