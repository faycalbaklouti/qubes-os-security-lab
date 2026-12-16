1. A disposable inherits its template’s firewall rules but loses them when qubesd restarts. The firewall qube then allows traffic that the user intended to block. The linked fix saves the inherited rules when the disposable is created.

2. Users who rely on their disposable template’s firewall restrictions can lose those restrictions silently after a reboot, a qubes-core-dom0 update, or a backup restore of a named disposable. Software in a compromised disposable can then send traffic that should have been blocked.

3. QubesOS/qubes-core-admin#1000 writes the copied rules to `firewall.xml` when creating the disposable. Existing disposables still need their rules set again.

4. The rules are already copied correctly, but the copy exists only in memory. Saving it lets qubesd reload the intended rules instead of falling back to accept.

5. I’d check that the fix preserves inherited rules across both a restart and a backup restore, and that explicit rules on the disposable still take precedence. What happens to traffic from a disposable that stays running across the restart? Does the same problem affect unnamed disposables?

6. I skimmed these sentences:

   > On signed 4.3.55-1, a named disposable whose template had a single drop rule listed accept after a qubesd restart.

   > After the restart, work-disp still lists the drop rule from work-dvm.

   > After the restart, work-disp lists the default accept rule, and once it starts the firewall qube enforces accept.

   > Written with AI assistance: the AI found the bug, ran the live tests and wrote this text.

   > No person re-ran the steps by hand.

7. There’s no fold titled “Testing and verification.” I’d open “Signed 4.3.55-1 vs. the fix commit” to see whether the patched system actually blocked the pings after the restart, since the visible text gives only the before result.
