1. Replace the wildcard argument `*` with `+444` in the `qubes.ConnectTCP` policy rules of examples 1 and 2 in `user/security-in-qubes/firewall.rst` (lines 217 and 251). Yes: `git diff origin/main` on commit `a7918c812f266cea01c90695e00db3c5a89345bb` (tree `a21020259af9b1281331ed85d577d952d69df073`, parent `43dfee9c459220c6460312505deecd9e7cc1e681`, byte-identical to the patch artifact) modifies only those two lines (`2 insertions(+), 2 deletions(-)`).

2. No executable function owns state in `qubes-doc`; ownership sits in the two standalone policy rules in "Opening a single TCP port to other network-isolated qube":
- `user/security-in-qubes/firewall.rst:217` (example 1, `@default` with `target=mytcp-service`)
- `user/security-in-qubes/firewall.rst:251` (example 2, explicit target `mytcp-service`, presented as an alternative to example 1)
Neither line duplicates the other, and no other location in the diff or repository defines a `qubes.ConnectTCP` wildcard rule (example 3 at line 271 already uses `+445`; example 4 at line 311 calls `qubes.ConnectTCP+444` against example 1's rule).

3. The repository has no code helpers, constants, or test fixtures (`qubes-doc` is Sphinx reStructuredText verified by Read the Docs HTML builds with `-W` and `nitpicky = True`). Existing documentation already explains wildcard argument matching and rule precedence in `developer/services/qrexec.rst:195` and demonstrates port-scoped `+<port>` syntax in `user/security-in-qubes/firewall.rst:271-283`, which supports omitting extra explanatory prose (`https://github.com/QubesOS/qubes-doc/pull/1676`). Searched the checkout with `git grep` for `ConnectTCP`, `qvm-connect-tcp`, `mytcp-service`, `30-user-networking`, `90-default.policy`, `Opening a single TCP port`, and `policy.d/`; the only other `ConnectTCP` mention is `user/advanced-topics/gui-domain.rst:142`, which links to `/user/security-in-qubes/firewall` without a policy rule.

4. None. Both hunks (`user/security-in-qubes/firewall.rst:217` and `user/security-in-qubes/firewall.rst:251`) are necessary because each example independently grants wildcard access when followed on its own. No code branches or tests exist in the diff, so no tests exercise a guard.

5. Nothing changes beyond the bug. Indentation (8 spaces on line 217, 6 spaces on line 251), surrounding blank lines, all four examples' commands and systemd units, pre-existing unrelated typos on the page (`unstrusted` at lines 243 and 327, `10044` at line 247, prompt strings), and all other files are untouched. Commit `a7918c812f266cea01c90695e00db3c5a89345bb` (tree `a21020259af9b1281331ed85d577d952d69df073`) has author/committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no co-author trailer, `git show --check` exit 0, and `style-check` returning 0 failures and 0 warnings for both `--kind shape` and `--kind commit-msg --repo QubesOS/qubes-doc --all-linguistics`.

BLOCKING: none
NON-BLOCKING: none
CHOICE: n/a
VERDICT: ship
