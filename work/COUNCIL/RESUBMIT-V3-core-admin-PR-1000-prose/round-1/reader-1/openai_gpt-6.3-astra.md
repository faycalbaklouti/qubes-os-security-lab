1. A disposable can lose the firewall rules it inherited from its template when qubesd restarts. This PR makes those rules survive a restart and ensures backups include them.

2. Users who set restrictive firewall rules on a disposable template can find that their disposable allows all traffic after qubesd restarts. Untrusted software in the disposable can then reach destinations the user blocked. Named disposables encounter this on every reboot and `qubes-core-dom0` update.

3. When the disposable's directory is created, it saves the inherited rules to `firewall.xml` if they differ from what loading from disk would return. Default rules still need no file. Users must reapply the rules on existing disposables.

4. The rules are initially copied before the directory exists, so they live only in memory. `domain-create-on-disk` is the point where they can be saved. Comparing against the rules loaded from disk avoids creating unnecessary files.

5. I'd check whether the comparison accounts for rule order and expiration, whether changing a template later leaves existing disposables' saved rules intact, and whether a backup and restore preserves the restrictions. I'd also check that the regression test exercises a reload from disk.

6. “The first commit is the fix; the second adds its test.”

7. Yes. The visible text already gives convincing before-and-after evidence for a restart. I'd open the section to see whether backup and restore, ordinary unnamed disposables, and the default-rule case were tested too.
