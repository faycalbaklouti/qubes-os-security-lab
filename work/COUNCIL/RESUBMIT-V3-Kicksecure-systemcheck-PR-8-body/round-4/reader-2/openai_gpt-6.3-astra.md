1. This removes sudo permissions that systemcheck no longer uses. The rules cover boot logs and anondate.

2. The title says unused permissions remain in sudoers. Who is affected and what goes wrong in practice are not stated.

3. It removes the unused sudoers rules for boot logs and anondate.

4. The rules are unused. Why they are no longer needed is not stated.

5. I'd check whether any supported configuration still relies on either rule and whether both checks work without them after an upgrade.

6. None. I read the entire title.

7. Yes, if available. I'd want to see both checks run successfully as an unprivileged user after the rules are removed.
