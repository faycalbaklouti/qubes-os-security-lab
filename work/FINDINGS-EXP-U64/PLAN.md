# FINDINGS-EXP-U64 plan: tracker pages for the coreboot, SeaBIOS and Dasharo audit

Problem: the audit of coreboot, SeaBIOS and Dasharo measured boot (finder run and verification run, 15 Dec 2026) has no page in the tracker. One security finding (SeaBIOS, `sec:low`) is unsent; the others are bugs, a refuted claim, duplicates and clean checks.

## What a reader needs first

A Qubes user with a coreboot or Dasharo laptop wants to know: does any of this touch my Anti Evil Maid setup, and what should I check. A firmware developer wants the exact code path and the runs that show it.

## Options

1. One page per finding (advisory for each). Rejected: only F02 is a security issue; the tracker rules put bugs and refuted claims on the audit notes page.
2. One advisory (F02, 04-community-projects) + one audit notes page + one proof folder per finding or tested claim. Chosen: matches AGENTS.md section 4, the brief, and the exp-u59/exp-u43 pages that maintainers and the docs lanes already link.
3. One shared runs folder that every page links. Rejected: the coreboot evidence would sit under a SeaBIOS name or the reverse; per-finding folders let each README stand alone, with cross-links for the shared vboot baselines.

## Pages and folders

- `advisories/04-community-projects/05-LOW-seabios-cbfs-payloads-run-unmeasured.md` (F02): four grounds first, impact, affected setups (coreboot + SeaBIOS with measured boot, no CBFS verification; Qubes default AEM not affected), self-check, workaround, verify, fix state (not reported yet, SeaBIOS master unchanged).
- `docs/audits/exp-u64-2026-12-15.md`: findings table with verdict, tag and record; why only one security item; corrections the verification made; Qubes AEM results; checked clean; not covered; versions with KSM state.
- Proof folders: `seabios__seabios__cbfs-payload-unmeasured`, `coreboot__coreboot__crtm-skips-bootblock-with-cbfs-verification`, `Dasharo__edk2__dasharo-variables-measurement`, `QubesOS__qubes-antievilmaid__srtm-seal-firmware-changes`, `Dasharo__coreboot__q35-measured-boot-and-update-checks`.

## Rules that decide the wording (from the earlier F02 council rounds)

- Attacker restriction stated as such ("must leave the bootblock unchanged"), never as hardware we tested.
- AEM: only what the dom0 records show (freshness token unsealed and valid, or unsealing failed on a policy check); no "secret shown".
- CBFS verification: only the tested builds; in C-probe PCR 2 moved because cbfstool changed the bootblock anchor, not because the payload was measured.
- Quotes from logs exact, omissions marked `[...]`; PCR 10 via IMA marked as an inference.
- Facts without a raw log in the folders are dropped or attributed (738-byte flash write, Dasharo PCR comparison, fourth DTS case, F03b event-log check).
- No payload recipe beyond the verifier's published scripts; the finder's prototype fixes and capsule test driver stay in the audit records.

## Council

Per the brief: prose rounds on the combined `docs.patch` with `council.py --kind prose`, author `anthropic/claude-opus-5-5` (the writer gate replaced Fable 5.2), until `RESULT: clean`, at most three rounds.
