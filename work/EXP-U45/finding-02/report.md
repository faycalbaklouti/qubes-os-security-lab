# EXP-U45-02: `qubesos.setup.split_gpg` grants unconditional `allow` on `qubes.GpgImportKey`

`playbooks/templates/split-gpg.policy.j2:3` writes `qubes.GpgImportKey * {{ client }} @default allow target={{ vault }}` for every configured client qube. Unlike `qubes.Gpg` (whose vault service `qubes.Gpg.service:33-38` requires a `zenity --question` click inside the vault), `qubes.GpgImportKey.service` executes `/usr/bin/gpg2 --no-tty --import` unconditionally with no prompt or notification; upstream `qubes-app-linux-split-gpg` sets `qubes.GpgImportKey.policy` to `$anyvm $anyvm ask` because `dom0` qrexec policy is the sole confirmation gate.

| Field | Value |
|---|---|
| Repository | `QubesOS/qubes-ansible-collections` (`main` `71aa2456e238`) |
| Shipped / tested packages | `qubes-ansible-setup-0.2.0-1.noarch` (built from `71aa245`), `qubes-gpg-split-dom0-2.0.87-1.fc41.noarch`, `qubes-gpg-split-2.0.87-1.fc44.x86_64`, `qubes-core-qrexec-4.3.15-1.fc41.x86_64` |
| Security grounds | **Attacker:** compromised client qube configured in `qubesos.setup.split_gpg` (controls arbitrary OpenPGP key bundles piped to `qubes.GpgImportKey`). **Boundary crossed:** compromised client qube -> shared GPG vault keyring -> sibling client signature verification. **Precondition:** two or more clients share a Split-GPG vault configured with `qubesos.setup.split_gpg` (the documented `clients=work,personal` example in `README.md`). **Shown:** live bare-metal Qubes OS 4.3.2 (`KSM=0`) three-arm proof: `personal` silently imported `alice@example.org` (`rc=0`, zero prompt), turning `work`'s `qubes-gpg-client --verify` from `NO_PUBKEY` (`rc=2`) into `GOODSIG` (`rc=0`), and into `TRUST_ULTIMATE` when composed with `--trusted-key` (`QubesOS/qubes-issues#11398`). |
| Severity / proposed tag | **Low** (`[sec:low]`, opt-in Split-GPG setup via `qubesos.setup.split_gpg`; removes the pre-existing-key precondition of `#11398` on shared vaults) |
| Evidence tier | Live bare-metal Qubes OS 4.3.2 (`Xen 4.19.6`, `KSM=0`, `perf3bm`, `boot_id=3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`) + `policy_matrix.py` + `qubes-policy-lint` + `verify-split-gpg.yml` + `yamllint`/`ansible-lint` |
| Artifacts | `patch/01-collections-gpg-import-key-ask.patch`, `patch/qubes-ansible-collections-gpg-import-key-ask.bundle`, `planned-pr-title.txt`, `planned-pr-body.md`, `c12-maintainer-note.md` |

## Root Cause & Design Verification

`qubes-core-qrexec` R4.1+ rejects `qubes.GpgImportKey * <client> @default ask default_target=<vault>` at evaluation time (`denied: policy define 'ask' action ... but no target is available to choose from`) because `@default` does not populate `targets_for_ask`. Testing against the real `qrexec.policy.parser` and `qubes-policy-lint` on Qubes OS 4.3.2 confirmed that `qubes.GpgImportKey * {{ client }} @default ask target={{ vault }}` is the minimal 1-word fix: it passes `qubes-policy-lint` (`rc=0`), resolves to `AskResolution(targets_for_ask=['<vault>'])` (prompt locked to `<vault>`), keeps unlisted clients denied, and leaves `qubes.Gpg` at `allow target={{ vault }}`.

## Fix & Verification

Branch `fix/split-gpg-import-key-ask` on `71aa2456` (commit `840b9943`, 1 line changed in `playbooks/templates/split-gpg.policy.j2`):
- **Bare-metal 3-arm proof (`proof-for-publish/QubesOS__qubes-ansible-collections__split-gpg-import-key-ask/`):**
  - Arm 1 (stock `allow`): `qubes-gpg-import-key` returned `rc=0` with no prompt (`qrexec: qubes.GpgImportKey+: ... -> @default: allowed`); `work` verification went `NO_PUBKEY` (`rc=2`) -> `GOODSIG` (`rc=0`) -> `TRUST_ULTIMATE` (`rc=0` after `--trusted-key`).
  - Arm 2 (patched `ask target=<vault>`): `qubes-policy-lint` `rc=0`; `policy_matrix.py` reported `qubes.GpgImportKey: ask` for configured clients only; unattended `qubes-gpg-import-key` timed out at the confirmation gate (`rc=124`), key remained absent (`rc=2`), `work` verification stayed `NO_PUBKEY` (`rc=2`), normal `qubes.Gpg` sign/verify regression passed (`rc=0`), and upstream `tests/verify-split-gpg.yml` + `tests/verify-bind-dirs.yml` passed (`rc=0`).
  - Arm 3 (reverted `allow`): silent import succeeded (`rc=0`, key present `rc=0`) again.
- **CI linters:** `yamllint .` and `ansible-lint` passed with zero new warnings.
