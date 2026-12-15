# QubesOS/qubes-issues#11318

qubes-core-admin: named disposables lose inherited firewall rules after qubesd restart, reboot, or backup [sec:high]

Decision: changed (security grounds added to the first lines).

Inserted text:

The firewall is enforced in sys-firewall, outside the qube, so a user can give a disposable template a `drop` rule to keep its disposables offline or restricted, for example for opening untrusted files. After one of these events, software in such a named disposable has full network access, and nothing warns the user. In the run below (nested 4.3.2 lab), a named disposable whose template's only rule is `drop` showed `0 accept` after a `qubesd` restart and reached a server outside Qubes.
