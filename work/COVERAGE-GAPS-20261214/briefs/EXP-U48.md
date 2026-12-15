# EXP-U48: Heads booting an installed Qubes, the fwupd Heads path, and the AEM page

| Field | Value |
|---|---|
| Rank | 18 |
| Category | `unspecified-high` |
| Hosts | aws3 (QEMU with an emulated TPM; lab `u48` for the Qubes disk) |
| Effort | 8 to 10 hours |
| Depends on | nothing |
| Coverage table rows | 56, 57, 90 |

## Why it matters

Users who want boot integrity on Qubes use Heads (on several laptops sold with Qubes) or Anti Evil Maid (AEM). The audit found and proved a Heads bug in the USB-boot path under QEMU with an emulated TPM (advisory 59, proof `linuxboot__heads__2280`). It tested the AEM package in a Fedora VM with an emulated TPM (proof `QubesOS__qubes-antievilmaid__49`: "Not tested: a real DRTM ... launch ..., booting Xen").

Four things were left. Nobody booted an installed Qubes through Heads: signed `/boot` hashes, the kexec of Xen and dom0, the TPM disk-unlock key, and the re-sign step after a dom0 kernel update. sub-a5 left one open item: `unpack_initramfs.sh` runs `cpio -i -d` on initrds from untrusted ISOs. The proof `fwupd__fwupd__contrib-qubes-jcat-unsigned` says of the `update-heads` path that it "parses the metadata in dom0 without that second check. That path was not run". And EXP-U28 skipped `anti-evil-maid.rst`: "not run (needs TPM and AEM boot)".

The attackers are someone with the disk or a USB stick in hand, and a compromised UpdateVM for the fwupd path. The boundary is unverified storage to code that runs before dom0, or as dom0, with TPM secrets in reach.

## Already covered (read first, don't repeat)

- `runs/master-completion-20261211/sub-a5-heads-and-antievilmaid/REPORT.md`, `sub-v1-heads-adversarial-review/REPORT.md`, advisory 59.
- Proof `linuxboot__heads__2280`: the QEMU board `qemu-coreboot-fbwhiptail-tpm2`, the build container, `swtpm`, and the matrix script `heads-e2e/run_heads_matrix.py`.
- sub-f3 and sub-vf3 (TrenchBoot, Dasharo, TrouSerS), advisory 65, proofs `TrenchBoot__grub__issue-49-qemu`, `TrenchBoot__landing-zone__issue-78`.
- EXP-U3: fwupd's dom0 checks for `refresh`, live on bare metal.

## Scope

`linuxboot/heads` master (fetch again; `ca3541e` was current on 12 Dec): `initrd/bin/kexec-select-boot.sh`, `kexec-boot.sh`, `kexec-parse-boot.sh`, `kexec-save-default.sh`, `kexec-seal-key.sh`, `kexec-unseal-key.sh`, `qubes-measure-luks.sh`, `unpack_initramfs.sh`, `tpmr.sh`, `gui-init.sh` (a clone from 11 Dec is in `runs/master-completion-20261211/sub-a5-heads-and-antievilmaid/heads/`). `QubesOS/qubes-fwupd` (patches 0001 to 0011) and upstream fwupd's `contrib/qubes` Heads code. `QubesOS/qubes-antievilmaid` at `c085d77`, `qubes-tpm-extra`, `qubes-trousers-changer`. `qubes-doc` `anti-evil-maid.rst`.

## Method

1. In QEMU on aws3: the Heads ROM for the QEMU TPM 2.0 board, `swtpm`, and a disk with R4.3.2 installed in the layout Heads expects (unencrypted `/boot`). Walk the owner's steps: sign `/boot`, set the default boot entry, seal the disk-unlock key, reboot. Xen and dom0 must boot with the key unsealed.
2. Tamper cases, each with the reaction Heads should show: a changed `grub.cfg`, Xen binary, dom0 kernel or initramfs; added files in `/boot`; a changed Xen command line; an old signed `/boot` played back; a second disk with a look-alike `/boot`; a swapped LUKS header.
3. Update the dom0 kernel inside Qubes, then go through the re-sign step. What does Heads show? What could a compromised dom0 get the user to sign? That is a design limit: describe it plainly.
4. The cpio item: a crafted initrd inside an unsigned ISO. Does the cpio in the Heads initrd write outside its scratch directory?
5. fwupd: run the `update-heads` flow against a local stand-in for the firmware service, with good and with forged metadata, in a nested lab. Confirm or refute the missing second check.
6. The AEM page: follow `anti-evil-maid.rst` on a nested 4.3.2 with an emulated TPM 2.0 as far as it goes without Intel TXT, and record where it stops. A measured launch (DRTM) stays "needs hardware".

## Expected proof

Serial logs and whole-screen dumps for each case, and one table (tamper, expected, observed). The Heads maintainers already have #2280. Anything new is one considered issue through the judge queue.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u48-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U48/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
