# EXP-U45: `dom0` vs Management Disposable Execution & Data-Copy Map

Audited on Qubes OS 4.3.2 (`u45`, `qubes-ansible-1.4.3-1.fc41.noarch` / `main` `81a852b`, `qubes-ansible-vm-1.4.3-1.fc44.noarch`, `qubes-ansible-setup-0.2.0-1.noarch` built from `71aa245`).

## 1. Per-Play Execution Location Across All Five `qubesos.setup` Playbooks

`/etc/ansible/ansible.cfg` (written by `/usr/lib/qubes/update-ansible-default-strategy`) sets `strategy = qubesos.security.qubes_proxy` globally. In `qubes_proxy.py:587-618`, hosts named `localhost` or `dom0` execute via `LinearStrategyModule` directly in `dom0`; all other hosts execute via `QubesPlayExecutor` inside a per-target management disposable (`disp-mgmt-<host>[:31]`, template `default-mgmt-dvm` -> `fedora-44-xfce`). Plays that explicitly set `strategy: ansible.builtin.linear` bypass `qubes_proxy` and run directly in `dom0` (using `delegate_to: localhost` for `qube_facts` / `qube`).

| Playbook | Play # & Name | `hosts` | `strategy` (effective) | `connection` | Runs in | Target Qube Touched / `dom0` Side Effects |
|---|---|---|---|---|---|---|
| `split_ssh.yml` | 1. Build initial groups | `localhost` | `qubes_proxy` (local branch -> `linear`) | `ansible.builtin.local` | `dom0` (`root` or caller) | Validates vars; optionally creates vault AppVMs via `qubesos.core.qube`; registers `ssh_vaults` & `ssh_clients`. |
| `split_ssh.yml` | 2. Gather qube facts | `ssh_vaults:ssh_clients` | `ansible.builtin.linear` | `ansible.builtin.local` (`delegate_to: localhost`) | `dom0` | Queries `qubesd` (`qubesadmin.Qubes()`) for each qube's properties, features, notes, tags, volumes, devices. |
| `split_ssh.yml` | 3. Discover templates from facts | `localhost` | `qubes_proxy` (local) | `ansible.builtin.local` | `dom0` | Adds templates to `ssh_vault_templates` / `ssh_client_templates` with `ansible_connection: qubesos.core.qubes`. |
| `split_ssh.yml` | 4. Prepare templates | `ssh_vault_templates:ssh_client_templates` | `qubes_proxy` (remote) | `qubesos.core.qubes` (`remote_user: root`) | `disp-mgmt-<tpl>` -> `<tpl>` (`root`) | Installs `qubes-split-ssh`, seeds `/etc/skel/.ssh/identities.d` (`0700`) in vault templates. |
| `split_ssh.yml` | 5. Configure SSH vault qube | `ssh_vaults` | `qubes_proxy` (remote) | `qubesos.core.qubes` (`remote_user: root`) | `disp-mgmt-<vault>` -> `<vault>` (`root`) | Writes `/rw/config/split-ssh-default-agent`, `~/.ssh/identities.d/<agent>`, `/rw/config/rc.local.d/30-split-ssh-vault.rc`, `~/.bashrc` block. |
| `split_ssh.yml` | 6. Configure SSH client qubes | `ssh_clients` | `qubes_proxy` (remote) | `qubesos.core.qubes` (`remote_user: root`) | `disp-mgmt-<client>` -> `<client>` (`root`) | Writes `/rw/config/split-ssh-vault`, `/rw/config/split-ssh-default-agent`, `/rw/config/rc.local.d/30-split-ssh-proxy.rc`. |
| `split_ssh.yml` | 7. Install split-SSH dom0 policy | `localhost` (`become: true`) | `qubes_proxy` (local) | `ansible.builtin.local` | `dom0` (`root`) | Runs `qubes-dom0-update -y --clean qubes-split-ssh-dom0`; writes `/etc/qubes/policy.d/30-split-ssh-<vault>.policy` (`0664 root:qubes`); deletes `/etc/qubes/policy.d/99-split-ssh-deny.policy`. |
| `split_ssh.yml` | 8. Shutdown templates and qubes | `localhost` | `qubes_proxy` (local) | `ansible.builtin.local` | `dom0` | Halts modified templates (`klass: TemplateVM`) and qubes via `qubesos.core.qube`. |
| `split_gpg.yml` | 1–3. Groups, facts, templates | `localhost` / `gpg_*` | `local` / `linear` | `ansible.builtin.local` | `dom0` | Validates vars; optionally creates vault AppVMs; discovers templates via `qube_facts`. |
| `split_gpg.yml` | 4. Prepare templates | `gpg_vault_templates:gpg_client_templates` | `qubes_proxy` (remote) | `qubesos.core.qubes` (`remote_user: root`) | `disp-mgmt-<tpl>` -> `<tpl>` (`root`) | Installs `qubes-gpg-split`; removes obsolete `/etc/profile.d/qubes-split-gpg.sh` on client templates. |
| `split_gpg.yml` | 5. Configure GPG vault qube | `gpg_vaults` | `qubes_proxy` (remote) | `qubesos.core.qubes` (`remote_user: root`) | `disp-mgmt-<vault>` -> `<vault>` (`root`) | Ensures `/home/user/.gnupg` (`0700 user:user`) exists. |
| `split_gpg.yml` | 6. Configure GPG client qubes | `gpg_clients` | `qubes_proxy` (remote) | `qubesos.core.qubes` (`remote_user: root`) | `disp-mgmt-<client>` -> `<client>` (`root`) | Runs `split_gpg` role assertions only (no client AppVM tasks). |
| `split_gpg.yml` | 7. Install split-GPG RPC policy | `localhost` (`become: true`) | `qubes_proxy` (local) | `ansible.builtin.local` | `dom0` (`root`) | Writes `/etc/qubes/policy.d/30-split-gpg-<vault>.policy` (`0664 root:qubes`); does **not** install `qubes-gpg-split-dom0`. |
| `split_gpg.yml` | 8. Shutdown templates and qubes | `localhost` | `qubes_proxy` (local) | `ansible.builtin.local` | `dom0` | Halts modified templates (`klass: TemplateVM`) and qubes. |
| `qubes_u2f.yml` | 1–3. Groups & facts | `localhost` / `qubes_u2f_*` | `qubes_proxy` (local) / `linear` | `local` | `dom0` | Discovers templates with `qube_facts(gather_template_vm=true)` and records initial state. |
| `qubes_u2f.yml` | 4. Install Qubes U2F | `qubes_u2f_install_hosts_templates` | `qubesos.security.qubes_proxy` | `qubesos.core.qube` (**bug**: typo for `qubes`) | `disp-mgmt-<tpl>` -> `<tpl>` (`root`) | Fails in `disp-mgmt-<tpl>` on stock `0.2.0-1` (`the connection plugin 'qubesos.core.qube' was not found`); when fixed to `qubesos.core.qubes`, installs `qubes-u2f` in `<tpl>`. Writes **zero** dom0 qrexec policies. |
| `qubes_u2f.yml` | 5–6. Restore template / reboot qubes | `qubes_u2f_*` | `linear` | `local` (`delegate_to: localhost`) | `dom0` | Halts or restarts templates and running target qubes if `qubes_u2f_reboot=true`. |
| `bind_dirs.yml` | 1–2, 4. Groups, facts, shutdown | `localhost` / `bind_dirs_qubes` | `local` / `linear` | `local` | `dom0` | Validates `qubes`, `paths`, `tag`; gathers `qube_facts`; halts target qubes at end. |
| `bind_dirs.yml` | 3. Configure bind-dirs | `bind_dirs_qubes` | `qubes_proxy` (remote) | `qubesos.core.qubes` (`remote_user: root`) | `disp-mgmt-<qube>` -> `<qube>` (`root`) | Writes `/rw/config/qubes-bind-dirs.d/<prio>-<tag>.conf` and creates `/rw/bind-dirs<path>`. |
| `qsvc.yml` | 1–3, 6–7. Groups, facts, dom0 flag, shutdown | `localhost` / `svc_qubes` | `local` / `linear` | `local` | `dom0` | Discovers templates; Play 6 (`qsvc_dom0`) sets `features['service.<svc>'] = '1'` via `qubesos.core.qube`; Play 7 halts templates & qubes. |
| `qsvc.yml` | 4. Install service in templates | `svc_templates` | `qubes_proxy` (remote) | `qubesos.core.qubes` (`remote_user: root`) | `disp-mgmt-<tpl>` -> `<tpl>` (`root`) | Installs packages, adds users to group, drops `/etc/systemd/system/<unit>.d/10-qubes-service.conf` (`ConditionPathExists=/run/qubes-service/<svc>`), enables units. |
| `qsvc.yml` | 5. Configure service in qubes | `svc_qubes` | `qubes_proxy` (remote) | `qubesos.core.qubes` (`remote_user: root`) | `disp-mgmt-<qube>` -> `<qube>` (`root`) | Configures `bind_dirs` (`50-service-<svc>.conf`) and writes `/rw/config/rc.local.d/30-<svc>.rc`. |
| `tests/verify-*.yml` | CI verification plays | `ci-*` qubes | `ansible.builtin.linear` | `qubesos.core.qubes` (`remote_user: user`/`root`) | **Directly in `dom0`!** | Bypasses `qubes_proxy` AND bypasses `qubesos_strategy_guard.py` (which checks only short `"qubes"`, not FQCN `"qubesos.core.qubes"`), executing modules and parsing untrusted qube JSON directly in `dom0`. |

## 2. Files, Variables, and Secrets Copied Across Boundaries

### A. `dom0` (or ManagementVM) -> `disp-mgmt-<target>` (`qubes.Filecopy` + `qubes.AnsibleVM`)
For each remote target `<target>` in a `qubes_proxy` play, `QubesPlayExecutor` creates `/tmp/qubes-ansible-<rand>.tar` (`0600`) in `dom0` and copies it via `qubes.Filecopy` to `/home/user/QubesIncoming/dom0/qubes-ansible-<rand>.tar` inside `disp-mgmt-<target>`, where `/etc/qubes-rpc/qubes.AnsibleVM` extracts it as `user`:

1. `playbook.yaml`: single-play YAML slice parsed from `play.get_path()`, rewritten with `hosts: ["<target>"]` and `strategy: linear`.
2. `roles/<role_basename>/`: full directory tree copy of every role attached to the play.
3. `inventory`: INI inventory containing only `<target>` under its non-default Ansible groups with `ansible_connection=qubes`.
4. `host_vars/<target>.yaml`: YAML dump (`AnsibleDumper`) of `variable_manager.get_vars(play=self.play, host=self.host, include_hostvars=True)` minus `filtered_vars`. **Verified live (`logs/hostile/h1-arm1-stock.log`, `logs/hostile/h2-unsafe-and-filevault.log`):**
   - **All CLI `-e` (`extra_vars`)** are copied to **every** target's `disp-mgmt-<target>` (e.g., `-e vaults=...` copies the entire system vault/client/agent topology map into `disp-mgmt-work`).
   - **Whole-file Ansible Vault files (`group_vars/all/*.yml`, `host_vars/<target>.yml` encrypted with `ansible-vault encrypt`)** are decrypted by `DataLoader` in `dom0` and re-serialized into `host_vars/<target>.yaml` **in plaintext**, **even when `qubes_proxy_pass_vault_secret` is unset**! Thus every secret in an encrypted `group_vars/all/secrets.yml` is copied in plaintext into `disp-mgmt-<untrusted_qube>`.
   - **Inline `!vault` values (`AnsibleVaultEncryptedUnicode`)** remain `!vault`-encrypted in `host_vars/<target>.yaml`.
   - **`AnsibleUnsafeText` (`!unsafe` tags and module facts)** lose their `AnsibleUnsafe` wrapper during `yaml.dump(..., Dumper=AnsibleDumper)` and reload in `disp-mgmt-<target>` as trusted `AnsibleUnicode`, allowing `{{ ... }}` Jinja2 evaluation inside `disp-mgmt-<target>`.
   - **`qubes_facts`** (if previously gathered for `<target>`): `<target>`'s Qubes properties, features, notes, tags, volumes, and devices. (`hostvars` of other hosts is excluded by `filtered_vars`.)
5. `vault_secrets/<vault_id>` (`0600`, only when `qubes_proxy_pass_vault_secret` lists `<vault_id>`): the **raw Ansible Vault passphrase** for `<vault_id>`, copied into every target's `disp-mgmt-<target>` in that play.

### B. Temporary qrexec Policy Granted to `disp-mgmt-<target>`
While `qubes.AnsibleVM` runs, `/usr/lib/qubes/qubes-rpc/qubes-ansible-manage-policies` appends 7 rules to `/run/qubes/policy.d/30-qubes-ansible.policy`:
```text
qubes.Filecopy        * <dispvm> <target> allow
qubes.VMRootShell     * <dispvm> <target> allow
qubes.VMShell         * <dispvm> <target> allow
qubes.WaitForSession  * <dispvm> <target> allow
admin.vm.CurrentState * <dispvm> <target> allow target=dom0
admin.vm.List         * <dispvm> <target> allow target=dom0
admin.vm.List         * <dispvm> dom0 allow
```
Removed in `finally:` by regex matching `<dispvm>` in column 3 (`remove_policies`). If `ansible-playbook` in `dom0` is terminated by `SIGKILL` (or power loss before reboot), `finally:` does not run and both the running `disp-mgmt-<target>` and its `qubes.VMRootShell` policy lines remain active in `/run/qubes/policy.d/30-qubes-ansible.policy` (`logs/hostile/h4-sigkill.log`).

### C. `disp-mgmt-<target>` -> `<target>` (`qubes.VMRootShell` / `qubes.VMShell`)
`connection/qubes.py` inside `disp-mgmt-<target>` sends shell commands and Ansible Python module bundles (`AnsiballZ_*.py`) over `qrexec-client-vm <target> qubes.VMRootShell` (when `remote_user: root`) or `qubes.VMShell` (when `remote_user: user`). No persistent SSH keys or split-SSH/split-GPG private keys are ever generated or copied by the playbooks (`README.md:302`).

### D. `<target>` -> `disp-mgmt-<target>` -> `dom0`
- Untrusted module JSON, `slurp`/`fetch` file contents, and `setup` facts from `<target>` are parsed inside `disp-mgmt-<target>`, **never** by `dom0`'s Ansible controller (provided `qubes_proxy` is used).
- Only `qubes.AnsibleVM`'s `returncode` and raw `stdout`/`stderr` return to `dom0`, where `qubes_proxy.py` passes `stdout` and `stderr` through `filter_control_chars()` before printing via `display.display()`.
