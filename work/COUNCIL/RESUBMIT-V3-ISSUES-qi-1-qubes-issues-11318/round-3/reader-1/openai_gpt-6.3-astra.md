1. Named disposables inherit their template’s firewall rules but never save them to disk. After qubesd restarts or a backup is restored, the disposable defaults to allowing traffic. The linked fix saves the rules when the disposable is created.

2. Users who rely on their disposable template’s firewall rules can silently lose those restrictions after a reboot, package update or backup restore. Software in a compromised named disposable can then send traffic that the template blocked.

3. QubesOS/qubes-core-admin#1000 saves the copied firewall rules to `firewall.xml` at creation. Existing named disposables still need their rules reapplied.

4. The rules are already copied correctly. Saving them makes them survive a restart without changing how the firewall qube enforces them.

5. I’d check that the fix preserves the rules across both restart and backup restore, that explicit rules on the disposable still take precedence, and that unnamed disposables behave as before. I’d also ask what happens to a running disposable during a qubesd restart.

6. I would have skimmed these sentences because the reproducer already shows both outcomes:

   > After the restart, work-disp still lists the drop rule from work-dvm.

   > After the restart, work-disp lists the default accept rule.

7. There’s no “Testing and verification” section. I’d open “Signed 4.3.55-1 vs. the fix commit” to check that the patched version actually blocks traffic after the restart, rather than merely listing the expected rule.
