1. Qube Settings renews a temporary firewall exception when the user clicks OK after Apply. The original rule expires normally, but OK creates a new one even though the user made no further changes.

2. Users who temporarily allow unrestricted outgoing connections for a restricted qube can unintentionally grant another full period of access. The report confirms that the net qube applied the new rule, but doesn't establish whether traffic passed.

3. Not stated. This is a bug report, with no proposed patch.

4. Not stated. The suspected cause is that the firewall model still considers the rules changed after Apply.

5. I'd check that clicking OK without further edits leaves the original expiry untouched, both before and after it expires. I'd also check that deliberate edits after Apply still take effect and that a failed save can be retried.

6. I would have skimmed these sentences:

   - “This code is the same on main.”
   - “In #11319, expiring rules stay active in the net qube after a qubesd restart.”
   - “Written with AI assistance: AI models found the bug, ran the test in dom0 on bare-metal Qubes OS 4.3.2 and wrote this report, with nothing checked by hand.”

7. There's no “Testing and verification” section. I'd open “qvm-firewall output before and after OK” to confirm that the original rule disappeared before the new one appeared.
