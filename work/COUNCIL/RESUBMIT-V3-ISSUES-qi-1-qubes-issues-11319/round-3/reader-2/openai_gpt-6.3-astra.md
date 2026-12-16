1. Firewall rules can remain in effect past their expiry time. This happens if qubesd restarts before the rules expire.

2. Users who rely on temporary firewall rules may find that those rules remain active longer than intended.

3. Not stated.

4. Not stated.

5. Does this affect both allow and deny rules? Does the fix preserve the original expiry time across restarts and leave permanent rules alone?

6. None.

7. Yes, if available. I'd want to see that a temporary rule stops applying at its original expiry time after qubesd restarts.
