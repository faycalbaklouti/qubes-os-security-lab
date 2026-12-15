BLOCKING: none

NON-BLOCKING:
- Smallest fix | Replacing `*` with `+444` in both policy examples limits access to the advertised remote port and lets example 3’s `+445` rule match. The diff does only that.
- Ownership | The policy argument owns the restriction: `user/security-in-qubes/firewall.rst:217` for `@default` and `user/security-in-qubes/firewall.rst:251` for the explicit destination. These are alternative configurations. Removing either hunk leaves one unrestricted.
- Existing mechanism | Searched both trees for `qubes.ConnectTCP`, and the reviewed tree for `qvm-connect-tcp`, `mytcp-service` and wildcard argument handling. `firewall.rst:271` already uses `+445`; `developer/services/qrexec.rst:195` explains argument matching and precedence. No shared helper, constant or fixture applies.
- Deletions and tests | None. No branches or tests were added. The recorded Qubes 4.3.2 runs exercise actual connections, refusals and destination selection, rather than a guard in isolation. Reverting the change reproduced both failures.
- Scope | No changes to shipped defaults, operators, runtime code or existing tests. The supplied patch matches commit `a7918c81` byte for byte. Tree `a21020259af9b1281331ed85d577d952d69df073` matches the recorded Sphinx build. `git diff --check` and the shape checker passed.

CHOICE: n/a

VERDICT: ship
