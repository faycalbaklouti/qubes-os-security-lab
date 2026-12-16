1. The Qubes Salt Beginner's Guide can leave the backup qube with unrestricted network access even though its firewall configuration file contains restrictive rules. The page explains why this happens, reports test results and shows how to apply the rules correctly.

2. Users who follow section 3.3 before section 3.4 start `sys-backup` before installing its firewall rules. The qube can then reach any host despite the intended restriction to cloud storage. Restarting the qube alone or reloading the firewall doesn't fix it.

3. The page recommends replacing the Salt file state with `qvm.firewall` and provides a command-line alternative. It doesn't change Qubes OS or the original forum guide.

4. qubesd caches firewall rules and doesn't watch the configuration file. The Salt firewall state updates the rules through qubesd, so they take effect immediately.

5. I'd ask for a link to the 13 December report or a fresh run with preserved logs. I'd also check whether the command-line alternative was tested, whether the guide still contains the affected instructions, and why the absence of an attacker is enough to dismiss the security implications of an unenforced network restriction.

6. I would have skimmed or skipped these sentences:

   - “The user decides whether to notify the guide's authors.”
   - “Nobody posted to the forum.”
   - “`rpm -V` reported the qubesd package unchanged apart from Python caches, and `pyc-check.py` showed that those caches match the packaged sources.”
   - “The scripts replace the lab prefix with `test-` (`test-sba` for scenario A).”
   - “Placeholders replace lab host names and addresses.”
   - “It inherits the archive swap described in [advisory 55](../../advisories/02-outside-threat-model-worth-fixing/55-HIGH-COMMUNITY-wyng-backup-plaintext-downgrade-wyng-util-qubes-securedrop-and-tfc.md).”
   - “The guide runs Wyng unattended through `qubesctl` without showing its output, so the one-line notice Wyng prints for an unencrypted archive wouldn't be seen.”
   - “That was read in the guide, not run.”
   - “The lab was removed on 13 December when the audit ended, and the host that held the copies of its logs was rebuilt on 16 December.”

7. There is no “Testing and verification” fold in the rendered text. I'd open one if it contained the original evidence or an independent reproduction. The visible results table already explains the reported behavior well.
