# EXP-U45-02 (`QubesOS/qubes-ansible-collections`): C1.2 Maintainer Note, Hunk Reason (C0.1), and C8 Check

## C1.2 Maintainer-View Three-Line Note
1. **Owning layer & trust domain:** `dom0` qrexec policy template `playbooks/templates/split-gpg.policy.j2` in `qubesos.setup.split_gpg` owns the authorization policy written to `/etc/qubes/policy.d/30-split-gpg-<vault>.policy` for `qubes.Gpg` and `qubes.GpgImportKey`.
2. **Existing helpers & idioms:** R4.1+ qrexec `ask target=<vault>` syntax (which locks the `dom0` confirmation prompt to `<vault>` without exposing other qubes in `targets_for_ask`, matching `qubes-app-linux-split-gpg`'s `qubes.GpgImportKey.policy` `$anyvm $anyvm ask` intent).
3. **Sibling handling:** `qubes.Gpg` prompts inside the vault via `zenity` (`qubes.Gpg.service:33-38`) so `allow target={{ vault }}` is safe there, whereas `qubes.GpgImportKey.service` runs `/usr/bin/gpg2 --no-tty --import` unconditionally with no in-vault prompt and relies solely on `dom0`'s qrexec `ask` gate.

## C0.1 One-Sentence Reason Per Hunk
1. `playbooks/templates/split-gpg.policy.j2` (1 insertion, 1 deletion: `allow` -> `ask` on line 3): Requires `dom0` user confirmation locked to `target={{ vault }}` before any Split-GPG client can import keys into the vault's keyring via `qubes.GpgImportKey`.

## Must-Keep-Working List (C1.4)
- `qubes-policy-lint` passes (`rc=0`) on generated `/etc/qubes/policy.d/30-split-gpg-<vault>.policy`.
- `qrexec` policy evaluation for `qubes.GpgImportKey` from configured clients to `@default` resolves to `AskResolution` with `targets_for_ask=['<vault>']` (not `AccessDenied` from missing `targets_for_ask`, which `ask default_target=` without `target=` would cause), while unlisted qubes remain denied.
- Normal `qubes.Gpg` operations (`qubes-gpg-client --list-keys`, `--clearsign`, `--verify`) from configured clients continue to work via `@default -> <vault>` without extra `dom0` prompts.
- Upstream integration suite (`tests/test.yml`, including `tests/verify-split-gpg.yml`, `yamllint .`, and `ansible-lint`) passes unchanged.

## Non-Test Diff Size (C3.1)
`1` insertion, `1` deletion (`2` lines total).
