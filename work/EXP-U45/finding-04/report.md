# EXP-U45-04: `qubes-ansible` `qubes_proxy` `!unsafe` stripping, whole-file vault plaintext copy, `O(N^2)` `filter_control_chars()` CPU DoS + `\r`/`\b`/`\a` passthrough, and `SIGKILL` policy persistence (`tracker-only`, non-security)

Audited on `QubesOS/qubes-ansible` `main` (`81a852b5e8b4`, shipped `qubes-ansible-1.4.3-1.fc41.noarch` in `dom0` and `qubes-ansible-vm-1.4.3-1.fc44.noarch` in `fedora-44-xfce`) on bare-metal `perf3bm` (`KSM=0`) and nested lab `u45`. Classified `tracker-only` (`[bug:mid]`, defense-in-depth / hardening / DoS) under the strict Qubes OS threat model and 14 Dec non-security stop (no realistic unassisted guest -> `dom0` confidentiality/integrity break without admin-provided `!unsafe` vars or `group_vars/all` file vaults).

## 1. `_add_host_vars()` strips `!unsafe` (`AnsibleUnsafeText`) on `ansible-core` 2.16–2.18 (`qubes_proxy.py:217-225`)

- **Cause:** `yaml.dump(target_vars, host_vars_file, Dumper=AnsibleDumper)` serializes `AnsibleUnsafeText` as a plain YAML string (dropping `!unsafe`). When `disp-mgmt-<target>` loads `host_vars/<target>.yaml`, strings previously marked `!unsafe` (or module facts from `dom0` local tasks) reload as trusted `AnsibleUnicode` and execute `{{ ... }}` as Jinja2 inside `disp-mgmt-<target>` (which holds `qubes.VMRootShell` into `<target>`). (Note: on `ansible-core` 2.19+, Data Tagging keeps plain reloaded YAML strings untrusted by default, and `AnsibleDumper` became a factory function rather than a class.)
- **Live proof (`perf3bm` `KSM=0` & `u45`):**
  - Before (`perf3bm` stock `1.4.3`, `logs/hostile/h2-unsafe-and-filevault.log`): `untrusted_fact: !unsafe "{{ lookup('pipe', 'echo UNSAFE_EVALUATED_IN_DISPMGMT_UID=' ~ lookup('pipe', 'id -u')) }}"` executed inside `disp-mgmt-*`, printing `EVAL=UNSAFE_EVALUATED_IN_DISPMGMT_UID=1000`.
  - After (`patch/04-qubes-ansible-unsafe-dumper-and-linear-filter.patch`, using `str.__str__(data)` for Fedora 41 `libyaml` `CEmitter` compatibility and guarded on `isinstance(AnsibleDumper, type)` for `ansible-core` 2.20+ compatibility; `u45` `h2-patched-live.log`): printed literal `EVAL={{ lookup('pipe', 'echo UNSAFE_EVALUATED') }}` (`rc=0`), zero evaluation.

## 2. Whole-file `ansible-vault encrypt` `group_vars` are copied in plaintext into every target's `disp-mgmt-<target>` even without `qubes_proxy_pass_vault_secret`

- **Cause:** `DataLoader` decrypts whole-file vault YAML (`group_vars/all/secrets.yml`) into plain `AnsibleUnicode` strings in `variable_manager.get_vars()` before `_add_host_vars()` dumps `target_vars` into `host_vars/<target>.yaml`. Only inline `!vault`-tagged scalars stay encrypted (`AnsibleVaultEncryptedUnicode`).
- **Live proof (`perf3bm` `logs/hostile/h2-unsafe-and-filevault.log`):** With `qubes_proxy_pass_vault_secret` **unset**, `disp-mgmt-e2e-exp-u45-cln` received `shared_file_vault_secret` in plaintext (`FILE_VAULT=FILE_VAULT_SECRET_SHOULD_NOT_LEAK_U45`). Users placing multi-qube secrets in file-encrypted `group_vars/all/*.yml` should switch to per-host `host_vars/<qube>.yml` or inline `!vault` values.

## 3. `filter_control_chars()` `O(N^2)` CPU DoS in `dom0` and `\r`/`\b`/`\a` terminal spoofing (`qubes_proxy.py:90-134`)

- **Cause:** `filter_control_chars()` slices `text = text[1:]` and concatenates `new_buff += current_byte` on immutable `bytes` in a `while len(text) > 0:` loop (`O(N^2)` byte copies in `dom0`, unbounded by `p.communicate()`), and explicitly permits `\a` (`0x07`), `\b` (`0x08`), and `\r` (`0x0d`), letting a hostile qube overwrite/spoof lines on the `dom0` terminal. (CSI `\x1b[2J`, OSC `\x1b]0;...`, C1 `\x9b`, and invalid UTF-8 are replaced with `_`, and Ansible 2.20 inside Fedora 44 `disp-mgmt-*` rejects invalid UTF-8 module JSON before it reaches `dom0`.)
- **Live bare-metal `KSM=0` benchmark (`perf3bm` `run_perf3bm.out`):**
  - Stock `1.4.3`: `50 KB -> 0.0566 s`, `200 KB -> 0.8773 s`, **`500 KB -> 8.2173 s`** (145x slower for 10x bytes; 5 MB hangs `dom0` CPU for >13 minutes).
  - Patched (`patch/04-qubes-ansible-unsafe-dumper-and-linear-filter.patch`, linear `bytearray` + stripping `\r`/`\b`/`\a`): `50 KB -> 0.0038 s`, `200 KB -> 0.0155 s`, **`500 KB -> 0.0394 s`** (**208x faster**), **`5 MB -> 0.3980 s`**.
  - Verified live through `qubes_proxy` (`u45` `u45-final-two.txt`) and three-arm `pytest` (`poc/test_proxy_dumper_filter_units.py`, `black -l 80` clean).

## 4. `SIGKILL` of `dom0` `ansible-playbook` leaves `/run/qubes/policy.d/30-qubes-ansible.policy` active (`qubes_proxy.py:394-463`)

- **Live proof (`u45` `u45_finish.out`):** Graceful mid-play target `poweroff -f` triggers `finally:` and cleans up `/run/qubes/policy.d/30-qubes-ansible.policy` cleanly, whereas `kill -9` on `ansible-playbook` skips `finally:` and leaves all 7 `allow` lines (including `qubes.VMRootShell * disp-mgmt-<target> <target> allow`) active in `/run/qubes/policy.d/30-qubes-ansible.policy` until manual cleanup or reboot.

## 5. Live confirmation of prior `s5a` / Advisory 42 `qubesos_strategy_guard.py` FQCN bypass (not re-claimed as new)

- Re-confirmed on shipped `qubes-ansible-1.4.3-1.fc41` (`u45` `logs/guard-fqcn-check.log` vs `logs/guard-short-control.log`): `strategy: linear` + `connection: qubes` is blocked (`rc=1`), whereas `strategy: linear` + `connection: qubesos.core.qubes` (also used by `qubes-ansible-collections/tests/verify-*.yml`) bypasses `qubesos_strategy_guard.py:86` (`rc=0`) and runs directly in `dom0`.
