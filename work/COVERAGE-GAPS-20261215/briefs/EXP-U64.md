# EXP-U64: coreboot and Dasharo on an emulated q35 board with swtpm: measured boot, verified boot, setup options and updates

| Field | Value |
|---|---|
| Rank | 10 |
| Coverage table rows | 58, with 56 and 57 |
| Finder model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Verifier model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Hosts | aws3 or aws4 (QEMU q35 with KVM and swtpm; capacity check first), aws2 for builds in containers, the R4.3.2 base image `base-20261212.qcow2` overlay for the AEM step |
| Effort | 8 to 10 hours |
| Depends on | nothing |
| Can run in parallel with | EXP-U55, EXP-U56, EXP-U57, EXP-U58, EXP-U59 |

## Why it matters

Users who want boot integrity on Qubes rely on firmware that measures what it runs: Heads (on coreboot) or Anti Evil Maid on top of the firmware's measurements. Dasharo is coreboot with a UEFI payload; it ships on laptops certified for Qubes (NovaCustom) and on other boards Qubes users buy. If the firmware runs code it doesn't measure, or a setup change doesn't change a PCR, an evil maid's firmware change goes unnoticed by AEM.

The audit has a scoped source review of Dasharo's measured boot, TPM, vboot and lockdown paths (sub-f3, 11 Dec: no bug, one hardening note), and coreboot 26.09 ran only as the base of the Heads ROM in EXP-U48. coreboot's and Dasharo's own measurements, verified-boot fallback, setup options and update path never ran. Both build for QEMU's q35 board and swtpm emulates the TPM, so most of this needs no physical board.

The attacker is someone with brief physical access (an evil maid) who can rewrite the flash or change setup options, or the publisher of a forged firmware update. The boundary is firmware to the measurements that AEM and Heads trust.

## Already covered (read first, don't repeat)

- `runs/master-completion-20261211/sub-f3-dasharo-trenchboot-trousers/REPORT.md` and `sub-vf3-adversarial-dasharo-trenchboot-trousers/REPORT.md`: Dasharo coreboot `a57f984e` (`boot_device_security_lockdown()` logs a failed write protection and boots on), `dts-scripts` `3b6df51a` and `meta-dts` `70e691f1` clean, TrenchBoot and TrouSerS findings.
- `R/EXP-U48/` and `R/EXP-U48-ver/`: the Heads ROM `qemu-coreboot-fbwhiptail-tpm2` built in the CI container, swtpm 0.8.2, an installed R4.3.2 under Heads with nine tamper cases, and AEM on SeaBIOS with swtpm. Don't redo Heads.

## Scope

1. coreboot `main` (fetch): the `emulation/qemu-q35` board with TPM 2.0 measured boot and vboot, `src/security/tpm/`, `src/security/vboot/`, the CBFS measurement hooks and the TCG event log; the SeaBIOS payload (AEM needs legacy boot).
2. Dasharo: its QEMU Q35 variant (docs.dasharo.com); if that no longer builds, Dasharo's coreboot fork with its edk2 payload on coreboot's `qemu-q35` board. The "Dasharo Security Options" in setup (DMA protection, BIOS lock, network boot, USB boot, option ROM policy), the SMM variable store, and the update path (capsule update where the QEMU build supports it, and DTS).
3. AEM (`qubes-antievilmaid` `c085d776`) on an R4.3.2 disk booted by coreboot with SeaBIOS.

## Method

1. Build both firmware images in containers (coreboot's SDK image; Dasharo's documented build) and record the hashes.
2. Boot each under QEMU q35 with swtpm. Read the TCG event log from a booted Linux and replay it against the PCR values. List every stage and file that runs (bootblock, romstage, ramstage, payload, CBFS files, option ROMs such as an emulated NIC's iPXE ROM, microcode, setup variables) and whether it is measured.
3. Tamper matrix: change a CBFS file in the read-only part, in RW_A under vboot (expect fallback to RW_B or recovery), and each security option in setup. Record which PCR moves.
4. Qubes on top: the R4.3.2 disk with AEM installed, booted by coreboot and SeaBIOS; seal, then apply each firmware tamper and record whether AEM's unseal fails (the change is detected) or succeeds (missed).
5. Update path on QEMU where supported: an unsigned or forged image must be refused.
6. Write down what needs hardware and why: SPI flash write protection (PR registers, `BIOS_CNTL` locks, the WP pin) on a real chipset, Intel Boot Guard and CBnT, AMD PSB, the Intel ME state, pre-boot DMA protection with real VT-d and Thunderbolt, SMRR and real SMM lockdown, and a real TPM's behaviour.

## Expected proof

The event-log replay table, the tamper table, the AEM detection table, and three arms for any fix. A security finding needs a firmware change that AEM or Heads is meant to detect but doesn't, shown on code that Dasharo-certified boards run; state plainly what differs between QEMU and those boards.

## Recommended models

Finder Gemini 4 Neon, verifier Claude Opus 5.5. Opus built and ran the Heads and coreboot QEMU setup in EXP-U48, so as the verifier it can re-run the tamper matrix with its own tooling, while Gemini does the new firmware builds and tables.

## Standard lane rules

- Read the standing rules before starting: `/srv/lanes/AGENTS.md` and `/root/.omo/agent/AGENTS.md` (both in every lane's context on aws2), and the lane rules `/srv/lanes/rules/{BRIEF,EXP-RULES,PROOF-RULES,CLARITY-RULES,REVIEW-RULES}.md` on aws2 (copies under `R/` on aws, where R = `/srv/qubes-lab/runs/completion-20261212`).
- Defensive audit under the Qubes OS threat model only; no weaponized PoC. A security finding names a realistic attacker and what they control, the boundary crossed, the affected setup (default or opt-in) and a demonstrated confidentiality, integrity or isolation break. DoS-only results are non-security under our rules. Frame reliability, functional and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness with ASan or UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, the KSM state (`KSM on at L0` for nested labs, `KSM off` on perf2bm and perf3bm) and exact package versions or commit SHAs in every log. Anything a fix changes is shown in three arms: stock, fixed, reverted.
- Check for duplicates before writing anything up: `/srv/qubes-lab/tracker/docs/submissions.md`, the tracker's `advisories/`, `proofs/` and `docs/`, the JUDGE-QUEUE `items`, `claimed`, `done` and `held` dirs, `R/GITHUB-SNAPSHOT/INDEX.json`, and the upstream tracker (anonymous API, a few calls only). If ours or anyone's open item covers it, write `duplicate of <link>` in SUMMARY.md and stop that item.
- Non-security findings get tracker notes only (user decision, 14 Dec). Queue judge items only for verified security fixes and for replies we owe a maintainer. Every security item starts with its four grounds: who the attacker is and what they control, which boundary they cross, the precondition, and what was shown.
- Writing: load the skills qubes-code-quality, qubes-description-quality and clear-human-communication before the first read of a repository and before writing any note or proof README, and write `skills loaded: <names> <UTC time>` in the lane notes (again after any context compaction). Run `~/.omo/agent/skills/qubes-description-quality/tools/style-check` (`--kind issue` on proof READMEs and tracker notes, `--kind shape --git <checkout>` on any branch) and answer every WARN in SUMMARY.md.
- Models: a Gemini session may analyse, verify and write harnesses and internal notes, never submitted code or prose and never user-facing docs such as proof READMEs. Submitted patches are Claude Fable 5.2's (unavailable at the moment): leave a `PATCH-SPEC.md` for the writer and keep going; only write STATUS `blocked: needs a Fable/Opus writer: <what>` if the lane cannot finish without it. In SUMMARY.md, list each step with the model that did it, measured from your transcript, refusal-fallback turns included. A verifier counts as independent only if its family did none of the work it checks, by the transcripts.
- Never post, push, comment, mail, edit the tracker, start subagents or post on Matrix. Don't touch `amd2`, the instance `<aws-instance-id>` or `~/vultr`.
- Hosts: builds and source work on aws2; fuzzing campaigns and large builds on aws3 or aws4. Before booting a private nested lab or starting a CPU-heavy job there, run `ssh <host> sh /srv/e2e/scripts/lab-capacity.sh <GB>` and go ahead only on `CAPACITY OK` (on `CAPACITY WAIT`, try the other host, a standing lab, or bare metal when no network is needed; re-check every 10 minutes from a monitor). On shared hosts (perf2bm, perf3bm, the standing labs) use throwaway qubes named `e2e-exp-u64-*`, take `flock /root/e2e/LOCK` for any dom0 package or boot change, log it in `/root/e2e/SWAP.log` and leave `rpm -V` clean before releasing the lock; take `/root/e2e/LOCK.display` for tests on a bare-metal display. qrexec policy file names are lowercase. Never restart qubesd while another lane creates a qube. Remove every VM, qube, lab and scratch clone you created before you stop.
- Lane dir on aws: `R/EXP-U64/` with `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}` and, for anything to be published, `proof-for-publish/<owner__repo__topic>/` (its README written by a Claude model). Print `WORKING: EXP-U64 - <phase>` before long passes. Write the one-line `STATUS` (`done` or `blocked: <reason>`) last.
