# FINDINGS-EXP-U64: tracker pages for the coreboot, SeaBIOS and Dasharo measured boot audit

All results of the audit EXP-U64 (finder EXP-U64, verifier EXP-U64-ver) are written up as tracker pages in `docs.patch`: one advisory for the one security finding, one audit notes page for everything else, and five proof folders with the raw logs and scripts. Base: tracker `538c83c044c5158cf0adcac72f94a49eb42a9aa5` (`BASE.txt`); 179 new files (`FILES.txt`), nothing existing changed. The publisher applies `docs.patch` through the tracker gate.

## Findings, pages and verdicts

| Finding | Verdict (the verifier wins where it differs) | Tag | Page | Sources |
|---|---|---|---|---|
| F02 SeaBIOS `cbfs_run_payload()` runs `img/` payloads without TPM measurement | confirmed by both runs; priority lowered mid to low by the verifier | `sec:low` | `advisories/04-community-projects/05-LOW-seabios-cbfs-payloads-run-unmeasured.md`, `proofs/seabios__seabios__cbfs-payload-unmeasured/` | EXP-U64-ver `logs/runs/{A,A-probe,A-rsmod,B-probe,C-probe}`, `compare.txt`, `variants.log`, `evlog-A-B.txt`; EXP-U64 `finding-02/poc/*` |
| F01 coreboot `tspi_init_crtm()` skips bootblock and romstage with CBFS verification | confirmed; downgraded `sec:mid` to `bug:mid` (design assumes a fixed bootblock) | `bug:mid` | `proofs/coreboot__coreboot__crtm-skips-bootblock-with-cbfs-verification/`, audit notes | EXP-U64-ver `logs/runs/{B,B-bbmod,C,C-bbmod}`, `D2-design-and-source.txt`, `C-crtm-applied.diff`; EXP-U64 `finding-01/poc/*`, `logs/dasharo-vboot-*` |
| F03a Dasharo edk2 doesn't measure the Setup admin password | observed; refuted as security by the verifier | no tag | `proofs/Dasharo__edk2__dasharo-variables-measurement/` | EXP-U64 `finding-03/poc/d30-*`; upstream sources at `32ed9700` and edk2 `245e81ea` |
| F03b Dasharo edk2 `MeasureVariable()` hashes value bytes only | confirmed in the source; `bug:mid` to `bug:low` | `bug:low` | same | `DasharoVariablesLib.c:477-484` at `32ed9700` |
| F03c Dasharo edk2 `CHAR16 SortBuf` for 8-byte elements | confirmed with ASan/UBSan harness; `bug:mid` to `bug:low` | `bug:low` | same | EXP-U64-ver `logs/f03c-sanitizer.txt`, `scripts/sortbuf.c`; EXP-U64 `Tcg2Dxe-MeasureVariables-disasm.txt` |
| Dasharo #1075 (unsigned capsule driver runs) | reproduced on v0.2.1-rc1, not on v0.3.0-rc2 | known upstream | `proofs/Dasharo__coreboot__q35-measured-boot-and-update-checks/` | EXP-U64 `logs/d21-U2*`, `d21-sb-on-u2`, `d30-U3` |
| Dasharo #1354 (SHA-384 PCR 2 replay) | reproduced on v0.2.1-rc1, not on v0.3.0-rc2 | known upstream | same | EXP-U64 `logs/d21-D1b`, `d30-D1d` |
| SeaBIOS event log lacks coreboot events | observed in both runs; open SeaBIOS change 96058 | known upstream | SeaBIOS proof, audit notes | `evlog-A-B.txt` |
| Anti Evil Maid with firmware PCRs, 14 boots; default DRTM refuses without TXT | first run only, records checked | clean (default), tested claim | `proofs/QubesOS__qubes-antievilmaid__srtm-seal-firmware-changes/` | EXP-U64 `logs/aem/*`, `finding-0{1,2}/poc/AEM-*` |
| Clean checks (coreboot, vboot slots, Dasharo Setup, FUM, capsules, DTS, AEM default) | checked and found clean | - | audit notes, proofs above | as listed on the audit page |

Audit notes page: `docs/audits/exp-u64-2026-12-15.md`.

## Claims of the lanes that the pages correct or leave out

- The verifier's ratings replace the finder's (F01, F02, F03a, F03b, F03c), and the audit page says so.
- Left out because no raw log shows them: the 738-byte SMMSTORE write (F03a), the event-log check of the F03b digests, a fourth adversarial DTS input (the log has three plus the valid file), and "secret shown" for AEM (the records show the freshness token unsealed and valid).
- Corrected: the Dasharo vboot logs end at the payload handoff with coreboot's measurement log (bootblock digest `df560476` vs `95cb522c`), not "in ramstage"; D7 moved PCRs 2, 4, 7 and 10, not only 7.
- Kept from the earlier F02 council rounds: attacker restriction stated as "must leave the bootblock unchanged"; C-probe moved PCR 2 through the rewritten bootblock, not by measuring the payload; quotes are consecutive log lines; PCR 10 via IMA marked as probable.

## Submission state and duplicates

No item of this audit was sent upstream. The verifier's SeaBIOS mail (`JUDGE-QUEUE/items/EXP-U64-ver-seabios-cbfs-payload-mail.json`) is held; its writer lanes EXP-U64-F02-WRITER and -A2 are blocked. The new proof folder `proofs/seabios__seabios__cbfs-payload-unmeasured/` is the one a later mail should link (PROOF_URL); the writer lane's staged `proof-for-publish/seabios__cbfs-payload-unmeasured/` should not be published as a second copy. `docs/submissions.md`, the JUDGE-QUEUE and the GitHub snapshot (taken 01:58Z) have no coreboot, SeaBIOS or Dasharo item; the snapshot's Anti Evil Maid items (qubes-antievilmaid#49, #50, qubes-issues#11382) and the tracker's proof folders for them (`QubesOS__qubes-antievilmaid__49`, `__grub-version-sort`) are about other bugs, so none of them was reused or edited. Upstream state checked on 16 Dec: SeaBIOS master `28aa4634`, change 96058 open, coreboot main `3123d7cd` still has the lookup at `crtm.c:87`, Dasharo edk2 `dasharo` `32ed9700` still has `CHAR16 SortBuf;` at line 563.

## Checks

- Scrub: `build_proofs.py` copied 172 raw files byte for byte except for host names (now `build-host`, `kvm-host`, `lab-host`), internal paths (now `/lab`, `/work`) and the verifier's lane name (now `audit-verify`). Each proof README says exactly what was replaced in its folder; the Dasharo checks folder needed no replacement. A grep for lab host names, instance IDs, IP addresses, `/srv/` paths, lane names, e-mail addresses of our accounts and key or token patterns finds nothing in the proof folders. Guest kernel strings such as `7.0.0-1021-aws` and upstream authors' addresses in kernel and commit logs were left as they are.
- `render_md.py --check`: 0 errors, 0 warnings on all seven pages; desktop and phone screenshots looked at.
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures, 0 warnings on all seven final pages, so no WARN is left to answer. The first pass had a KSM FAIL on six pages (fixed by saying what KSM can and can't change) and 11 WARNs (W11 identifier density, S6 long sentences, S11 parentheticals, two leads naming code), all fixed in the text; the cut text of round 2 brought back five WARNs, fixed the same way.
- `git apply --check docs.patch` succeeds at the base `538c83c0` and at the tracker head of 16 Dec, `3a02e26b`. None of the 179 paths exists there, and advisory number 05 in `04-community-projects` is still free. The serial logs keep their CR line ends and escape codes byte for byte, so apply the patch without `--whitespace=fix` (`--whitespace=error-all` refuses it for that reason).

## Council

Plan in `PLAN.md`; three prose rounds with `council.py --kind prose --repo faycalbaklouti/qubes-os-security-lab --author anthropic/claude-opus-5-5` on the Markdown part of the patch, with `FACTS.md` as the fact sheet. Each round used GPT 6.3 Astra for the cut pass and the reader test, and none needed a fallback critic. Records: lab host `COUNCIL/FINDINGS-EXP-U64/round-{1,2,3}/` (SUMMARY.md, RESPONSES.md, inputs, cut texts).

| Round | Result | Cuts | What changed after it |
|---|---|---|---|
| 1 | clean | 53 applied | repaired cuts that lost a claim or put code in a lead; fixed the reader's five questions (affected-check wording, vendor payloads, PCR 1 coverage, the Secure Boot state, payloads under CBFS verification) |
| 2 | clean | 45 of 46 applied | reverted three cuts that changed a claim; corrected my own wrong sentence on PCR 1 coverage; made the advisory checklist require a protected bootblock; rewrote the scrub notes per folder (the old ones overstated what was replaced) |
| 3, last | clean | 18 of 30 accepted | 12 rejected with reasons in `round-3/RESPONSES.md`; nothing new written, so every final sentence is in round 3's input or is one of its cuts |

Every point of the reader's answers 5 and 6 has its outcome in that round's RESPONSES.md. The sentences the reader skimmed were kept where they carry a required fact: versions, the KSM state, the scrub note, the verifier-wins statement and the audit-notes link.

## Models per step

| Step | Model | Source |
|---|---|---|
| Finding, first run (builds, QEMU/swtpm boots, Dasharo runs, AEM matrix), harnesses | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`), 0 refusal fallbacks | EXP-U64 `SUMMARY.md` |
| Verification (second run, sanitizer harness, verdicts) | Claude Opus 5.5 (`anthropic` and `ai-gateway-anthropic` routes) | EXP-U64-ver `SUMMARY.md`, `logs/M1-model-mix.txt` |
| This lane: source review against the raw logs, proof folder assembly, all page texts, fact sheet, council responses | Claude Opus 5.5 (PI_MODEL; the writer gate replaced Fable 5.2, `family.note`): the first 150 assistant turns, through council round 3 and the final checks, on `anthropic/claude-opus-5-5`; the final record updates and the delivery on `ai-gateway-anthropic/claude-opus-5-5`, the same model on another route, after a provider error moved the session. No refusal. | this session's transcript |
| Text review: cut passes and reader tests of council rounds 1 to 3 | GPT 6.3 Astra (`openai/gpt-6.3-astra`) | `COUNCIL/FINDINGS-EXP-U64/round-*/SUMMARY.md` |
| Attempt 1 of this lane (reads only, ended after 20 provider errors, wrote nothing) | Claude Opus 5.5 | `attempt-1/out.jsonl` |
