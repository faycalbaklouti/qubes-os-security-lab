BLOCKING: none

NON-BLOCKING:
- Round 2's only blocking point (G1, the clone and restore sentence) is resolved. I checked it against the proof README's result table at `ref/proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md`. On main d6f47cb4, `qvm-clone` exits 1 and the clone is left with `action=accept`. Restore prints "Failed to set firewall/notes", exits 0 and leaves `action=accept`. The message's "fails too" and "reports a firewall error" match that table. Other checks I made:
  - `0843cf91` is the commit that added `wants_payload=True` to both methods.
  - `qubes/firewall.py:456` sets `policy` to "drop", so an empty list does block all traffic.
  - On main, test numbers 587 to 589 are still free, and `git merge-tree` against main e4f81ba1 merges cleanly.
  - `style_check --kind shape` gives 0 failures and 0 warnings on tree 47280d1d. `--kind commit-msg` gives one warning, `issue-ref` on `Fixes: 0843cf91`, and that line uses Marek's own form (9fa3b63e, 54618967, and 17 such lines on main).
  
  | nothing to change
- W7/W9: `Cloning a qube without firewall rules fails too. ... Both leave the new qube with the default rule, which accepts all traffic. An empty rule list blocks it.` names one thing two ways ("without firewall rules", "an empty rule list"). Also, "it" points back into a relative clause, so it can read as "the new qube". A Qubes reader may also take "without firewall rules" to mean the unrestricted default. | Write `Cloning a qube with an empty rule list fails too.` and `Both leave the new qube accepting all traffic instead of blocking it.`, and delete `An empty rule list blocks it.`
- T2: the notes sentence sits between the firewall-delete case and the clone case, so "fails too" seems to follow on from notes. | Keep the firewall cases together and move the notes case after them: `... instead of blocking it. qvm-notes --delete fails with the same error.` Changing only the message leaves tree 47280d1d and its shape review valid.
- The published proof README and the PR's current folded unit traces still name `test_580a_firewall_set_empty`. | When the PR body is written again, take the unit trace from the new tree (`test_587_firewall_set_empty`) and update the proof README. This belongs to the body step, not this patch.
- The test comment `# Empty note (qvm-notes --delete)` is acceptable. It names a caller, not our report (C3.6), and its neighbours are short labels. | Optionally shorten it to `# Empty note`.

Decisions and trade-offs, with the side maintainers would choose:
- Changing the two declarations instead of special-casing empty input in the handlers or adding a new flag: maintainers would choose the declarations. `api/__init__.py:289-296` is the only place that decides this, and `admin.vm.feature.Set` with `test_321_feature_set_empty` already does it this way (guide §8: no second place doing the same job).
- Test name `test_587` instead of `test_580a`: the guide asks for "the next free number beside related tests".
- No rebase onto main: Marek merges each PR with a merge commit (guide §5), and the branch merges cleanly.
- No prefix instead of `api/admin:`: both forms are in the history (guide §5, 31% prefixed; 9fa3b63e uses the prefix). It's neutral.
- One force-push to improve the message: worth it, because Marek merges commits as written and doesn't squash for contributors ([client #499](https://github.com/QubesOS/qubes-core-admin-client/pull/499)).

CHOICE: n/a. The artifact offers no options. Keeping the reviewed tree and changing only the commit message is the right shape.

VERDICT: ready after the non-blocking changes
