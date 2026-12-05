# `dom0` PCI `permissive="False"` truthiness, backup `<device>` mode restore, `qfile-dom0-unpacker` `uid 0` fallback, `qubes-remote-support` `sshd`, Salt/Ansible, `rpm-oxide`, & Anti-Evil-Maid fixes (non-QSB)

> **Non-QSB scope & verification summary:** Across all **42** `dom0` admin, Salt, Ansible, boot/TPM, installer, and builder repositories audited in `Lane S5a` + `Lane S5b` (`27` verified patch files; `20` clean/already-covered repos), **0** findings cross a default-install Qubes boundary at the QSB bar (`07-opus`, `08-gemini`, `10-opus`). Three v1 static claims (`qubes-mgmt-salt-base-config` `user-dirs`, `dom0-qvm` `dom0` shell injection, and `qubes-ansible` `dom0_update` silent success) were **refuted** on real Salt `3007.15` / `ansible-core` `2.16` and removed.

In plain English: (1) passing `-o permissive=False` or `-o no-strict-reset=False` when attaching a PCI device in `dom0` was evaluated as non-empty (`True`), silently turning *on* `permissive` (granting the PCI-passthrough qube **unfiltered PCI config-space write access**) or `no-strict-reset` (permitting **device state/DMA persistence across qube restarts**) when the admin explicitly asked for the strict/safe setting; (2) restoring a Qubes 4.3 backup corrupted `<device mode="..." identity="..."/>` attachments; (3) setuid-root `qfile-dom0-unpacker` fell back to `uid 0` (`root`) on invalid non-numeric usernames; (4) enabling opt-in `qubes-remote-support` on Fedora 41 `dom0` failed to replace commented `#PasswordAuthentication yes`, leaving **`PasswordAuthentication yes` active on `dom0`'s `sshd` exposed to `sys-whonix` / the Tor remote-support onion service** (undermining its key-only authentication design); and (5) `qubes-rpm-oxide`, `qubes-ansible`, `qubes-mgmt-salt*`, `qubes-antievilmaid`, `qubes-infrastructure`, and `qubes-builder-*` had verified input-validation and reliability bugs.

| | |
|---|---|
| **Classification** | **Outside QSB bar (`02-outside-threat-model-worth-fixing`, MEDIUM opt-in/admin hardening & `dom0` correctness)** |
| **Repositories audited** | All 42 `Lane S5` repositories ([`s5a` ledger](../../verification/verified-patches/saturation/coverage-ledgers/s5a-salt-ansible-aem-coverage.md), [`s5b` ledger](../../verification/verified-patches/saturation/coverage-ledgers/s5b-core-admin-builder-coverage.md)) |
| **Verification** | `qubes-core-admin` (`974` `main` / `783` `r43` tests), `qubes-core-admin-client` (`141` tests + `socat` 1.7/1.8), `-Wall -Wextra -Werror` ASan/UBSan `qfile-dom0-unpacker` (`--ignore-size-limit` `0` preserved), Fedora 41 `sshd -T`, Salt `3007.15`, `ansible-core` `2.16`, `cargo test` (`71/71`), real `pbuilder`, & `rpm` 4.18/4.20/6.0 |
| **Hostile reviews** | [`07-opus-review-s5a`](../../verification/verified-patches/saturation/reviews/07-opus-review-s5a-salt-ansible.md), [`08-gemini-review-aem`](../../verification/verified-patches/saturation/reviews/08-gemini-review-aem-and-v4l2loopback.md), & [`10-opus-review-s5b`](../../verification/verified-patches/saturation/reviews/10-opus-review-s5b-core-admin-builder.md) (`claude-fable-5-2` review unavailable) |
| **Verified patches** | [`patches/verified/saturation/s5-admin-salt-ansible-aem/`](../../patches/verified/saturation/s5-admin-salt-ansible-aem/) (`27` patch files) |

## Summary of key verified fixes

1. **`qubes-core-admin` (`main` & `r43`):** Parses boolean strings (`"False"`/`"0"`/`"no"` -> `False`) on PCI `permissive` and `no-strict-reset` in `pci.py` & `pci.xml` (previously Salt `pci_strictreset: true` produced `nostrictreset="yes"` — allowing device state/DMA persistence across qube restarts — and `-o permissive=False` granted unfiltered PCI config-space write access; also fixes `options={}` on live PCI detach), runs `device-pre-assign` before mutating `self._set` (re-checking `DeviceAlreadyAssigned` afterward), moves `vm_config`/`custom_persist` validation to `domain-feature-pre-set`, anchors `_uuid_regex` with `\Z`, and checks `revert()` revisions in `lvm.py`/`zfs.py`.
2. **`qubes-core-admin-client` (`main` & `r43`):** Preserves Qubes 4.3 `<device mode="..." identity="..."/>` on backup restore (previously `ask-to-attach` block devices escalated to `required` + `*`, USB assignments were dropped on restore on both branches, PCI device identity pinning was lost, and missing backend qubes aborted restore), hardens `qvm-console` (`@dispvm:`/`uuid:` targets now work too), and creates `qvm-backup --save-profile` files with mode `0600`.
3. **`qubes-core-admin-linux` (`main` & `r43`):** Removes `getpwuid(atoi(username))` (`uid 0` fallback on invalid usernames) and negative `atoll()` wraparound in setuid-root `qfile-dom0-unpacker.c` while keeping `UPDATES_MAX_BYTES=0` / `UPDATES_MAX_FILES=0` (`--ignore-size-limit`) working, and strips `p[0-9]+` partition suffixes in `zvol_is_qubes_volume`.
4. **`qubes-remote-support`, `qubes-ansible*`, & `qubes-mgmt-salt*`:** Rewrites commented `#PasswordAuthentication` so `sshd -T` reports `passwordauthentication no` in `dom0` (preventing password-auth exposure on `dom0`'s Tor/onion remote-support `sshd`) while supporting `--vm-name` and dotted VM names; enforces `qubesos.core.qubes` FQCN strategy guard and `put_file` `/bin/bash` `|| exit 1` in `qubes-ansible`; adds `|| exit 1` in `qubes-mgmt-salt` `ssh-wrapper`; removes fallback `'123456'` password hash in `sys-gui-{vnc,gpu}.sls`; and fixes `datetime.timezone.utc` in `qubes-salt`.
5. **`qubes-antievilmaid`, `qubes-tpm-extra`, `qubes-rpm-oxide`, `qubes-fwupd`, `qubes-infrastructure`, & `qubes-builder-*`:** Validates boot-time `aem` labels, blocks symlink copying from untrusted AEM media (fixing GNU `cp --no-preserve=links`), and guards empty `slot-*` globs in `qubes-antievilmaid`; validates PCR `0..23` + 40-hex in `tpm_pcr_extend.c`; fixes UTF-8 slice panics and root chroot `/dev/null` clobbering in `qubes-rpm-oxide`; replaces GitHub's revoked March 2023 SSH host key in `qubes-infrastructure`; and enforces `LC_ALL=C rpmkeys` `_pkgverify_level=all` and `https://` + `ca-certificates` in `qubes-builder-{rpm,debian}`.

## Am I affected? & Workaround (in `dom0`)

```bash
# Check PCI passthrough options on all qubes:
for vm in $(qvm-ls --raw-list); do
  out=$(qvm-pci list "$vm" 2>/dev/null || true)
  [ -n "$out" ] && printf "== %s ==\n%s\n" "$vm" "$out"
done
```

Never pass `-o permissive=False` or `-o no-strict-reset=False` on unpatched Qubes 4.3.2: **omit** the option completely when you want strict filtering/reset (the safe default when omitted).
