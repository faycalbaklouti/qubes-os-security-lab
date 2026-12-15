BLOCKING: none

NON-BLOCKING:
- The smallest fix is changing `allow` to `ask` for key imports. The production diff does only that. | Keep `playbooks/templates/split-gpg.policy.j2:3`, the sole owner of the import action. `playbooks/split_gpg.yml:179-191` already renders it per vault.
- I searched for `GpgImportKey`, `_gpg_policy`, `ask target=` and `split-gpg.policy.j2`. No other code computes the import action. | Keep `tests/verify-split-gpg.yml:65-70`. It reuses the policy read at lines 54-57 and checks the deployed rule. The existing checks at lines 62-63 would pass with either action.
- No hunk, branch or test needs removal. The new assertion checks installed configuration, not an internal guard. | Keep the whole-line match. It also catches an unwanted `default_target=` suffix.
- Only imports require confirmation. Client selection, vault routing, ordinary `qubes.Gpg` access, playbook defaults and existing tests stay unchanged. | Existing installations need the playbook rerun.
- I verified tree `0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187` against the supplied patch. `git diff --check` passed. The supplied live evidence covers only the installation without collection policy. | Keep submission pending the before, after and reverted runs. The configuration assertion alone does not demonstrate the consent dialog.

CHOICE: n/a

VERDICT: ship
