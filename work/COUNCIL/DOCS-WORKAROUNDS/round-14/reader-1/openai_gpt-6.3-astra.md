1. This is a guide for Qubes OS 4.3.2 users who want to check whether known problems affect their systems and what they can do about them. It starts with official updates, then covers individual workarounds, their limitations and how to undo them.

2. Several protections can fail without the user noticing. Named disposables can lose firewall rules, VPN users can send traffic outside the tunnel, and a qube can keep recording after the microphone appears detached. Other problems affect only particular hardware, optional software or configurations. Each section identifies the affected users.

3. The guide gives users commands to check their exposure, apply a workaround and verify the result. It distinguishes released fixes from proposed patches, identifies withdrawn advice and explains which steps were actually tested. What changed relative to the previous revision is not stated.

4. Official updates fix some problems outright. Others have no released fix, and some proposed workarounds have side effects or lack live testing. The guide gives readers enough information to decide whether to change their configuration or wait.

5. I'd check these points before merging:
   - Section 2 puts the workaround and its undo in the same command block. A reader who copies the whole block immediately removes the protection.
   - Several checks suppress errors and then ask readers to repeat the commands without suppression. Why not show errors in the first place? Section 0A even changes `kernelopts` after a potentially failed read.
   - Sections 8 and 21.2 send readers back and forth between two VPN procedures. Can someone using a named disposable or `custom-persist` follow one complete sequence without accidentally changing other qubes?
   - Section 25.3 checks that traffic disappears from the old net qube. Does the verification also establish that traffic reaches the new one?
   - Do the package versions, repository availability and open PR statuses still match the linked records?

6. I skimmed or would have skipped these sentences:

   - “Each section has only the parts that apply to it, in this order: Am I affected?, Workaround, Verify, Undo and Permanent fix.”
   - “We closed our duplicate `#228`.”
   - “None of the advisories in this table credits us.”
   - “That shows the new check at work.”
   - “Two notes on spelling.”
   - “Three configuration traps from the audit of 3 December 2026.”
   - “Four configuration traps from the audit of 124 repositories on 4 December 2026.”
   - “None is in the Qubes threat-model folder.”
   - “These checks belong to advisories 45 to 50.”
   - “Since 8 December 2026, 18.2 belongs to `08-MEDIUM` instead.”
   - “It re-runs the model tests of this repository.”
   - “The chain suites are `lane-19` to `lane-27`.”
   - “The mechanisms are `M1` to `M12`.”
   - “Three separate items from 10 December 2026.”
   - “Six separate items from 11 December 2026.”
   - “The first version wrote a mirror address that failed.”

7. There is no collapsed section titled “Testing and verification”. I would open the linked test records for workarounds that change firewall policy, authentication or stored keys. For those, I want to see that normal use still worked afterwards and that the recovery instructions were tested.
