# FINDINGS-XEN-CPU-SIDECHAN-20261217: the 17 Dec Xen CPU side-channel evaluation, published as a tracker update

The update fits into the existing pages; no new docs page was added. `docs.patch` (BASE `d91882e62564f931078e72e074860ba41ec06d82`, 124 files, +6308 −18, sha256 `133f653b4fcdb75f05e6a14ac7b83f212fdd71c6b52ae79cf843aa153ea71121`) does four things:

- It extends the 16 Dec review page with a plain-words answer to the user's question and the verdict on every claim of the evaluation.
- It adds the boot-tested lines to WORKAROUNDS 15.1 and 15.2 and to advisory 77 (where the eager-FPU option lives).
- It adds the nested Xen 4.19.6-9 re-check of the lazy FPU item.
- It adds two proof records with scrubbed raw logs.

Nothing was posted or queued. The one default change the evaluation supports is our existing recommendation on QubesOS/qubes-issues#11369 (comment 7783532668, 16 Dec), which the pages link.

The patch applies cleanly to BASE (`git apply --cached --check` on a temporary index built from BASE).

skills loaded: qubes-description-quality, qubes-submission-council, clear-human-communication, qubes-code-quality 2026-12-17T18:46Z (no context compaction in this lane)

## Files

| File | Change |
|---|---|
| `docs/audits/xen-cpu-mitigations-review-2026-12-16.md` | new section "What is off by default, and what still protects you" (7 rows: past attacks, what the defaults and `smt=off` stop, risk left; plus `ept=exec-sp`/XSA-304 and future risk); nested 4.19.6-9 results in Finding 1; new section "Verification of 17 December 2026" (what was checked, by tier and with KSM state; a 14-row table of claims with verdict, kind:priority and where each went; "Checked and found clean"); corrections listed below; link to our #11369 comment |
| `advisories/WORKAROUNDS.md` | 15.1 and 15.2: the boot-tested line with a link to the record; model line |
| `advisories/02-outside-threat-model-worth-fixing/77-LOW-xen-r43-lazy-fpu-avx-activity-between-qubes.md` | eager-FPU boot-tested line; nested re-check in "How it was proven", "Verify the fix" and "What was not tested"; fix state with our 16 Dec comment; model line |
| `proofs/QubesOS__qubes-vmm-xen__4.19.6-9-spec-ctrl/` (new) | README, the 9 boot logs and `.meta` files, `bootmatrix.sh`, source excerpts 01-07 and `literature.txt` (verifier), `source/08-tracker-checks.txt` (this lane), two bare-metal read-only logs |
| `proofs/QubesOS__qubes-issues__11369-recheck/xen-4.19.6-9-nested/` (new, inside the existing lazy-FPU proof folder) | README, all six run folders (four valid, two kept as invalid with reasons), serial logs, install record, `rpm-upgrade.txt`, guest sources and lab scripts, `score_windows.py`, the real Zen 4 `XGETBV(1)` check with its KSM state, the recount |
| `proofs/QubesOS__qubes-issues__11369-recheck/README.md` | short section "Later re-check on Xen 4.19.6-9" pointing to the subfolder |

Full list: FILES.txt. Not included, because they are binaries: the guest initramfs (rebuilt from `lab/guest/*.c` with the commands in the README) and `dom0-xcs-out.tgz` (a tar of the `out/` folders, which are included as text).

## Every finding

Verdicts are the verifier's (Claude Opus 5.5), checked against the raw files by this lane; where the verifier corrected the finder (Gemini 4 Neon), the page gives the verifier's verdict and says the verdicts supersede the analysis.

| # | Finding (first analysis) | Verdict | Kind:priority | Page | Source files |
|---|---|---|---|---|---|
| 1 | lazy FPU on AMD, Intel outside family 6, some Atom/Knights; activity signal; make eager the R4.3 default | confirmed on 4.19.6-9 with a spoofed Zen 2 identity (47.1% of reads lazy, 0 with `eager-fpu=1`) | `sec:low` (= advisory 77; #11369 itself stays `[feat:mid]`) | review page row 1 and Finding 1; advisory 77 | ver `raw/nested/`, `raw/bootmatrix/c2,c6,c9`, `raw/amd-zen4-xinuse/`, `raw/source/01,05` |
| 2 | lock hardening off, no default change | confirmed | none | row 2, Finding 3 | `raw/bootmatrix/c1`, `raw/source/07` |
| 3 | HWP `performance` doesn't close the clock channel for a sleeping receiver; `desired:35` closes both | confirmed by recount | none (cooperative covert channel) | row 3 | `raw/data/recheck-recount.txt` |
| 4 | Xen ignores CPUID leaf 0x1F | confirmed (source) | none | row 4, Finding 2 | `raw/source/06` |
| 5 | short BHB sequence wherever `BHI_CTRL` is missing | confirmed; `bhb-seq=long` gives `LONG` | none | row 5, WORKAROUNDS 15.2 | `raw/source/03`, `raw/bootmatrix/c1,c7` |
| 6 | no IBPB dom0 to qube on AMD Zen 1-4; `ibpb-ctxt-switch=1` | mechanism confirmed; option refuted, `ibpb=1` works | none | row 6, WORKAROUNDS 15.1, plain row 3 | `raw/bootmatrix/c2,c3,c4`, `raw/source/02` |
| 7 | `ibpb-entry=dom0,bhb-entry=dom0` works | refuted (parser takes only pv/hvm) | none | row 7 | `raw/bootmatrix/c5`, `raw/source/02` |
| 8 | false `ITS_NO`/`RFDS_NO` on 0x7D/0x9D/0x8A | refuted (matches Linux master) | none | row 8 | `raw/source/04` |
| 9 | `ept=exec-sp` turns off the XSA-304 DoS protection | confirmed, intended (Qubes 81eb611) | none (DoS) | row 9, plain section | `raw/source/07`, `raw/literature.txt` |
| 10 | "XSAVE compaction bug" | downgraded: the lazy design, part of row 1 | part of row 1 | row 10 | `raw/source/05` |
| 11 | Linux 4.10, Xen 70a6abd2cd, AMD-SB-1038 | confirmed | none | row 11; Finding 1 now says "Linux removed lazy mode in 4.10" | `raw/literature.txt` |
| 12 | Island+Reload and Scheduled Disclosure citations | Island+Reload not verified, left out; Scheduled Disclosure abstract read by this lane, matches the existing "2025 follow-up" sentence | none | row 12 | `source/08-tracker-checks.txt` |
| 13 | background items | no finding; spot checks hold (LAM/UAI/LASS absent, ATS off, PV L1TF crash path, lock-harden off); the rest not checked | none | row 13, "Checked and found clean" | `raw/source/07`, `source/08` |
| 14 | (verification) family 18 panic | spoofing artifact | none | row 14 | `raw/bootmatrix/c9` |

## Checks this lane added

- XSA-479's "a large overhead" refers to IBPB on every guest entry on hardware without SRSO, not to adding dom0. Fixed the cost cell in the review page's options table.
- XSA-263 says there is no viable store-bypass leak between non-cooperating guests. XSA-304 is a machine-check DoS that guest kernels can trigger. Both support the plain section.
- I read the Scheduled Disclosure PDF abstract on hertzbleed.com. It backs the existing "2025 follow-up" sentence, so that citation is now verified. Island+Reload stays out.
- The PV L1TF check in Xen 4.19.6 (`shadow.h`, and the documented `pv-l1tf` default `domu` on affected hardware), plus the R4.3 config (`# CONFIG_SHADOW_PAGING is not set`, built-in command line at 60777e871b5a).
- `rpm -K` "digests signatures OK" and the signing Key ID `1c3d9b627f3fada4` for the six 4.19.6-9 packages, taken from the verifier's transcript into `rpm-upgrade.txt`. The verifier's "fingerprint checked" has no tool output, so the pages don't claim it.
- The same Xen build-id (`893686539984cf22...`) appears in all 9 boot tests and all nested 4.19.6-9 boots.
- `Built-in command line` appears in `xl dmesg` but in no serial log. This explains why the boot tests show no rejection message while the `has invalid value` check in WORKAROUNDS 15.3 still works.
- KSM was on (`ksm/run` = 1, same boot) on the cloud VM of the real Zen 4 check. The verifier hadn't recorded it. The proof states it, and it can't affect a one-process register check.
- `score_windows.py` reproduces all six lines of `rx-pattern-scores.txt`. The verifier's script wasn't kept.

## Corrections made to existing tracker text

- "Linux removed lazy mode in 2016" now reads "in 4.10" (row 11).
- "An IBPB on every vCPU context switch" now adds the exception for the AMD CPUs where the IBPB on entry replaces it (row 6).
- The XSA-479 cost cell no longer applies to the dom0 option.
- "It didn't test AMD" now adds that the nested re-check used a spoofed AMD identity.
- The intro no longer says the review "adds no new measurements".
- Advisory 77 "no maintainer had answered it by 15 December" now reads "had commented by 17 December", with our 16 Dec comment linked (snapshot of 17 Dec 16:53 UTC).
- Every corrected first-analysis statement is used only in its corrected form (TRACKER-NOTE section 2).

## Decisions

- The eager-FPU boot-tested line went into advisory 77 and the review page's options table. WORKAROUNDS 15 has no eager-FPU subsection, and adding one would copy advisory 77.
- For proof folders, the nested lazy-FPU run reuses the existing lazy-FPU folder as a subfolder. The boot tests, source checks and bare-metal reads have no existing folder, so they got one new folder.
- Kind for row 1 is `sec:low`. It matches advisory 77 and the maintainers' `security` label. The verifier proposed `feat:mid` for the finding, and TRACKER-NOTE section 5 offered `sec:low` as the alternative. The #11369 title tag is left as it is.
- Scrubbing: lab host names (including an internal AWS host name that contains an IP), the lab name `xcsver`, the probe marker `XCSVER` (now `PROBE`, in logs and sources alike), lane names and paths, and the throwaway lab password. A token scan of every new file finds no forbidden token; the only IP-like string is the loopback address `127.0.0.1`. The READMEs say what was replaced. No new file matches `.gitignore` (checked from the tracker root).
- The raw serial logs keep their CRLF line endings; 1,657 tracked proof files already have them. `git apply` warns about trailing whitespace on those lines, as expected.

## Mechanical checks

- `render_md.py --check`: 0 errors on all six pages. The remaining warnings are on WORKAROUNDS lines 21, 27, 35, 44, 74, 612, 1786 and 2213 (index tables and long links, all present before this update). Desktop and phone captures of the new sections were viewed in light and dark mode. On phones the five-column verdict table scrolls sideways, as GitHub tables do.
- style-check (`--kind issue`): 0 FAIL on every page this lane wrote. Every WARN left is in text that was there before, so none is mine:
  - review page lines 81, 91, 97 and 114 (the 16 Dec Findings 2 and 4 and "What Qubes OS blocks"; the base had the same warnings plus one more);
  - WORKAROUNDS line 13 and the length of the shared model line (both on the base).
- The re-check README has 23 FAILs, identical to its base version. They come from its existing per-step model table: model names outside the model line, and the ID `JQ-11369`. This lane's one change to that table was reverted.

## Council (prose, faycalbaklouti/qubes-os-security-lab, author anthropic/claude-opus-5-5)

| Round | Critics | Result | Responses |
|---|---|---|---|
| 1 | GPT 6.3 Astra (cut, reader) | clean, 0 open points; 24 cuts: 16 taken (one in part), 7 rejected with reasons, 1 superseded; reader questions 2-4 fixed (console-ring note, report-vs-runtime wording, scoring script) | `COUNCIL/FINDINGS-XEN-CPU-SIDECHAN-20261217/round-1/RESPONSES.md` |
| 2 | GPT 6.3 Astra (cut, reader) | clean, 0 open points; 31 cuts, 29 taken (7 of them with a required fact restored), 2 rejected; reader question 2 fixed ("spoofed" wherever the AMD identity appears) | `.../round-2/RESPONSES.md` |
| 3 (last) | GPT 6.3 Astra (cut, reader) | clean, 0 open points; 13 cuts: 9 taken (one with the analysis named, for reader question 4), 4 rejected (the row 14 marker, two KSM wordings that fail style-check, the spec README lead that style-check needs); reader questions 2 and 3 fixed (the working `ibpb-entry` form in the options table, "going by the Xen source" in WORKAROUNDS 15.1) | `.../round-3/RESPONSES.md` |

Markdown diff against BASE: +333 −19 lines before round 1, +334 −19 after rounds 1 and 2 (the answers to the reader's questions), +331 −18 in the final text. The final text is round 3's cut text plus the restored facts and fixes listed in its RESPONSES.md; nothing changed after that. `docs-prose.patch` (the Markdown part of `docs.patch`) and `council-context.md` (the evidence lines given to the critic) are in the lane dir for the judge.

## Follow-ups for the orchestrator

1. `JUDGE-QUEUE/items/XEN-11369-REVIEW-comment.json` (16 Dec 18:21) is still in `items/`, although `done/XEN-11369-REVIEW-comment.md` records it as posted (comment 7783532668, 16 Dec 19:46 UTC). Please retire it so no executor posts it a second time.
2. The re-check README's per-step model table fails style-check by design of the proof-page convention. A checker exemption for `<!-- models: -->` blocks would settle it.
3. Index pages (README, advisories/README, docs indexes) were not touched. The documentation lanes may link the two new proof records.
4. #11369 carries `[feat:mid]` under the maintainers' `security` label. The stated reason is in TRACKER-NOTE section 5 and the review page; whether to retag is the judge's call.
5. Nothing to submit: non-security items stay in the tracker, and the security-relevant recommendation is already posted. No queue item.

## No duplicates

`docs/submissions.md` (only #11369 on this topic), the JUDGE-QUEUE (no eager-FPU or side-channel item open), the #11369 snapshot (our 16 Dec recommendation posted) and the tracker (no `docs/xen-cpu-sidechannel-evaluation.md`; the existing review page updated instead) were checked.

## Models

| Step | Model |
|---|---|
| first analysis (finder lane) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, 29 of 29 messages) |
| verification: source reads, boot tests, nested lab, AMD check, verdicts, tracker note | Claude Opus 5.5 (173 messages on `anthropic/claude-opus-5-5`, 1 on the `ai-gateway-anthropic` route of the same model) |
| this lane: checks against the raw logs, added source and advisory checks, scoring script, all page and README text, proof folders | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, 112 of 112 assistant messages at the last count before STATUS; the writer gate chose Opus 5.5 because Fable 5.1 was unavailable at start; no refusal fallback) |
| council critique, rounds 1 to 3 | GPT 6.3 Astra (`openai/gpt-6.3-astra`, cut and reader) |
| subagents | none |

## Lab resources

None started. The local tracker clone, the copied sources and the render captures under `/srv/lanes/FINDINGS-XEN-CPU-SIDECHAN-20261217/` were deleted at the end; the council records stay in `/srv/lanes/council/FINDINGS-XEN-CPU-SIDECHAN-20261217/` and on the lab host.
