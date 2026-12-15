# EXP-U45-03: `qubes-ansible-collections` policy-file naming, stale cross-vault grants, `qubes_u2f` breakage on shipped R4.3.2, `StandaloneVM` shutdown failure, and `qsvc` comma-splitting (`tracker-only`, non-security)

Audited on `QubesOS/qubes-ansible-collections` `main` (`71aa2456e238`, `qubes-ansible-setup-0.2.0-1.noarch`) against live Qubes OS 4.3.2 (`u45` nested lab + `perf3bm` bare metal `KSM=0`). All items below are functional, reliability, or policy-lifecycle defects (`[bug:mid]`, `tracker-only` under the 14 Dec non-security submission stop).

## 1. Uppercase letters in valid vault names break all qrexec policies host-wide (`split_ssh.yml:211`, `split_gpg.yml:182`)

- **Cause:** Qubes OS permits uppercase ASCII letters in VM names (`qubes.vm.validate_name`: `\A[a-zA-Z][a-zA-Z0-9_.-]*\Z`, e.g. `Vault-GPG`, `Vault-SSH`). Both `playbooks/split_ssh.yml:211` and `playbooks/split_gpg.yml:182` write `/etc/qubes/policy.d/30-split-{ssh,gpg}-{{ item.key }}.policy` using the raw vault name. However, `qrexec.policy.parser.filter_filepaths()` (`qrexec/policy/parser.py:64,92-94`) restricts `.policy` filenames to `FILENAME_ALLOWED_CHARSET = digits + ascii_lowercase + "_.-"` and raises `AccessDenied("invalid filename: ...")` **all-or-nothing** across `/etc/qubes/policy.d/`.
- **Live 3-arm proof (`u45`, `u45-final-readout.txt`):**
  - Baseline: `qrexec-client-vm dom0 qubes.GetRandomizedTime` from `sys-net` returned timestamp (`rc=0`).
  - Arm 1 (stock `30-split-gpg-Vault-GPG.policy`): unrelated `qubes.GetRandomizedTime` immediately failed (`Request refused`, `rc=126`); `qrexec-policy-daemon` logged `qrexec.exc.AccessDenied: invalid filename: /etc/qubes/policy.d/30-split-gpg-Vault-GPG.policy`. Notably, `qubes-policy-lint /etc/qubes/policy.d/*.policy` still exited `0` because it parses concatenated contents in-memory without checking filenames.
  - Arm 2 (`patch/02-collections-lowercase-policy-filename.patch` — keeps lowercase names verbatim and encodes mixed-case names as `<lower>-<sha256[:8]>` to avoid collisions between case-distinct names): wrote `/etc/qubes/policy.d/30-split-gpg-vault-gpg-d3d111de.policy`; `qubes.GetRandomizedTime` succeeded (`rc=0`), `qubes-policy-lint` passed (`rc=0`), and `policy_matrix.py` resolved `qubes.Gpg: allow->Vault-GPG` and `qubes.GpgImportKey: ask` cleanly. `yamllint .` and `ansible-lint` pass.
  - Arm 3 (reverted uppercase filename): `qubes.GetRandomizedTime` returned `rc=126` again; removing the file restored `rc=0`.

## 2. Moving a client to another vault leaves stale allow rules and shadows `@default` in `split_gpg` (`split_ssh.yml:208-220`, `split_gpg.yml:179-189`)

- **Cause:** Each playbook writes only `/etc/qubes/policy.d/30-split-{ssh,gpg}-<vault>.policy` for vaults listed in the current invocation and never strips rules for the moved client from earlier `30-split-*-<other_vault>.policy` files.
- **Live proof (`perf3bm` `KSM=0` & `u45`):**
  - **`split_ssh` (`u45` `run_fast.out`):** After configuring `ssh-work -> vault-ssh-a` (`30-split-ssh-vault-ssh-a.policy`) and then re-running `split_ssh.yml` for `ssh-work -> vault_ssh.1` (`30-split-ssh-vault_ssh.1.policy`), `30-split-ssh-vault-ssh-a.policy` remained active; `ssh-work` could still list keys from `vault-ssh-a` (`stale_vault_a_rc=0`, `256 SHA256:... old-vault-a-key`). (Rerunning on the *same* vault `vault_ssh.1` with agent `extra` removed properly revoked `qubes.SshAgent+extra -> all denied`.)
  - **`split_gpg` (`perf3bm` `run_perf3bm.out` + `u45` `policy_matrix.py`):** After configuring `work -> vault-gpg-a` and then moving `work -> vault-gpg-b` (`gpg_case2_rc=0`), `30-split-gpg-vault-gpg-a.policy` remained on disk and sorted alphabetically before `30-split-gpg-vault-gpg-b.policy`. Both `policy_matrix.py` and live `qubes-gpg-client --list-keys` in `work` confirmed `@default` continued routing `work` to `vault-gpg-a` (`Vault A Key <vault-a@example.org>`) instead of `vault-gpg-b`.

## 3. `qubes_u2f.yml` fails in Play 2 on shipped R4.3.2 `qubes-ansible-1.4.3` (plus Play 4 typo from `s5a`)

- **Live proof (`perf3bm` `logs/u2f/stock.log` & `patched.log`):**
  - On shipped `qubes-ansible-1.4.3-1.fc41.noarch`, `qubes_u2f.yml:27` passes `gather_template_vm: true` to `qubesos.core.qube_facts`, which fails in Play 2 before reaching Play 4: `Unsupported parameters for (qubesos.core.qube_facts) module: gather_template_vm. Supported parameters include: name.` (`rpm_spec/qubes-ansible-setup.spec.in` requires unversioned `qubes-ansible`, lacking a minimum version bound).
  - On `qubes-ansible` `main` (which adds `gather_template_vm`), Play 4 (`qubes_u2f.yml:63`) still has the `connection: qubesos.core.qube` typo previously recorded in `s5a` (Advisory 42).
  - `qubes_u2f.yml` writes no qrexec policy (`u2f.*` and `ctap.*` remain `all denied`).

## 4. `StandaloneVM` / `DispVM` fails Play 8 template shutdown (`split_ssh.yml:236`, `split_gpg.yml:202`, `qsvc.yml:128`)

- **Cause:** `Discover templates` adds non-`AppVM` qubes (such as `StandaloneVM` or named `DispVM`) to `*_templates`, and the final shutdown play calls `qubesos.core.qube` with hardcoded `klass: TemplateVM`.
- **Live proof (`u45` `logs/split_ssh/case4-standalone-check.log`):** Fails with `rc=2`: `Current Qube type is StandaloneVM and cannot be changed to TemplateVM`.

## 5. `qsvc.yml` comma-splits single-string `rc_local_lines` (corrupting its own `README.md:241` example) and prior `s5a` `split_ssh.yml` `clients` mismatch

- `playbooks/qsvc.yml:102` runs `rc_local_lines.split(',')` when `rc_local_lines` is a string, breaking commands containing commas such as `README.md:241`'s `mount /var/lib/docker -o dev,suid,remount 2>/dev/null || true` into three broken lines (`mount ... -o dev`, `suid`, `remount ...`), and in `README.md:241`'s exact CLI form `-e 'rc_local_lines=mount /var/lib/docker -o dev,suid,remount 2>/dev/null || true'`, Ansible's `key=val` extra-vars parser truncates `rc_local_lines` at the first space (`mount`). Verified live on `u45` (`logs/u45/logs/qsvc/run-comma-bug.log`, `rc=0`): `service.u45demo=1` and `binds+=( '/var/lib/u45demo' )` succeeded while `/rw/config/rc.local.d/30-u45demo.rc` was written as `#!/bin/sh\nmount`.
- Re-confirmed `s5a` Finding #10 live on `u45` (`logs/split-ssh-readme-clients.log`): `README.md:62`'s `-e vault=vault -e clients=work,personal` fails Play 1 assertion (`rc=2`).
