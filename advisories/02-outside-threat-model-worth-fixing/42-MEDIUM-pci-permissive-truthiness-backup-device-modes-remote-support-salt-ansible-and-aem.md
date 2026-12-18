# <a name="dom0-pci-permissivefalse-truthiness-backup--mode-restore-qfile-dom0-unpacker-uid-0-fallback-qubes-remote-support-sshd-saltansible-rpm-oxide--anti-evil-maid-fixes-non-qsb"></a>PCI options set to False turn on in dom0, backup restore corrupts device modes, and Salt, Ansible, AEM and builder fixes

In dom0, asking for the strict setting of two PCI passthrough options turns on the weaker one instead. With `-o permissive=False`, the passthrough qube gets **unfiltered write access to the PCI configuration space**, and `-o no-strict-reset=False` turns on the setting that **allows device state and DMA to persist across qube restarts**. The merged fix is in R4.3 current-testing. Until you have it, leave these options out to get the strict default ([Workaround](#workaround)).

None of these is a security vulnerability under the Qubes threat model. Three hostile reviews found that no finding crosses a boundary of a default installation at the QSB bar. The review of the dom0 tools and the builders found that every item there needs an administrator action, a trusted backup restore, build infrastructure, or code that no caller reaches. The PCI bug requires the dom0 administrator to pass either option explicitly. They are still worth fixing: the PCI bug turns on the weaker setting exactly when the administrator asks for the stricter one.

| Status | 18 December 2026 |
|---|---|
| Severity | MEDIUM: opt-in and administrator hardening, and dom0 correctness |
| Threat model | Outside the QSB bar: each item needs an action in dom0, an opt-in package or build infrastructure |
| Shown by | `qvm-pci attach` and `virsh dumpxml` live in dom0 for the PCI bug; test suites, Salt, Ansible and sanitizer builds for the rest |
| Upstream | PCI fix merged and in R4.3 testing. The AEM label check went upstream with Advisory 61. The rest not sent. |
| Fix | Patches in this repository |
| Workaround | Leave out `-o permissive=False` and `-o no-strict-reset=False` |

## <a name="summary-of-key-verified-fixes"></a>What goes wrong

### PCI options set to False turn the option on

When a PCI device was attached in dom0, `-o permissive=False` and `-o no-strict-reset=False` were evaluated as the non-empty string `False`, which counts as true, so the option turned on. Salt `pci_strictreset: true` likewise produced `nostrictreset="yes"`.

The fix in `qubes-core-admin` (`main` and `r43`) parses boolean strings (`"False"`/`"0"`/`"no"` -> `False`) for `permissive` and `no-strict-reset` in `pci.py` and `pci.xml`, and fixes `options={}` on live PCI detach. It also runs `device-pre-assign` before changing `self._set` and checks `DeviceAlreadyAssigned` again afterwards, moves the `vm_config`/`custom_persist` validation to `domain-feature-pre-set`, anchors `_uuid_regex` with `\Z`, and checks the `revert()` revisions in `lvm.py` and `zfs.py`. These other `qubes-core-admin` changes come from this repository's patch; the title of [qubes-core-admin#1009][pr1009] names only the two options.

### Restoring a backup corrupts device attachments

`qubes-core-admin-client` (`main` and `r43`) lost Qubes 4.3 `<device mode="..." identity="..."/>` attachments on backup restore. `ask-to-attach` block devices became `required` with `*`, USB assignments were dropped, PCI device identity pinning was lost, and a missing backend qube aborted the restore. The fix preserves attachments and lets restores continue without a backend qube. It also hardens `qvm-console` and supports `@dispvm:` and `uuid:` targets. With the fix, `qvm-backup --save-profile` creates files with mode `0600`.

### qfile-dom0-unpacker falls back to root on a bad user name

The setuid-root `qfile-dom0-unpacker.c` in `qubes-core-admin-linux` (`main` and `r43`) called `getpwuid(atoi(username))`, so an invalid nonnumeric user name fell back to `uid 0` (`root`). It also let a negative `atoll()` wrap around. The fix removes both, keeps `UPDATES_MAX_BYTES=0` and `UPDATES_MAX_FILES=0` (`--ignore-size-limit`) working, and strips `p[0-9]+` partition suffixes in `zvol_is_qubes_volume`.

### qubes-remote-support leaves password login on

Enabling the opt-in `qubes-remote-support` on a Fedora 41 dom0 failed to replace the commented `#PasswordAuthentication yes`. That left **`PasswordAuthentication yes` active on dom0's `sshd`**, which is exposed to `sys-whonix` and the Tor onion service of remote support, against its key-only design. The fix rewrites the commented line, so `sshd -T` reports `passwordauthentication no` in dom0, and it supports `--vm-name` and dotted VM names.

The package is not built or installable for R4.2 or R4.3 ([qubes-issues#8140][i8140]: magic-wormhole is missing in Fedora), so no supported release is affected today. The helper already has a full dom0 shell by design, so password login adds nothing. Only a compromised `sys-whonix` could benefit by guessing the dom0 user's password over `dom0:22` during a session. Only the `sshd -T` setting was shown, in a Fedora 41 container.

### Salt, Ansible, Anti Evil Maid, TPM, rpm-oxide and the builders

In `qubes-ansible`, the patch enforces the `qubesos.core.qubes` FQCN strategy guard and adds `/bin/bash` `|| exit 1` to `put_file`. In `qubes-mgmt-salt`, it adds `|| exit 1` to `ssh-wrapper` and removes the fallback `'123456'` password hash in `sys-gui-{vnc,gpu}.sls`, and in `qubes-salt` it fixes `datetime.timezone.utc`.

In `qubes-antievilmaid`, it validates boot-time `aem` labels, blocks symlink copying from untrusted AEM media (fixing GNU `cp --no-preserve=links`), and guards empty `slot-*` globs. In `qubes-tpm-extra`, it validates PCR `0..23` and 40 hex digits in `tpm_pcr_extend.c`.

`qubes-rpm-oxide` gets fixes for UTF-8 slice panics and for overwriting `/dev/null` in the root chroot. `qubes-infrastructure` replaces GitHub's SSH host key revoked in March 2023. `qubes-builder-{rpm,debian}` enforce `LC_ALL=C rpmkeys` with `_pkgverify_level=all`, and `https://` with `ca-certificates`.

The patches also cover `qubes-fwupd`.

## <a name="am-i-affected--workaround-in-dom0"></a>Am I affected?

Run this in dom0:

```bash
# Check PCI passthrough options on all qubes:
for vm in $(qvm-ls --raw-list); do
  out=$(qvm-pci list "$vm" 2>/dev/null || true)
  [ -n "$out" ] && printf "== %s ==\n%s\n" "$vm" "$out"
done
```

## Workaround

On unpatched Qubes 4.3.2, **omit** `-o permissive=False` and `-o no-strict-reset=False` for strict filtering and reset, the safe defaults. If you used either option, detach and reattach the device without it.

## Fix and how it was tested

The 27 patches are in [`patches/verified/saturation/s5-admin-salt-ansible-aem/`](../../patches/verified/saturation/s5-admin-salt-ansible-aem/). The audit covered all 42 dom0 admin, Salt, Ansible, boot and TPM, installer and builder repositories ([`s5a` ledger](../../verification/verified-patches/saturation/coverage-ledgers/s5a-salt-ansible-aem-coverage.md), [`s5b` ledger](../../verification/verified-patches/saturation/coverage-ledgers/s5b-core-admin-builder-coverage.md)), and found `20` of them clean or already covered.

Tests included `qubes-core-admin` (`974` tests on `main`, `783` on `r43`), `qubes-core-admin-client` (`141` tests, with `socat` 1.7 and 1.8), a `-Wall -Wextra -Werror` ASan/UBSan build of `qfile-dom0-unpacker` (`--ignore-size-limit` `0` preserved), Fedora 41 `sshd -T`, Salt `3007.15`, `ansible-core` `2.16`, `cargo test` (`71/71`), a real `pbuilder`, and `rpm` 4.18, 4.20 and 6.0. Before submission, `qvm-pci attach` and `virsh dumpxml` confirmed the fixed settings live in dom0. The test did not show device state surviving restarts.

## Upstream

| Finding | State on 17 December 2026 |
|---|---|
| PCI options | [qubes-issues#11357][i11357] and the PGP-signed pull request [qubes-core-admin#1009][pr1009] were filed. marmarek merged #1009 on 11 December 2026 (`2ae2cf76b2`), and #11357 is closed. Its labels show the fix in the R4.3 current-testing repository for dom0 (`r4.3-host-cur-test`), not yet in stable. |
| AEM label check | Went upstream later, with [Advisory 61][a61], as [qubes-issues#11382][i11382] and [qubes-antievilmaid#49][aem49], both open |
| `qubes-remote-support` | Not sent: the package is not shipped for R4.2 or R4.3, and the remote helper already gets a full dom0 shell |
| `qfile-dom0-unpacker` limits | Upstream `main` `062c87ba0d` merged [qubes-core-admin-linux#238][cal238] on 7 December 2026. Its commit `cfea834` checks the two `UPDATES_MAX_*` limits itself, so the `main` file here keeps only the user-name check, while the `release4.3` file keeps both ([patch notes][notes]). |
| The rest | No submission recorded |

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

Neither check found that input from another qube could control the instruction pointer (`RIP`) or run hidden shell or delegate code, before or after the fixes (`PC_CONTROLLED = 0`).

<details>
<summary>Results, proof files and commands to rerun both checks</summary>

**qubesdb and the unpackers** (`lane-11-11322-qubesdb-unpacker-p5`, Class A1 / Class B: `0` dynamic indirect calls across 13 compiled `.o` objects, and `72/72` runs with `PC_CONTROLLED = 0` before and after the fixes). `#11322` only copied 35–45 unzeroed stack and padding bytes out of a fixed 72-byte `struct qdb_hdr`, a read-only disclosure with no memory write. The unpacker, UTF-8, GPT, `parse_socket_ident`, `input-proxy` and `#![forbid(unsafe_code)]` `qubes-rpm-oxide` bugs never divert `RIP`.

`elf_cfg_check.py` across `qubesdb-daemon`, `libqubesdb.so` and 15 compiled `.o` objects confirms `0` dynamic indirect calls in `qdb-client.o`, `db-cmds.o`, `unpack.o`, `qfile-unpacker.o`, `qfile-dom0-unpacker.o`, `unicode.o`, `gptfixer.o`, `input-proxy-{sender,receiver}.o` and `qrexec-agent.o`. The mechanism suites ([Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) `M2`/`M8`, [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) `M9`/`M11`) also confirm `0` `%n` format strings, `AT_SECURE=1` `LD_PRELOAD` scrubbing, and `O_CREAT | O_EXCL | O_NOFOLLOW` rejection of `.bashrc` and `/proc/self/mem` symlinks (`72/72` `pc_guard` runs with `PC_CONTROLLED = 0`).

**qrexec, Salt, Ansible, AEM and the other components** (`lane-15-qrexec-u2f-gpg2-frontiers`, Class A1 / Class A2: `0` dynamic-code sinks across 249 Python files, with `PC_CONTROLLED = 0` before and after). The check covers `qrexec` policy, U2F/CTAP, the USB proxy, Split-GPG2 and `gpg-sign`, `fwupd`/`jcat`, `qubes-pciback.sh`, `split-ssh`, the PDF and image converters, `qubes-manager`, opt-in YubiKey PAM (`bin/yk-auth`), and Salt/Ansible/AEM. `elf_cfg_check.py --assert-zero-indirect-calls` found `0` dynamic indirect calls or jumps across all 11 C boundary functions (`qubes-gpg-signer`, `libjcat`, `input-proxy`, `parse_socket_ident`, `qfile-dom0-unpacker`, `tpm_pcr_extend`). `py_ast_boundary_check.py` scanned 249 Python files (`91,373` LOC) and found `0` `eval`/`exec`/`pickle` and `0` `CFUNCTYPE` callbacks. All 24 shell scripts have `0` `eval` calls. In [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) (`M9`/`M10`), none of the tested Shellshock, `LD_PRELOAD`, GraphicsMagick `msl:`/`ephemeral:`/`-write`, `-oProxyCommand=`, `--checkpoint-action=` or Qt/GTK markup-link inputs had an effect (`22/22` `pytest` and `8/8` C `pc_guard` suites pass with `PC_CONTROLLED = 0`).

The proofs are [`lane-11-11322-qubesdb-unpacker-p5.md`](../../verification/pc-control-proofs/proofs/lane-11-11322-qubesdb-unpacker-p5.md) and [`lane-15-qrexec-u2f-gpg2-frontiers.md`](../../verification/pc-control-proofs/proofs/lane-15-qrexec-u2f-gpg2-frontiers.md), with their JSON verdicts [`lane-11-11322-qubesdb-unpacker-p5.json`](../../verification/pc-control-proofs/verdicts/lane-11-11322-qubesdb-unpacker-p5.json) and [`lane-15-qrexec-u2f-gpg2-frontiers.json`](../../verification/pc-control-proofs/verdicts/lane-15-qrexec-u2f-gpg2-frontiers.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run them from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-11-11322-qubesdb-unpacker-p5/tests/run_test.py
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-15-qrexec-u2f-gpg2-frontiers/tests/run_test.py
```

</details>

## Corrections to this page

Three earlier static claims were **refuted** on real Salt `3007.15` and `ansible-core` `2.16` and removed: `user-dirs` in `qubes-mgmt-salt-base-config`, a dom0 shell injection in `dom0-qvm`, and a silent success of `dom0_update` in `qubes-ansible`.

The 12 December 2026 update added the `qubes-remote-support` scope and PCI fix status. The 18 December 2026 update placed the fix in R4.3 current-testing, from the labels of #11357.

## Review records

<details>
<summary>Hostile reviews</summary>

The hostile reviews are [`07-opus-review-s5a`](../../verification/verified-patches/saturation/reviews/07-opus-review-s5a-salt-ansible.md), [`08-gemini-review-aem`](../../verification/verified-patches/saturation/reviews/08-gemini-review-aem-and-v4l2loopback.md) and [`10-opus-review-s5b`](../../verification/verified-patches/saturation/reviews/10-opus-review-s5b-core-admin-builder.md). `10-opus` confirmed the PCI and backup-restore fixes end to end at source level. A `claude-fable-5-2` review was unavailable.

</details>

[i8140]: https://github.com/QubesOS/qubes-issues/issues/8140
[i11357]: https://github.com/QubesOS/qubes-issues/issues/11357
[pr1009]: https://github.com/QubesOS/qubes-core-admin/pull/1009
[i11382]: https://github.com/QubesOS/qubes-issues/issues/11382
[aem49]: https://github.com/QubesOS/qubes-antievilmaid/pull/49
[a61]: 61-MEDIUM-core-qubes-getdate-gntalloc-backup-usb-proxy-qvc-and-aem.md
[cal238]: https://github.com/QubesOS/qubes-core-admin-linux/pull/238
[notes]: ../../patches/verified/saturation/README.md

Models used: finding and patches by models the records don't name, review by Claude Opus 5.5 and Gemini 4 Carbon, text by Claude Opus 5.5, text review by GPT 6.3 Astra.