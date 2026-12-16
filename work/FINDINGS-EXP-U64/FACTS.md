# Fact sheet for the EXP-U64 tracker pages (checked against the raw logs on 16 Dec 2026)

Pages: one advisory (SeaBIOS, sec:low), one audit notes page, five proof READMEs. The pages are tracker documents for readers of our public audit repository (Qubes users, firmware developers), not change descriptions.

## SeaBIOS (advisory 05-LOW, proof seabios__seabios__cbfs-payload-unmeasured)
- Security grounds: attacker who can write the flash but must leave the bootblock unchanged; boundary: measured boot; precondition: coreboot with TPM measured boot, no CBFS verification, bootblock kept from changing; shown: in QEMU 8.2.2 + KVM + swtpm 0.7.3, payload img/u64ver ran (serial lines 1110-1117), no PCR of 0-23 differs from stock (compare.txt A vs A-probe), measured files identical (variants.log), 17 identical SeaBIOS events (evlog-A-B.txt). Control A-rsmod moved PCRs 2 and 10.
- Code: cbfs_payload_setup() coreboot.c:554-568 lists img/ files as boot entries; cbfs_run_payload() coreboot.c:503-524 loads and calls without measuring; measured: boot sectors boot.c:910, CD-ROM first 512 bytes boot.c:936, option ROMs optionroms.c:138 (SeaBIOS master 28aa4634, unchanged on 16 Dec).
- CBFS verification runs B-probe, C-probe: cbfstool rewrote the bootblock (6dbc3312 to 96dc6a9c, 6566d6db to 78caf7be); B-probe no PCR change (coreboot bug), C-probe PCRs 2 and 10 (bootblock changed), PCR 4 same (payload still unmeasured).
- First run (Gemini): coreboot f7f284cf, SeaBIOS 1.17.0 b52ca86e, QEMU 9.1.3 TCG, swtpm 0.9.0: cb-A5 vs cb-A1 none, cb-B5 vs cb-B1 none; prototype SeaBIOS change: PCRs 4 and 10 moved (sb-arm2), none after revert (sb-arm3); cb-A2 and cb-A3 moved PCRs 2 and 10; cb-A4 none.
- Rating low (verifier): narrow combination, writable bootblock gives nothing new, default AEM doesn't use PCRs 0-7.
- Fix state: no report sent; SeaBIOS change 96058 (event log) open, doesn't measure payloads.
- HVM qubes run SeaBIOS under QEMU, not as a coreboot payload.

## coreboot (proof coreboot__coreboot__crtm-skips-bootblock-with-cbfs-verification), bug:mid, tracker only
- B/serial.log lines 1441-1444: 'bootblock' does not have a file hash!, Couldn't measure bootblock into CRTM!, Initializing CRTM failed!, failed to measure 'fallback/romstage'. Later stages measured (postcar 1474, ramstage 1593, payload 2003).
- B vs B-bbmod (Bootblock banner byte) no PCR differs; C (test change) vs C-bbmod PCRs 2 and 10.
- Not security: Kconfig help quote; CL 89691 quote; Dasharo skip cbfs.c:549-554, Dasharo bootblock digest df560476 vs 95cb522c.
- main 3123d7cd still has the lookup at crtm.c line 87 (16 Dec).

## Dasharo edk2 (proof Dasharo__edk2__dasharo-variables-measurement)
- F03a refuted as security: D6 admin password: no PCR differs; D2-D4 moved 1 and 10, D5 1, 2, 10, D7 2, 4, 7, 10; F2 prompt "Please input admin password"; upstream edk2 Tcg2Dxe 245e81ea has no password reference.
- F03b bug:low source only (lines 477-484).
- F03c bug:low: SortBuf line 563, QuickSort 641-647, ASan stack-buffer-overflow; fixed declaration sorts 7 names, exit 0; exit 141 is SIGPIPE.

## Anti Evil Maid (proof QubesOS__qubes-antievilmaid__srtm-seal-firmware-changes), first run only
- Default SEAL 13,17,18,19 refused without TXT (PCR sanity check failed, PCRs 17-19 0xFF); tboot SMX error in all nine serial logs.
- SRTM seal 0-7,13: freshness token worked for A1, A4, A5, B1, B2, B3, B5, C1, D1; failed for A2 (PCR 2), A3 (2), B4 (1), C2 (2), D2 (4).
- The direct unseal check of the harness failed everywhere with "tpmzsrk: command not found" (harness error).

## Dasharo checks (proof Dasharo__coreboot__q35-measured-boot-and-update-checks), first run only
- #1075 reproduced on v0.2.1-rc1 (driver marker lines 1014-1020 in d21-sb-on-u2, SecureBoot 1 before and after, PCR 7 same), rejected on v0.3.0-rc2 (FMP validation failed).
- #1354: SHA-384 PCR 2 E1D2CD01... reported as not matching; replay output not in the logs.
- FUM request: warning and key prompt, normal boot without a key (line 2592). U1, U4 rejected with status 0x8000000000000006. DTS: 3 bad inputs rejected, signed file accepted.

## Corrections the pages make to the first run
- Ratings: coreboot sec:mid to bug:mid, SeaBIOS mid to low, password sec:low refuted, F03b and F03c bug:mid to bug:low.
- Not repeated (no log output): 738-byte flash write, event-log check for F03b, fourth DTS input, "secret shown".

## Facts each page must keep (tracker rules and the brief)
- The versions and commits audited, on every page.
- The KSM state where the test ran, with why it doesn't change PCR values (AGENTS.md: every proof states it).
- Where the second run corrected the first, that the second run stands (brief).
- The exact scrub note of each proof folder: SeaBIOS: host names, internal paths, a run name in logs and scripts; coreboot: one host name and one run name in two files; Dasharo edk2: paths and one host name; Anti Evil Maid: paths in one log and two scripts; Dasharo checks: nothing replaced.
- The link from each proof page to the audit notes page.
- The advisory checklist item about a protected bootblock, and the four security grounds in its first paragraph.
- The update-mode warning counts down from 30 seconds (log lines 955 to 1671); the quoted frame says 3 seconds.

## Environment and models
- KSM on at every host (stated on each proof; it doesn't change PCR values).
- Finder Gemini 4 Neon (finding, first run, harnesses); verifier Claude Opus 5.5 (second run, sanitizer harness); text Claude Opus 5.5.
