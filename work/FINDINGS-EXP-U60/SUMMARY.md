# FINDINGS-EXP-U60: the eight Xen advisories of 15 December 2026 (EXP-U60) in the tracker

`docs.patch` (against tracker `65a78a1b0`, sha256 `fb2bc2893fae90f2586480330d8e3af4e1356a5a01e37c502417617b2f1b661e`, 426,090 bytes) publishes the results of the audit EXP-U60 and its re-check EXP-U60-ver. They cover whether Qubes OS R4.3.2 and R4.4 are affected by the Xen advisories XSA-533, 534 and 536 to 541 of 15 December 2026, and whether they are patched. It adds 45 files and changes no existing file. No index page is touched (`README.md`, `advisories/README.md`, the folder READMEs and `proofs/README.md` are unchanged); the documentation lanes add the links.

| File | What it is |
|---|---|
| `proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/README.md` | Proof record for all eight advisories: who each one affects on Qubes OS, the fix state for R4.3 and R4.4, setup with versions and KSM state, how to check, the source, binary and Qubes-default results, the re-check's corrections, the fix state on 16 December, and what was not tested |
| `.../logs/first-pass/` (8 files) | The finder's evidence files, scrubbed (`perf3bm-check.txt` renamed `bare-metal-check.txt`) |
| `.../logs/re-check/` (12 files) | The verifier's logs 01 to 12, scrubbed again from the originals (the verifier's staged `proof-for-publish` copy left out logs 03 and 04 and used other placeholders); its `01-fetch-xsa.txt` is left out, as it holds only a Python syntax error from a first attempt |
| `.../logs/fix-state-2026-12-16/` (8 files) | This lane's checks on 16 December, each with its script: the binary check of 4.19.6-7, 4.19.6-8 and 4.19.6-9, the fix state (repositories, branches, QSB-130 and QSB-131, xsa.json, Qubes XSA tracker), the pages' dom0 commands run read-only on the bare-metal host, and the pages' source and kernel checks run as written |
| `.../scripts/` (8 files) | The finder's `trees.sh` and `x3b.py`, and the verifier's six Python scripts, with work paths substituted |
| `proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/recheck-2026-12-15/` (2 files) | The R4.4 re-check, as a subfolder of the existing record of the R4.4 development gap (the parent README is not changed) |
| `proofs/QubesOS__qubes-linux-kernel__2026-12-15-xsa-544-547-reverts/` (2 files) | The check that the kernel reverts of 15 December drop no fix |
| `advisories/02-outside-threat-model-worth-fixing/80-HIGH-UPSTREAM-xen-xsa-537-iommu-flush-pci-qubes.md` | Security finding 1 (XSA-537) |
| `advisories/02-outside-threat-model-worth-fixing/81-HIGH-UPSTREAM-xen-xsa-538-amd-npt-gfn-truncation.md` | Security finding 2 (XSA-538) |
| `advisories/02-outside-threat-model-worth-fixing/82-LOW-OPTIN-UPSTREAM-xen-xsa-534-and-xsa-540-non-default-hosts.md` | Security finding 3 (XSA-534 and XSA-540) |
| `docs/audits/exp-u60-2026-12-15.md` | Audit notes: what was audited, how, all ten findings with verdict, kind and destination, related checks, a claim not relied on, what was found clean, what was not covered |

The full list is in FILES.txt.

## Apply notes

- The advisories take numbers 80, 81 and 82 in folder 02. The tracker's highest number at `65a78a1b0` is 78, and FINDINGS-EXP-U56 (done, not yet applied) claims 79. If another lane takes one of 80 to 82 first, renumber the file; the only links to them are in the proof README (`[adv537]`, `[adv538]`, `[adv534]`) and the audit notes (the same three names).
- `git apply --check docs.patch` succeeds on a clean checkout of `65a78a1b0` (tested on a scratch clone, see Checks). Git warns about trailing whitespace on 452 added lines. All of them are in verbatim logs (re-check logs 02, 03, 04, 05, 08, 09, 10 and 12, and `dom0-commands.log`), none in a page or script. They are byte-exact command output, so apply with `--whitespace=nowarn` rather than stripping them.
- The verifier's staged folder `R/EXP-U60-ver/proof-for-publish/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/` is superseded by the folder of the same name in this patch; don't publish both.

## Findings

Verdicts are the verifier's (EXP-U60-ver, `verdicts.json`). Where it corrected the finder (EXP-U60), the pages say so and the verifier's verdict stands. Where the verifier's own summary isn't supported by its logs, the pages say that too (rows 10 and 11).

| # | Finding | Verdict | Kind | Page | Source files (lab host `R/`) |
|---|---|---|---|---|---|
| 1 | The XSA-537 fix is missing from the R4.3 (4.19.6-5, 4.19.6-7) and R4.4 (4.22.0-1.18) Xen packages | confirmed, with the scope corrected (row 4) | `sec:high` | advisory 80; notes row 1; proof README | `EXP-U60/findings.json` EXP-U60-01, `finding-01/report.md`, `evidence/{xen-patchtest.json,yum-packages.txt,perf3bm-check.txt}`; `EXP-U60-ver/verdicts.json`, `logs/01,02,03,04,06,07,08,09,12` |
| 2 | The XSA-538 fix is missing from the same packages | confirmed | `sec:high` | advisory 81; notes row 2 | `EXP-U60-02`, `finding-02/report.md`; `EXP-U60-ver/logs/01,02,03,04,05,07,09,12` |
| 3 | The XSA-534 and XSA-540 fixes are missing; only very large Intel hosts (XSA-534) or a non-default boot option (XSA-540) are exposed | confirmed | `sec:low` | advisory 82; notes row 3 | `EXP-U60-03`, `finding-03/report.md`, `evidence/{xsa540-hunk-check.txt,perf3bm-check.txt}`; `EXP-U60-ver/logs/02,03,05,06,07,09,10,11,12` |
| 4 | Finder: XSA-537 reaches "any HVM or PVH qube with PCI devices" | corrected by the verifier: Qubes OS refuses PCI devices for PVH qubes, and the stub domain path `XEN_DMOP_relocate_memory` was missing | correction | notes row 4; proof README; advisory 80 | `EXP-U60-ver/verdicts.json` verdict_note, `logs/08,12` |
| 5 | Finder: `reproduced: true` for every finding | corrected by the verifier: only the missing fix was reproduced | correction | notes row 5; proof README | `EXP-U60-ver/SUMMARY.md` section 1, correction 3 |
| 6 | XSA-533, XSA-536, XSA-539 and XSA-541 don't apply to Qubes OS | confirmed | clean | notes; proof README | `EXP-U60/covered-clean.md`; `EXP-U60-ver/logs/02,04,06,07,08,12` |
| 7 | None of the eight fixes covers QubesOS/qubes-issues#11325 | confirmed | n/a | notes | `EXP-U60/evidence/xen-git-11325-check.txt`; `EXP-U60-ver/logs/02` (watched files), `12` |
| 8 | Dropping the XSA-544 and XSA-546 kernel patches in 7.3.9, 6.18.68 and 6.12.122 loses no fix | confirmed | clean | kernel record; notes | `EXP-U60/evidence/linux-739-xsa544-547.txt`; `EXP-U60-ver/logs/04,05,10` |
| 9 | R4.4 development Xen still lacks XSA-524, 525, 535 and 543 | known finding seen again (duplicate of EXP-U16-01) | `bug:low`, as before | R4.4 re-check; notes row 9 | `EXP-U60/evidence/u16-rdevel-recheck.txt`; `EXP-U60-ver/logs/05,07,09,10` |
| 10 | Verifier: all four older patch series apply in sequence on R4.4 | not supported by its own log 10 (XSA-524 and XSA-525 series fail at `iommu_init.c:80` and `spec_ctrl.c:2265`); the XSA-524 failure is expected because the current `xsa524.patch` already contains `xsa524-fix.patch` | correction | R4.4 re-check; notes row 10 | `EXP-U60-ver/SUMMARY.md` section 2.4 against `logs/10` lines 92 to 104 |
| 11 | Verifier: xen.git commit `1c07278d9083` doesn't cover #11325 | not checked in its logs (log 03 shows the commit only) | open | notes, "A claim this page doesn't rely on" | `EXP-U60-ver/SUMMARY.md` section 2.2, `logs/03` Q5 |

Not published from the lane notes: the finder's remark that R4.3 `current` still shipped 4.19.6-5 at 12:41 UTC. The `current` repository took 4.19.6-7 at 13:47 UTC the same day, and the pages give the state of 16 December instead.

## Decisions

- Advisory pages for advisories found by the Xen Project. The three security findings are Xen's own advisories. The audit's part was to check whether Qubes OS is affected and patched. The pages say so in their second paragraph, link QSB-130, and carry `UPSTREAM` in their file names, as the tracker's other upstream pages do (`26-HIGH-UPSTREAM-...`, `79-LOW-UPSTREAM-...`). They are in folder 02, not 01, because the audit didn't demonstrate the impact and the re-check ran on one model family. For the documentation lanes: in the README's ranked tables, these pages should appear as upstream advisories that Qubes OS covers with QSB-130, not as discoveries of this audit.
- Kinds stay as the verifier rated them (`sec:high`, `sec:high`, `sec:low`). QSB-130 later called the impact of XSA-538 on Qubes OS "not fully clear"; page 81 says so in its first paragraph and in its classification row. The R4.4 gap stays `bug:low`, as EXP-U16-ver and the exp-u34 audit page rated it.
- The fix state changed after the audit: Qubes OS published QSB-130 (XSA-537 and XSA-538, Xen 4.19.6-8) and QSB-131 (XSA-552, Xen 4.19.6-9) on 15 December. Every page gives the state checked on 16 December at 01:16 UTC.
- New evidence from this lane, all logged in `logs/fix-state-2026-12-16/`: the binary check shows that the verifier's discriminator separates fixed from unfixed builds (4.19.6-7: two `iommu_iotlb_flush` calls and no shift by `0x24`; 4.19.6-8 and 4.19.6-9: one `iommu_iotlb_flush_all` call and one shift). The dom0 commands of the advisory pages ran read-only on the bare-metal host (boot ID `7824a2b8`, KSM off, still 4.19.6-7). The two "How to check" procedures ran as written. Checked without a log, from public sources the pages link: the XSA-517 commit (fetched by hash from xen.git) adds the comment that the failing XSA-540 hunk changes; the current `xsa524.patch` contains the change of `xsa524-fix.patch`; qubes-issues#10478 has the quoted sentence; the reverted XSA-544 commits on all three kernel branches were authored by our account (qubes-linux-kernel#1426).
- The council ran on the prose part of docs.patch, the seven pages. The other 38 files are logs and scripts copied verbatim apart from the substitutions, so a cut pass on them would only have proposed cuts to evidence.

## Where things stand publicly

- Nothing was posted, mailed or queued by this lane or by EXP-U60 and EXP-U60-ver (0 judge-queue items).
- Qubes OS covers XSA-537 and XSA-538 with QSB-130 and XSA-552 with QSB-131. For R4.3, 4.19.6-8 and 4.19.6-9 are in security-testing and current-testing, and current has 4.19.6-7. R4.4 `main` and `rdevel` are unchanged.
- QubesOS/qubes-issues#11325 (ours) is open (snapshot of 16 December, 00:55 UTC).

## Duplicate check

- `docs/submissions.md` at `65a78a1b0` (list of 15 December, 20:54 UTC): no issue or PR for XSA-533 to 541 or for the R4.4 gap; qubes-linux-kernel#1426 (merged) is the source of the reverted XSA-544 patches.
- JUDGE-QUEUE items, claimed, done and held: no item for XSA-533 to 541 or for EXP-U60. The items that mention the related Xen reports (`XEN-11325-RFC`, `EXP-U55-ver-xen-msix-*`, `EXP-U19-ver-02-stime2tsc-*`, `XKe2e2-xen-01-vpic-*`) are other lanes' reports and aren't touched.
- Tracker at `65a78a1b0`: no page about these advisories. Existing pages only mention that release4.3 moved to 4.19.6-9 (exp-u57 audit, advisory 77). The R4.4 gap already had a proof folder, which this patch extends with a subfolder instead of a second folder.

## Checks

- `render_md.py --check`: 0 errors, 0 warnings on all seven pages. Fixed on the way: a 438-character table row and a 73-character unbreakable run in the proof README (reference links now), and a four-column summary table that scrolled sideways on a phone (now three columns). Looked at the proof README (desktop light top and middle, phone light table), advisory 80 (desktop dark) and the audit notes (phone light, middle and findings table). The notes page's five-column findings table scrolls sideways on a phone, as on the earlier audit pages.
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures on all seven pages. Fixed on the way: model-line placement and wording (every page), model names in the body of the notes page (8), "nested lab" (3), and long sentences, semicolons, parentheticals, identifier density, possessive chains and a code name in a lead. One WARN is left on five pages: S6 long sentence on the `Models used:` line. That line is the one-line model list that the checker itself requires, so it isn't split. The INFO notes (S3 passives, S2 subjects, W3, W7) were re-read.
- Leak grep over all 45 files (lab host names, IPv4 addresses, instance IDs, lane names, lab qube names, key and token patterns): nothing, apart from the notes page's file name, which the brief gives, and "judged" matching "judge".
- Every line link in the proof README was checked by a script against the cited log lines; the links on the other pages were checked by hand.
- Facts against the raw logs: the first-pass and re-check logs, the advisory texts (sha256 equal to the verifier's), QSB-130 and QSB-131, and the 16 December logs.
- `git apply --check --whitespace=nowarn docs.patch` on a scratch clone of `65a78a1b0`: OK. After `git apply`, all 45 files are byte-identical to the ones this lane wrote (`cmp`).

## Council (`COUNCIL/FINDINGS-EXP-U60/`)

FACTS.md (a fact sheet: the claims every page must keep, with their sources) went in as context of every round, and each round after the first also got the previous round's RESPONSES.md.

| Round | Input (prose part of docs.patch) | Cut pass | Reader | Result | Responses |
|---|---|---|---|---|---|
| 1 | `docs-prose.patch`, 63,818 bytes | GPT 6.3 Astra, 48 cuts: 34 taken, 13 taken with a change, 1 rejected | GPT 6.3 Astra, 0 gaps; its 3 questions led to changes (XSA-538 lead wording, the 5 TiB condition with an exact check, "inspected, not booted") | clean | `round-1/RESPONSES.md` |
| 2 | `docs-prose.r2.patch`, 62,543 bytes | GPT 6.3 Astra, 54 cuts: 46 taken, 5 taken with a change, 3 rejected | GPT 6.3 Astra, 0 gaps; its 4 questions led to changes (XSA-538 grounds and rating basis, the XSA-534 precondition is hardware, the qualified patch-apply sentence, the independent XSA-525 binary check) | clean | `round-2/RESPONSES.md` |
| 3 (last) | `docs-prose.r3.patch`, 62,303 bytes | GPT 6.3 Astra, 38 cuts, all rejected with reasons (last round, so no unreviewed text ships) | GPT 6.3 Astra, 0 gaps; its questions answered without changes | clean | `round-3/RESPONSES.md` |

The prose of docs.patch (the seven pages) is byte for byte the input of round 3 (`cmp` with `round-3/inputs/docs-prose.r3.patch`). The 38 log and script files were not in the council input (see Decisions). Every critic point has an answer in its round's RESPONSES.md. The diff shrank in each round. The folders are on the lab host under `COUNCIL/FINDINGS-EXP-U60/round-1` to `round-3`.

## Model record

| Step | Model | Evidence |
|---|---|---|
| First pass, part 1 (15 Dec 12:05 to 12:23 UTC): advisory fetch, source trees, patch test `x3b.py`, package lists, first bare-metal query | Claude Opus 5.5 (29 messages on anthropic, 7 on ai-gateway-anthropic) | `/srv/lanes/EXP-U60/attempt-1/out.jsonl` |
| First pass, part 2 (12:34 to 12:37): duplicate checks, kernel tags for XSA-544 and XSA-546 | GPT 6.3 Astra (19 messages) | `/srv/lanes/EXP-U60/out.jsonl` |
| First pass, part 3 (12:37 to 12:51, refusal fallback): XSA-533 to 541 source and hunk checks, #11325 check, R4.4 gap recheck, Qubes security pages, second bare-metal query, internal reports | Gemini 4 Neon (23 messages) | `/srv/lanes/EXP-U60/out.jsonl` |
| Verification (12:53 to 13:10, and 13:14 to 13:24) | Gemini 4 Neon (37 and 19 messages), Gemini 4 Carbon (9 messages) | `/srv/lanes/EXP-U60-ver/attempt-1/out.jsonl`, `/srv/lanes/EXP-U60-ver/out.jsonl` |
| This lane: reading both lanes, checking every claim against the raw logs, the scrub, the 16 December checks, all seven pages, the fixes after the checks and council rounds, RESPONSES.md, SUMMARY.md | Claude Opus 5.5 | `/srv/lanes/FINDINGS-EXP-U60/out.jsonl`: every assistant message is anthropic/claude-opus-5-5 (185 of 185 when this summary was written, 02:18 UTC); no refusal fallback answered. The writer gate moved this lane from Fable 5.2 to Opus 5.5 at start (`err.log`), so `--author` was `anthropic/claude-opus-5-5`. |
| Council critics (cut and reader passes, rounds 1 to 3) | GPT 6.3 Astra | `COUNCIL/FINDINGS-EXP-U60/round-*/SUMMARY.md` |

Independence: the verifier ran only on Gemini models, so it isn't independent of the finder's last part, which ran on Gemini 4 Neon; the pages say so. This lane (Anthropic) re-read the verifier's claims against its logs and found the two unsupported ones (rows 10 and 11).

## Follow-ups for the orchestrator (not done here)

1. qubes-issues#11325 and xen.git `1c07278d9083` ("xen/mm: refuse to deal with special pages in guest_remove_page()", 11 December, on `staging`): no lane checked whether this commit blocks the trigger of #11325. Someone should check it before the next update of #11325 or of `XEN-11325-RFC`.
2. Documentation lanes: index advisories 80 to 82 as upstream advisories (see Decisions).
3. Priority of XSA-538: the council reader asked twice why it keeps `sec:high` while QSB-130 calls its impact on Qubes OS not fully clear and no AMD host was tested. The pages keep the verifier's rating and state the uncertainty in the grounds, the classification row and the untested scope. If the priority judge lowers it, rename advisory 81 to MEDIUM, update its two links (`[adv538]` in the proof README and in the audit notes) and change notes row 2; no other page depends on the rating.

STATUS: done
