# Anti Evil Maid sealed to the firmware PCRs, on coreboot with SeaBIOS

Qubes OS Anti Evil Maid seals its secrets to PCRs 13, 17, 18 and 19 by default, and PCRs 17 to 19 need an Intel TXT measured launch. In a virtual machine without TXT, that default setup refused to seal, as it should. The first run then booted 14 firmware variants with a seal list Qubes OS doesn't ship: PCRs 0 to 7 and 13. In that setup Anti Evil Maid caught a changed romstage, a missing option ROM and a recovery boot. It didn't catch an added SeaBIOS payload, or a changed bootblock when CBFS verification is on.

The verification didn't repeat these boots. The [audit notes](../../docs/audits/exp-u64-2026-12-15.md) list all findings.

## Setup

| Item | Version |
|---|---|
| Qubes OS | 4.3.2 with `xen-hypervisor` 4.19.6-7.fc41 and dom0 kernel 6.18.64-1.qubes.fc41 ([aem-00-dom0-setup.txt](logs/aem/aem-00-dom0-setup.txt)) |
| Anti Evil Maid | `anti-evil-maid` 4.2.1-1.fc41 and `tboot` 1.11.2-7.fc41, installed from signed RPMs |
| Virtual machine | QEMU with KVM on the q35 board, swtpm, an emulated `e1000e` network card; the command lines are in [aem-matrix-bcd.log](logs/aem/aem-matrix-bcd.log) |
| Host | QEMU 8.2.2 and swtpm 0.7.3 as the first run recorded them, KSM on in the host kernel |

| Series | Firmware |
|---|---|
| A | coreboot `f7f284cf` with measured boot, and SeaBIOS 1.17.0 (`b52ca86e`) |
| B | A with verified boot (two RW slots) and CBFS verification |
| C | B with a test change that makes coreboot measure the bootblock under CBFS verification |
| D | A with a prototype SeaBIOS change that measures the payload into PCR 4 |

KSM merges identical pages and can affect timing and memory use, but not PCR values.

## The default setup refuses to seal without TXT

tboot printed `TBOOT: ERR: CPU does not support SMX` in each of the nine serial logs, for example in [AEM-A1-stock.serial.log](logs/serial/AEM-A1-stock.serial.log), and fell back to a normal boot. With the default seal list, `anti-evil-maid-seal` then refused ([aem-01-seal-cbA-dom0.txt](logs/aem/aem-01-seal-cbA-dom0.txt)):

```text
anti-evil-maid-seal: PCR sanity check failed!
anti-evil-maid-seal: Bad PCRs:
    17: 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF
    18: 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF
    19: 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF
anti-evil-maid-seal: See /usr/share/doc/anti-evil-maid/README for details.
STOCK_DRTM_SEAL_RC=1
```

That matches the [Anti Evil Maid README](https://github.com/QubesOS/qubes-antievilmaid/blob/c085d776c499618cffbb4de062a43c39dd85920d/README#L299-L304): "If the measured launch fails for any reason, tboot will fall back to a normal boot and AEM will not function." The default seal list is in [`/etc/anti-evil-maid.conf`](https://github.com/QubesOS/qubes-antievilmaid/blob/c085d776c499618cffbb4de062a43c39dd85920d/etc/anti-evil-maid.conf#L16).

## Sealed to the firmware PCRs

With `SEAL` set to PCRs 0 to 7 and 13, the seal worked, for example `anti-evil-maid-seal: Sealed /var/lib/anti-evil-maid/aem/secret.txt using --pcr 0 --pcr 1 --pcr 2 --pcr 3 --pcr 4 --pcr 5 --pcr 6 --pcr 7 --pcr 13`. Each series was sealed on its own unmodified boot ([aem-01-seal-cbA-dom0.txt](logs/aem/aem-01-seal-cbA-dom0.txt), [seal-cbB-dom0.txt](logs/aem/seal-cbB-dom0.txt), [seal-cbFix-dom0.txt](logs/aem/seal-cbFix-dom0.txt), [seal-sbFix-dom0.txt](logs/aem/seal-sbFix-dom0.txt)). Each boot used the sealed Qubes OS system. Its record contains the PCRs and the `anti-evil-maid-unseal` journal.

| Boot | Firmware change | PCRs that differ from the series baseline | Unsealing the freshness token |
|---|---|---|---|
| A1 | none | baseline | worked |
| A2 | option ROM of the network card removed | 2 | failed |
| A3 | romstage changed | 2 | failed |
| A4 | data files `revision` and `bootorder` changed | none | worked |
| A5 | SeaBIOS payload and a `bootorder` file added | none | worked, and the payload ran |
| B1 | none | baseline | worked |
| B2 | bootblock changed | none | worked, and the changed bootblock ran |
| B3 | RW slot A corrupted, so the identical slot B booted | none | worked |
| B4 | both RW slots corrupted, so the firmware booted in recovery mode | 1 | failed |
| B5 | SeaBIOS payload and a `bootorder` file added | none | worked, and the payload ran |
| C1 | none | baseline | worked |
| C2 | bootblock changed as in B2 | 2 | failed |
| D1 | none | baseline | worked |
| D2 | SeaBIOS payload added as in A5 | 4 | failed |

The table covers only the sealed PCRs, 0 to 7 and 13. In series B, cbfstool probably also rewrote the bootblock when it added the payload, as it did in the second run of the audit. The coreboot bug then kept that change out of PCR 2. "Worked" means the journal says `Freshness token unsealed.` and `Freshness token valid, continuing.` Then it says `Unsealing text secret...` with no error. "Failed" means it says `Freshness token unsealing failed!` after a TPM policy check error. The records are `logs/aem/AEM-<boot>-dom0.txt`. Nine boots have [serial logs](logs/serial/AEM-A5-img-probe-chain.serial.log). A5, B5 and D2 show the payload line. B2 and C2 show the changed bootblock banner.

<details><summary>Journal of boot A5</summary>

From [AEM-A5-img-probe-chain-dom0.txt](logs/aem/AEM-A5-img-probe-chain-dom0.txt):

```text
Dec 15 04:45:40 dom0 anti-evil-maid-unseal[532]: anti-evil-maid-unseal: Unsealing freshness token...
Dec 15 04:45:40 dom0 anti-evil-maid-unseal[532]: anti-evil-maid-unseal: Freshness token unsealed.
Dec 15 04:45:40 dom0 anti-evil-maid-unseal[532]: anti-evil-maid-unseal: Freshness token valid, continuing.
Dec 15 04:45:40 dom0 anti-evil-maid-unseal[532]: anti-evil-maid-unseal: Unsealing text secret...
```

The serial log of the same boot has the line `[U64] UNMEASURED_CBFS_PAYLOAD_EXECUTED_BEFORE_OS` before GRUB starts.

</details>

<details><summary>Journal of boot D2</summary>

From [AEM-D2-sbfix-imgprobe-dom0.txt](logs/aem/AEM-D2-sbfix-imgprobe-dom0.txt):

```text
Dec 15 06:07:36 dom0 anti-evil-maid-unseal[529]: anti-evil-maid-unseal: Unsealing freshness token...
Dec 15 06:07:36 dom0 anti-evil-maid-unseal[623]: WARNING:esys:src/tss2-esys/api/Esys_Unseal.c:295:Esys_Unseal_Finish() Received TPM Error
Dec 15 06:07:36 dom0 anti-evil-maid-unseal[623]: ERROR:esys:src/tss2-esys/api/Esys_Unseal.c:98:Esys_Unseal() Esys Finish ErrorCode (0x0000099d)
Dec 15 06:07:36 dom0 anti-evil-maid-unseal[623]: ERROR: Esys_Unseal(0x99D) - tpm:session(1):a policy check failed
Dec 15 06:07:36 dom0 anti-evil-maid-unseal[623]: ERROR: Unable to run tpm2_unseal
[...]
Dec 15 06:07:36 dom0 anti-evil-maid-unseal[529]: anti-evil-maid-unseal: Freshness token unsealing failed!
```

</details>

## What this means

Users who seal to firmware PCRs on coreboot with SeaBIOS won't detect an added flash payload (see the [SeaBIOS advisory](../../advisories/04-community-projects/05-LOW-seabios-cbfs-payloads-run-unmeasured.md)). A changed bootblock also goes unnoticed when CBFS verification is on, the [coreboot bug](../coreboot__coreboot__crtm-skips-bootblock-with-cbfs-verification/README.md). That one is not a security issue, because CBFS verification assumes a bootblock that can't change.

The direct unseal check failed on every boot with `tpmzsrk: command not found`, a harness error unrelated to Anti Evil Maid.

## Not tested

- Real hardware with TXT, and a seal list that mixes firmware PCRs with PCRs 17 to 19.
- Whether the text secret appeared on screen. Only the journal was recorded.
- Reboots after a failed unseal, and the other secret types of Anti Evil Maid.

## Files

- [logs/aem/](logs/aem/aem-00-dom0-setup.txt): the dom0 setup, the seal records and one record per boot, with the PCRs and the journal.
- [logs/aem-matrix-summary.json](logs/aem-matrix-summary.json): the harness summary of the 14 boots.
- [logs/serial/](logs/serial/AEM-A1-stock.serial.log): serial logs of nine boots.
- [scripts/aem_driver.py](scripts/aem_driver.py), [scripts/aem_vm.sh](scripts/aem_vm.sh): the harness that started each boot and read the records from dom0.

Internal paths in one log and in the two scripts were replaced with `/lab`. Nothing else was changed.

Models used: finding, runs and harness by Gemini 4 Neon, review of the records and text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
