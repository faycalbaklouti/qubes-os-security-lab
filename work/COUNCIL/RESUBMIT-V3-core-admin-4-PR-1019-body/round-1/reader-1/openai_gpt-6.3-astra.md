1. This fixes a regression on main where qubesd rejects requests to clear firewall rules or notes. It also fixes cloning and restoring qubes with empty firewall rule lists, which can leave the new qube accepting all traffic.

2. Users on main can't delete the last firewall rule or clear notes. Cloning a qube with an empty rule list fails, and restoring one reports a firewall error. Both leave the new qube with the default accept-all rule. Release 4.3 is unaffected.

3. `admin.vm.firewall.Set` and `admin.vm.notes.Set` now accept empty payloads. Permissions, non-empty payloads and other methods stay unchanged.

4. An empty payload is how existing clients request an empty rule list or cleared notes. `admin.vm.feature.Set` already handles empty values this way.

5. I'd check that cloning and restoring preserve the empty rule list, that the resulting firewall enforces the intended policy, and that unauthorized requests and malformed non-empty payloads are still rejected.

6. “The rule stays.”

   “Written with AI assistance: AI models found the regression, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.”

7. Yes. The trace summaries cover deleting the last rule, but I'd want to see whether cloning, restoring and clearing notes were tested too. I'd also check which qubesd revision ran on the 4.3.2 system, since the regression affects main only.
