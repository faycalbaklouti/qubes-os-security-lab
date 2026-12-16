BLOCKING: none

NON-BLOCKING:
- Smallest fix | Change `allow` to `ask` for key imports alone. The production diff does exactly that.
- Ownership | `playbooks/templates/split-gpg.policy.j2:3` is the sole owner of the import action. `playbooks/split_gpg.yml:179-191` already renders it per vault. No second implementation.
- Reuse | Searched for `GpgImportKey`, `_gpg_policy`, `splitlines()` and policy assertions. `tests/verify-split-gpg.yml:52-57` already supplies the prefix and reads the installed policy. The new assertion reuses both.
- Deletions | None. Keep `tests/verify-split-gpg.yml:65-70`. The existing assertions at lines 62-63 pass with either action. The new test checks the installed rule, including its target, rather than an internal guard. The supplied results show exit 2 without the fix and 0 with it.
- Scope | Only imports from configured clients now require confirmation. Ordinary `qubes.Gpg` access, vault routing, target selection and existing tests remain unchanged. The installation comparison shows no other shipped difference. The full deploy suite did not finish on either tree.
- Reviewed tree | `0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187`, confirmed against the final commit.

CHOICE: n/a

VERDICT: ship
