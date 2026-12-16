1. This reports a firewall regression affecting named disposables. Restarting qubesd causes them to lose the firewall rules inherited from their disposable template.

2. Users who rely on their disposable template's firewall rules lose those rules on named disposables after qubesd restarts.

3. Not stated.

4. Not stated.

5. I'd check which rules take effect after the restart, whether previously blocked traffic gets through, and whether a fix preserves rules set explicitly on the named disposable.

6. None.

7. Yes. I'd want to see the effective firewall rules and traffic results before and after restarting qubesd. No such section is visible in the supplied text.
