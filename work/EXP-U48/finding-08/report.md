# finding-08 (docs / UX): AEM documentation still states TPM 1.2 only, README step 2b fails on TPM 2.0, and boot-time seal failure hides its reason from the journal

Status: tracker-only, non-security, low.
Duplicate check:
- `QubesOS/qubes-doc` `user/security-in-qubes/anti-evil-maid.rst` ("requires a TPM 1.2 interface"): **duplicate of open PR `QubesOS/qubes-doc#1774`** ("Anti Evil Maid supports TPM 2.0, not only TPM 1.2", opened 2026-11-09 by `hippalectryon-0`). Do not open a duplicate PR.
- `QubesOS/qubes-issues#6793` ("Add TPM2 support to AEM", open since 2021-07-25) already tracks TPM 2.0 support; commit `87175b0` merged TPM 2.0 support into `qubes-antievilmaid` on 2023-06-23 (present in every tag since `R4.2.0` and shipped in R4.3.2 `anti-evil-maid-4.2.1-1.fc41`).

## Live walkthrough of `anti-evil-maid.rst` + `qubes-antievilmaid/README` on nested Qubes OS 4.3.2 with emulated TPM 2.0 (`swtpm 0.8.2`, KSM on at L0, no Intel TXT)

| Step | Documented instruction | Observed on nested R4.3.2 + TPM 2.0 |
|---|---|---|
| Requirements (`anti-evil-maid.rst` & `README`) | "requires a TPM 1.2 interface" / "Only TPM version 1.2 is currently supported" | Outdated: `validatetpm()` in `/sbin/anti-evil-maid-lib` reads `/sys/class/tpm/tpm0/tpm_version_major` (`2`) and sources `/sbin/anti-evil-maid-lib-tpm2`. Every TPM step ran cleanly on TPM 2.0. |
| 2a Install | `qubes-dom0-update anti-evil-maid` | Installed the 11 signed R4.3.2 packages (`anti-evil-maid-4.2.1-1`, `tboot-1.11.2-7`, `tpm-extra-4.2.1-1`, `trousers-changer-4.2.2-1`, `tpm-tools`, `trousers`, `oathtool`, `qrencode`, etc.; `rpm -K` digests + signatures OK, offline from local transfer disk). |
| 2b Verify kernel TPM support (`README` line 130) | `cat /sys/class/tpm/tpm0/pcrs` | Fails on TPM 2.0 (`No such file or directory`): TPM 2.0 kernels expose `pcr-sha256/` instead of `pcrs`, and `tpm2_pcrread sha256:0,13,17,18,19` works. |
| 2c Initialize TPM | `anti-evil-maid-tpm-setup -z` | Succeeded (rc 0): took TPM 2.0 ownership, created persistent SRK `0x81000001`, provisioned TPM ID NVRAM (`7650cfdd5bcc4c13cce156a56147594764f43e46`), created freshness NVRAM `0x454d`. |
| 3a SINIT module | Download Intel SINIT `.BIN` into `/boot` | **Stopped / needs hardware**: nested KVM VM has no Intel TXT / SMX (`grep -cw smx /proc/cpuinfo` = 0); no SINIT module applies. |
| 3b Install AEM | `anti-evil-maid-install /dev/sda2` (internal `/boot`; note `README` recommends an SRK password for internal disk) | Succeeded (rc 0): labeled `/dev/sda2` `aem`, assigned freshness slot 0, synced `/boot/aem/tpms`, generated `/boot/grub2/grub.cfg` with `AEM Qubes, with Xen hypervisor` (`multiboot /tboot.gz`, `aem.uuid=...`, `rd.luks.key=/tmp/aem-keyfile`). |
| 3c Secret text | Write `/var/lib/anti-evil-maid/aem/secret.txt` | Created 29-byte secret. |
| 4 Reboot into `AEM Qubes` (`tboot`) | Measured launch via `tboot` + SINIT | `tboot 1.11.2` ran, logged `TBOOT: ERR: CPU does not support SMX` and `TBOOT: no SINIT AC module found` / `SINIT ACM not provided.`, and fell back to launching Xen 4.19.6 + dom0 unmeasured. |
| 4 (initrd) `anti-evil-maid-unseal` | Mount AEM device, extend PCR 13, unseal freshness token | Mounted `/dev/sda2`, identified TPM 2.0, extended PCR 13 with LUKS header hash (`be09b515...` -> PCR 13 `0x9D7A8D5C...`), logged expected first-boot unseal failure (`cat: /var/lib/tpm/aem/key.pcrs: No such file or directory`), fell back to normal LUKS passphrase prompt. |
| 4 (dom0 boot) `anti-evil-maid-seal.service` | Seal secrets to PCRs 13, 17, 18, 19 | Exited status 1 (`FAILURE`) with **no error reason in `journalctl`** because `plymouth --ping` was active and `message()` routed `PCR sanity check failed!` to `plymouth message` instead of stderr. |
| 4 (manual) `anti-evil-maid-seal aem` | Check why sealing failed | **Hard stop (correct fail-closed behavior)**: `anti-evil-maid-seal: PCR sanity check failed! Bad PCRs: 17, 18, 19 (all 0xFF...FF)`. `txt-stat` confirmed `senter_done: FALSE`. |

Evidence: `work/evid/dom0-logs/aem-01-install.txt`, `aem-02-setup.txt`, `aem-03-boot1.txt`, `aem-04-seal.txt`, `work/evid/aem/serial-clean.log`, and screenshots `work/evid/aem/000-aem-luks-prompt.png`, `001-aem-boot1-screen.png`, `002-aem-dom0-after-seal.png`.
DRTM measured launch stays **needs hardware** (Intel TXT / SMX CPU + matching SINIT ACM).
