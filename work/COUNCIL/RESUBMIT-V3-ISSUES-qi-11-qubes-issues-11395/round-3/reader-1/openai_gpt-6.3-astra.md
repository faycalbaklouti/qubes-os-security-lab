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
