# EXP-U45: Audited Surfaces That Held Up Cleanly

Components and exact package versions / commits audited on Qubes OS 4.3.2 (`u45`, `Xen 4.19.6`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-qrexec-4.3.15-1.fc41.x86_64`, `python3-qubesadmin-4.3.36-1.fc41.noarch`, `ansible-9.13.0-1.fc41.noarch` / `ansible-core-2.16.14-2.fc41.noarch` in `dom0`, `ansible-13.8.0-1.fc44.noarch` / `ansible-core-2.20.12-1.fc44.noarch` in `fedora-44-xfce`):

- `QubesOS/qubes-ansible-collections` `main` at `71aa2456e238` (`qubes-ansible-setup-0.2.0-1.noarch`)
- `QubesOS/qubes-ansible` `main` at `81a852b5` (`qubes-ansible-1.4.3-1.fc41.noarch` in `dom0`, `qubes-ansible-vm-1.4.3-1.fc44.noarch` in `fedora-44-xfce`)
- `QubesOS/qubes-app-linux-split-ssh` (`qubes-split-ssh-dom0-1.1.0-1.fc41.noarch`, `qubes-split-ssh-1.1.0-1.fc44.noarch`)
- `QubesOS/qubes-app-linux-split-gpg` (`qubes-gpg-split-dom0-2.0.87-1.fc41.noarch`, `qubes-gpg-split-2.0.87-1.fc44.x86_64`)

## 1. Policy Generation & Parameter Validation That Held Up

1. **`split_ssh` policy action & agent-name validation (`playbooks/split_ssh.yml:7-16`, `roles/split_ssh/tasks/main.yml:14-20`, `playbooks/templates/split-ssh.policy.j2:1-5`):**
   - `policy_action` is allow-listed against `['allow', 'ask']` in Play 1 (`split_ssh.yml:13`) before any policy template renders, blocking injection of arbitrary qrexec policy actions or options via `-e policy=...`.
   - Every agent name is checked against `^[A-Za-z0-9][A-Za-z0-9_.-]{0,63}$` in `roles/split_ssh/tasks/main.yml:17` (Plays 4, 5, and 6) before Play 7 renders `30-split-ssh-<vault>.policy`. Whitespace, newlines, `*`, `@anyvm`, `/`, and shell metacharacters in `agent` are rejected before `dom0` writes any policy file.
   - `qubes-split-ssh` re-validates `${QREXEC_SERVICE_ARGUMENT}` against `[A-Za-z0-9][A-Za-z0-9_.-]*` (max 64 chars) inside the vault RPC handler (`/etc/qubes-rpc/qubes.SshAgent:11-24`), `start-agent:10-16`, `start-forwarder:10-16`, and `split-ssh:25-31`.
   - `qubes-split-ssh-dom0-1.1.0-1.fc41` ships `/etc/qubes/policy.d/90-qubes-split-ssh.policy` (`qubes.SshAgent * @anyvm @anyvm deny`), and `30-split-ssh-<vault>.policy` sorts before `90-qubes-split-ssh.policy`. Verified live with `qubes-policy-lint` and `EXP-U7`'s `policy_matrix.py`: for single-run client/vault/agent sets (including valid unusual agent names such as `a.b_c-1` and `policy=ask`), the allowed/ask pairs match the exact requested `(client, vault, +agent)` triples and all other sources, targets, and `+agent` arguments are denied (`logs/split_ssh/case1-matrix.txt`, `case2-matrix.txt`, `case3-matrix.txt`).
   - Rerunning `split_ssh.yml` for the **same** vault with a reduced agent or client list overwrites `30-split-ssh-<vault>.policy` in place and revokes the removed `+agent` / client rules for that vault (`logs/split_ssh/case3b-matrix.txt`). (Only moving a client to a *different* vault leaves the old vault's `30-split-ssh-<old_vault>.policy` intact; see `finding-03`.)

2. **Vault and client name validation via `qube_facts` (`playbooks/split_ssh.yml:84-95`, `playbooks/split_gpg.yml:77-88`):**
   - Both policy-writing playbooks run `qubesos.core.qube_facts` with `any_errors_fatal: true` on every vault and client name in Play 2 before reaching the `dom0` policy-template play (Play 7).
   - `qube_facts.py:170` looks up `app.domains[module.params["name"]]`, failing the entire playbook on any non-existent qube name, `@anyvm`, `@tag:*`, `*`, whitespace, or path traversal (`../`). Existing Qubes domain names are constrained by `qubes.vm.validate_name()` to `\A[a-zA-Z][a-zA-Z0-9_.-]{0,30}\Z`, preventing qrexec column/token injection or directory traversal in `/etc/qubes/policy.d/30-split-*-<vault>.policy` (except uppercase `[A-Z]` characters breaking `filter_filepaths()`; see `finding-03`).

3. **`qubes.Gpg` routing in `split_gpg.yml` (aside from `qubes.GpgImportKey` in `finding-02` and cross-vault move shadowing in `finding-03`):**
   - `qubes.Gpg * {{ client }} @default allow target={{ vault }}` (`split-gpg.policy.j2:2`) permits only `{{ client }} -> @default` redirected to `{{ vault }}`. Direct calls from `{{ client }}` to another vault (`vault-b`) or from unlisted qubes (`untrusted`) are denied (`qubes-gpg-split-dom0-2.0.87-1.fc41` ships no `/etc/qubes/policy.d/` or `/etc/qubes-rpc/policy/` allow rules on R4.3.2, so `90-default.policy` falls through to default deny, verified in `baseline-matrix.json` and `logs/split_gpg/case1-matrix.txt`).
   - `qubes.Gpg2` is completely untouched (`all denied` before and after every playbook run).
   - `qubes_u2f.yml`, `bind_dirs.yml`, and `qsvc.yml` write **no** qrexec policy files; `u2f.Authenticate`, `u2f.Register`, `ctap.GetInfo`, and `ctap.ClientPin` remain `all denied` after `qubes_u2f.yml` runs (`logs/u2f/matrix.txt`).

## 2. Hostile-Qube -> `dom0` Isolation Under `qubes_proxy`

1. **Managed-qube `qube_facts` -> `dom0` template discovery (`qube_facts.py:168-203`, `qubes/api/misc.py:53-69`, `qubes/ext/block.py:42,103-105`, `qubes/ext/pci.py:291-300`):**
   - `split_ssh.yml`, `split_gpg.yml`, `qubes_u2f.yml`, and `qsvc.yml` use `hostvars[item].qubes_facts.properties.klass` and `hostvars[item].qubes_facts.properties.template` (or `qubes_facts.template_vm`) in `dom0` to add template hosts and halt qubes. Both `klass` and `template` come from `qubesd`'s trusted domain registry in `dom0`; a compromised guest cannot modify its own `klass` or `template`.
   - Guest-writable `qubes.FeaturesRequest` values in `dom0` are restricted by `qubes/api/misc.py:61-64` to `ascii_letters + digits + "-.,_= "` (no `{`, `}`, `$`, `'`, `"`, or `\n`), block device `port_id` is restricted to `\A[a-z0-9-]{1,12}\Z` (`block.py:42`), and `qube_facts` outputs are wrapped as `AnsibleUnsafeText` by `dom0`'s `TaskExecutor` while in `dom0`. Consequently, a compromised guest cannot achieve Jinja2 template injection in `dom0` through `qube_facts`.

2. **Managed-qube module output, `setup` facts, and `slurp`/`fetch` file contents under `qubes_proxy` (`qubes_proxy.py:386-455`):**
   - When `strategy = qubesos.security.qubes_proxy` is active (the `/etc/ansible/ansible.cfg` default installed by `qubes-ansible`), remote plays execute inside `disp-mgmt-<target>` via `qubes.AnsibleVM`. All JSON parsing of module results, `gather_facts: true` (`setup`), and `fetch_file`/`slurp` payloads from the managed qube stays inside the disposable VM; only `returncode` and raw `stdout`/`stderr` cross back to `dom0`.
   - In `filter_control_chars()` (`qubes_proxy.py:90-134`), CSI screen-manipulation sequences (`\x1b[2J`, cursor moves), OSC sequences (`\x1b]0;...\x07`), 8-bit C1 controls (`\x9b`), and invalid UTF-8 bytes (`\xff\xfe`) are replaced with `_` (`0x5f`), preventing arbitrary ANSI/OSC terminal escape injection and `UnicodeDecodeError` in `dom0` (only SGR reset `\x1b[0m` and 7-byte foreground colors `\x1b[0;30m`..`\x1b[1;37m` pass; `\r`/`\b`/`\a` and `O(N^2)` slicing are recorded as non-security hardening/DoS items in `finding-04`).

3. **Graceful mid-play target shutdown cleanup (`qubes_proxy.py:456-463`, `logs/hostile/h4-shutdown.log`):**
   - When a hostile or crashing target qube powers itself off (`poweroff -f`) mid-task while `ansible-playbook` in `dom0` stays alive, `qrexec-client-vm` inside `disp-mgmt-<target>` exits non-zero, `qubes.AnsibleVM` terminates, and `QubesPlayExecutor.run()` executes its `finally:` block in `dom0`, removing all 7 temporary lines for `disp-mgmt-<target>` from `/run/qubes/policy.d/30-qubes-ansible.policy`, deleting `/tmp/qubes-ansible-*`, and killing `disp-mgmt-<target>`. (Only an uncatchable `SIGKILL` of `dom0`'s `ansible-playbook` worker skips `finally:`; see `finding-04`.)

4. **Inline `!vault` variable encryption across `qubes_proxy` (`qubes_proxy.py:507-544`, `logs/hostile/h1-arm1-stock.log`):**
   - Vault IDs in `qubes_proxy_pass_vault_secret` are strictly validated against `r"[\w.-]+"` (`qubes_proxy.py:528`), blocking path traversal when writing `vault_secrets/<vault_id>`.
   - Inline `!vault`-tagged values (`AnsibleVaultEncryptedUnicode`) remain encrypted (`!vault | $ANSIBLE_VAULT;1.1;AES256...`) inside `host_vars/<target>.yaml` when `qubes_proxy_pass_vault_secret` is not set. (Whole-file `ansible-vault encrypt` `group_vars` files are decrypted by `DataLoader` before `_add_host_vars()`; documented in `finding-04` and `execution-and-copy-map.md`.)

5. **Delegated ManagementVM tag check (`qubes-rpc/qubes-ansible-manage-policies:32-43`) & `admin.vm.List` scoping:**
   - For non-`dom0` callers, `qubes-ansible-manage-policies` requires tag `created-by-<QREXEC_REMOTE_DOMAIN>` on the management domain, preventing one ManagementVM from granting policies to a VM created by `dom0` or another ManagementVM.
   - `admin.vm.List * <dispvm> dom0 allow` returns only domains for which `<dispvm>` has `admin.vm.List` permission (`dom0` and `<target>`), not the full host VM inventory.
