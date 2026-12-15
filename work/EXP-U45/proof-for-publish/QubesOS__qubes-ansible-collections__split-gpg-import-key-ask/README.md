# Proof: `qubes-ansible-collections` `split_gpg` `qubes.GpgImportKey` `ask` (`fix/split-gpg-import-key-ask`)

- **Base commit:** `QubesOS/qubes-ansible-collections` `main` `71aa2456e238` (`qubes-ansible-setup-0.2.0-1.noarch`)
- **Environment:** Bare-metal Qubes OS 4.3.2 (`Xen 4.19.6`, `KSM=0`, `qubes-gpg-split-dom0-2.0.87-1.fc41.noarch`, `qubes-gpg-split-2.0.87-1.fc44.x86_64`, `qubes-core-qrexec-4.3.15-1.fc41.x86_64`). Throwaway test qube names are role-mapped to vault-gpg/work/personal in the excerpt; unmodified logs are in `raw-logs/`.

## Before / After / Revert Table

| Arm | Policy for `qubes.GpgImportKey` | `personal` `qubes-gpg-import-key` | Attacker key in `vault-gpg` | `work` `qubes-gpg-client --verify` | Normal `work` `qubes.Gpg` sign/verify |
|---|---|---|---|---|---|
| 1 (Before) | `allow target=vault-gpg` | `rc=0` (silent, zero prompt) | Imported (`alice@example.org`) | `NO_PUBKEY` (`rc=2`) -> `GOODSIG` (`rc=0`); `TRUST_ULTIMATE` after `--trusted-key` (`#11398`) | Works |
| 2 (After) | `ask target=vault-gpg` (`lint rc=0`, `AskResolution` locked to `vault-gpg`) | Blocked at prompt (`rc=124` timeout, no unattended import) | Absent (`rc=2`) | `NO_PUBKEY` (`rc=2`) | Passed (`rc=0`, `GOODSIG`) + `verify-split-gpg.yml` `rc=0` |
| 3 (Reverted) | `allow target=vault-gpg` | `rc=0` (silent import restored) | Imported (`rc=0`) | n/a | Works |

## Lint & Collection Tests

- `yamllint .` and `ansible-lint`: pass (zero new warnings)
- `verify-split-gpg.yml` and `verify-bind-dirs.yml` on patched playbooks: `rc=0` (`All assertions passed`)

## Not Covered

- Clicking "Allow" in the interactive `dom0` qrexec GUI confirmation dialog was not exercised on the headless bare-metal host; `qrexec.policy.parser` verified `AskResolution(targets_for_ask=['vault-gpg'])` and `qubes-policy-lint` passed `rc=0`.
