BLOCKING: none

NON-BLOCKING:
- The method name `clear_netvm_firewall()` doesn't match what the method does. "Clear" sounds like `untrusted_qdb.rm()`, and the commit body says the patch deliberately keeps the entries ("Removing the entries instead would make them report a missing policy"). The shape is right. There is one owner on the departing qube, called from the three places where a qube leaves its netvm, holding the one error policy. It reuses the existing rm/write/signal loop in `reload_firewall_for_vm()`, so nothing is duplicated, which follows the guide's Reuse row ("one place per piece of state ... that every caller uses"). The file's verbs are concrete (`attach_network`, `detach_network`, `reload_connected_ips`, `apply_deferred_netvm`), and core-admin reviewers do ask for names that say what a thing is (#870). | Either rename it to the subject's verb, e.g. `publish_drop_firewall()`, or keep the name and fix the docstring as in the next point.
- The `clear_netvm_firewall()` docstring promises an unconditional replacement. It leaves out the two non-obvious behaviours that set this method apart from `reload_firewall_for_vm()`: an address used by another running qube is skipped, and QubesDB errors are logged, not raised. In #982 maintainers argued over exactly this error policy, and #908 asks for "this whole shutdown interaction" to be documented. | Replace the docstring with: `"""Publish a drop-all rule set for this VM's addresses in its netvm, unless another running qube there uses them. QubesDB errors are logged, not raised, so leaving the netvm always completes."""`
- The commit body breaks a line in the middle of a paragraph ("...has the\naddress.\nThis is the rule set..."). The second paragraph is not reflowed. | Rewrap that paragraph at 72 columns as one block.
- Commit body, W7 (the pronoun points past the previous main clause): "That can take seconds, because..." refers to a subordinate clause. | Write "Loading them can take seconds, because qubes-firewall resolves hostnames first and handles one qube at a time."
- Commit body, W7: in "This is the rule set qubesd publishes for a qube without rules", "This" refers back to a noun, not to a clause. | Write "qubesd already publishes this rule set for a qube without rules, so released qubes-firewall versions handle it."
- Commit body, W7 and S3: in "Removing the entries instead would make them report a missing policy", "them" points back two clauses, and the agent is hidden. | Write "If qubesd removed the entries instead, qubes-firewall would report a missing policy."
- The replay comment ("the old netvm was cleared when the change was made") covers the pause/change/unpause case only. `deferred-netvm-original` is also set for paused clients when their netvm shuts down, and there no change was made. The behaviour is still correct in that case, because the old netvm is halted and `reload_firewall_for_vm()` returns early. | Write "# a deferred change cleared the old netvm when it was deferred; self.netvm is already the new one".
- The shape check warns about size: 42 changed non-test lines, and C3.1 needs a written reason above 30. RESPONSES gives the reason (three leave points plus one error policy). The PR text has to say it too. | Add one sentence on why no smaller change works, next to the verification note (not in the commit).
- `try:` also wraps the `untrusted_qdb` access, which can't raise `qubesdb.Error` (the property catches it itself, `qubesvm.py:1208-1212`). | Optionally narrow the `try:` to the `reload_firewall_for_vm()` call, keeping the `is not None` guard outside it.

Checked on tree 1de1c83f (the same tree RESPONSES names):
- The patch applies to `main` fb2b66d8.
- `qubes/tests/vm/mix/net.py` passes: 15 passed, 1 skipped.
- With `main`'s `net.py` and the new tests, `test_147` and `test_181` fail and the other 13 pass.
- black -l80 leaves both files unchanged, and pylint with the repository's `.pylintrc` rates them 10.00, the same as on `main`.
- `style-check --kind commit-msg` gives 0 failures and 0 warnings; the three W7 and S3 points above are its INFO notes.
- `--kind shape` gives 0 failures and 1 warning (size).
- The test structure follows the repository's norms:
  - parenthesised `with (` as in `qubes/tests/app.py`
  - `app.domains._dict[...]` as at line 66 of the same module
  - the next free numbers, 147 and 181
  - the `TestQubesDB` fixture

Trade-offs and which side the maintainers would choose:
- Where the error policy lives: the client-side wrapper, or a per-flag error policy inside `reload_firewall_for_vm()`. Maintainers would pick the wrapper, because ordinary rule publication keeps `main`'s raise behaviour (#982).
- Rule set: a drop-all set or removing the entries. Maintainers would pick drop-all, for upgrade compatibility with released agents.
- The extra cross-family address comparison costs one feature read per connected qube and no I/O. Maintainers would accept that rather than a second copy of `vm.ip6 if addr_family == 6 else vm.ip`.

CHOICE: Option B (qubesd only) with option 2 (the PR plus an "Affects 4.3" comment on the closed QubesOS/qubes-issues#6733, and `QubesOS/qubes-issues#6733` as a bare line in the commit). B fixes the state in the only component that writes it and that knows when a qube leaves. B also works with every released agent. Under option 2 the commit keeps the bare issue line, because the chains still exist and #6733 asks for removal. That follows the issue-tracking page's rule for issues closed at end of life.

VERDICT: ready after the non-blocking changes
