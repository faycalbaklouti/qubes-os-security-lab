1. Named disposables lose their inherited firewall rules when qubesd restarts or a backup is restored. The rules exist only in memory, so the disposable falls back to accepting all traffic.

2. Users who rely on their disposable template’s firewall restrictions can unknowingly lose those restrictions after a reboot, update or restore. Software in a compromised named disposable can then reach destinations the template blocks.

3. QubesOS/qubes-core-admin#1000 saves the inherited rules to `firewall.xml` when the disposable is created. Existing disposables still need their rules reapplied.

4. The disposable already copies the correct rules. Saving that copy lets the existing firewall configuration survive a restart without changing how rules are inherited.

5. I’d check that the fix survives both a restart and a backup restore, preserves rules set directly on the disposable, and handles unnamed disposables correctly. I’d also want to know what happens to traffic from a disposable that stays running through the restart.

6. I skimmed the repeated observation and the disclosure:
   - “After the restart, work-disp lists the default accept rule.”
   - “Written with AI assistance: the AI found the bug, ran the live tests and wrote this text.”
   - “No person re-ran the steps by hand.”

7. There’s no “Testing and verification” section visible. I’d open “Signed 4.3.55-1 vs. the fix commit” to see whether the patched version actually blocks traffic after the restart, beyond showing the correct rule in `qvm-firewall`.
