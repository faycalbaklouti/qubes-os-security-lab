# FINDINGS-EXP-U55: the EXP-U55 Xen MSI-X results in the tracker

Both Xen MSI-X findings of audit EXP-U55, the claims that were corrected or not shown, and what the audit found clean are written up in `docs.patch`: six new tracker pages plus 52 scrubbed logs, scripts and reproducers, 58 new files in all. The patch only adds files and applies cleanly to tracker base `9f3c4103a345b1e0b711872b3d3bea1721fba8b6` and to the live tracker head `f09475bf51f9` (16 December 2026, 12:54 UTC). Nothing was pushed, posted or mailed. All three council prose rounds were clean, with 0 blocking points. The pages are the round-3 cut text with the changes recorded in the council responses.

## Deliverables

In `/srv/qubes-lab/runs/completion-20261212/FINDINGS-EXP-U55/` on the lab host:

- `docs.patch`: `git diff --binary` of the clone with the new files added by `git add -N`: 58 new files, 24,137 added lines, nothing modified or removed. sha256 `ccdcec4fa94da375d3c966518aeb9dbb86983e0e710e6ba51f3252f1945ff6ff`.
- `FILES.txt`: the 58 paths. `BASE.txt`: the base commit above.
- `NOTES.md`: lane notes with the `skills loaded` line, the decisions and the full scrub map.
- Council records in `COUNCIL/FINDINGS-EXP-U55/round-1` to `round-3`, each with the critic output, `SUMMARY.md` and `RESPONSES.md`.
- `STATUS`, written last.

The proof folders are inside `docs.patch`, so there is no separate `proof-for-publish/` folder.

## Findings and where each one is

| Finding | Verdict (the verifier's, where it differs) | Kind | Pages | Source files |
|---|---|---|---|---|
| EXP-U55-01 (EXP-U39-08): `msi_free_irq()` frees MSI-X descriptors while `msixtbl_addr_to_desc()` walks them; host crash from an HVM qube with an MSI-X device and two vCPUs | confirmed live on the shipped `xen-hypervisor-4.19.6-7.fc41` from the default `sys-usb` (143 s) and `sys-net` (15 s); also on source builds (stock rel and dbg crash on both devices, prototype fix ran its 180 s budgets without a crash) | Xen `sec:mid`; Qubes OS `bug:mid` (DoS only) | `advisories/02-outside-threat-model-worth-fixing/85-MEDIUM-xen-msix-descriptor-race-crashes-host.md`; existing proof `proofs/xenproject__xen__msix-desc-free-race/` (not edited) plus new `source-build-runs/` | EXP-U55-ver: `verdicts.json`, `SUMMARY.md`, `tracker-notes.md`, `logs/run01-*`, `logs/run04-*`; EXP-U55: `findings.json`, `SUMMARY.md`, `logs/step3-*`, `logs/step5-reg-h3fixed-*`, `logs/step5-reg-bothfixed-*`, `logs/prep-dom0.log`, `scripts/`, `finding-08/poc/` |
| EXP-U55-02 (EXP-U39-09): `deassign_device()` leaves the old owner's table entry and vectors; `msixtbl_find_entry()` has no owner check | confirmed live with dom0 as the new owner (run 02) and a negative control (run 03) that narrows the precondition to a vector still bound at the forced detach; the two-guest variant and the prototype fix only on source builds (five arms); the prototype leaves the old vectors on the device | Xen `sec:low`; Qubes OS: not reachable with Qubes tools (the finder had `sec:low`) | `advisories/02-outside-threat-model-worth-fixing/86-LOW-xen-msix-stale-entry-after-forced-pci-detach.md`; new proof `proofs/xenproject__xen__msix-stale-entry-after-forced-detach/` with `source-build-runs/` | EXP-U55-ver: `proof-for-publish/xenproject__xen__msix-stale-entry-after-forced-detach/` (logs, scripts, helper), `SUMMARY.md`, `tracker-notes.md`; EXP-U55: `logs/step4-*`, `logs/step5-reg-c10fixed-*`, `scripts/shm_run_step4_*`, `finding-09/poc/`, `finding-09/patch/` (read, not published) |
| Corrected or not shown: "potential post-xfree heap UAF" (not shown, only the crash); builds called "shipped" (rebuilt from source with an Ubuntu dom0, upstream `xl`, QEMU in dom0 and XTF guests); Qubes kind of 02 (downgraded); precondition of 02 (narrowed); new owner (dom0 in the verification, a second HVM guest only in the first pass) | as stated | n/a | `docs/audits/exp-u55-2026-12-15.md` | EXP-U55-ver `SUMMARY.md` and `verdicts.json` against EXP-U55 `findings.json` and `SUMMARY.md`, checked in the logs |
| Not tested: `pci_remove_device()` use-after-free, interrupt redirection through the leftover descriptor, stale access to registers that share the MSI-X table page | untested | not judged | audit notes page, and the "not tested" sections of 85, 86 and the stale-entry proof | EXP-U55-ver `SUMMARY.md`, EXP-U55 `covered-clean.md` item 7 |
| Checked and found clean: the eight items of the first pass's source reading, of which the verification re-checked domain teardown, plus the 4.19.6 refcount backport `3d932ff970` | clean | n/a | audit notes page, section "Checked and found clean" | EXP-U55 `covered-clean.md`, EXP-U55-ver `SUMMARY.md` |

## Duplicates and existing material

- The proof folder for 01 already existed: `proofs/xenproject__xen__msix-desc-free-race/` (tracker commit `499ab267f`, 15 Dec, from lane EXP-U39-XEN-FABLE for its mail-08). Its `earlier-runs/` are the EXP-U55-ver runs 01 and 04 (scrubbed; `xen-serial-crash-excerpts.txt` is byte-identical). It was reused: only `source-build-runs/` was added, and its README was not edited.
- Advisory 45 (5 Dec) lists the same race as source-only item `0013`. Page 85 names it and adds the live proof; 45 itself was not edited.
- No tracker page existed for 02. The new folder has the same name as the pending EXP-U39-XEN-FABLE `proof-for-publish/xenproject__xen__msix-stale-entry-after-forced-detach/`, so when that lane's mail-09 goes out, its publisher should reuse this folder (add its test-build logs) instead of making a second one.
- No collisions: at `f09475bf51f9` the live tracker has no advisory 85 to 89, no stale-entry proof folder, no `source-build-runs/` in the 08 folder and no `exp-u55` audit page, and no other lane's pending `docs.patch` claims them.
- Upstream state: the Xen mails for 08 and 02 from EXP-U39-XEN-FABLE are held by the 15 Dec pause (JQ-MAIL-XEN-U39-R), mail-09 is not queued, and the two EXP-U55-ver judge items are held because they overlap that lane. The pages say "written, not sent yet". Xen takes mail only, so there is no GitHub item; `docs/submissions.md` has no Xen MSI line.

## Left out on purpose

- The prototype patches `0001-x86-msi-free-MSI-descriptors-via-RCU-H3-C1.patch` and `0010-x86-vmsi-drop-stale-msixtbl-entries-on-deassign-and-.patch`. EXP-U39 wrote them with a model mix that includes Gemini 4 Neon, Gemini 4 Carbon and Kimi K3.1, so they can't be published as fix code, and the Xen Project takes our reports without patches. The pages describe both fixes in words, say what `0010` leaves out (the old owner's vectors stay on the device) and say that the patches aren't published.
- The assisted runs (step 2) with their delay patches, and the trace run (step 1). The audit notes page says so and why.
- The finder's internal reports (`finding-0x/report.md`, `PATCH-SPEC.md`, `UPSTREAM-REPORT-SPEC.md`, `NOTES.md`): written by Gemini 4 Neon; their facts were checked and used, their text was not copied.

## Checks

- Facts: every number on the pages was checked in this session against the raw logs: the crash lines and `wall_sec` of all six step-3 runs, the per-arm values and `VERDICT` lines of the five step-4 runs, the step-5 counters and the `timeout 60` in the script, every row of the run-02 table, the run-03 control, the helper hash, and the build source and patch series in `build_and_setup.sh`. The description of prototype `0010` was checked against its diff.
- Scrub: 52 files copied byte for byte apart from the replacements listed in `NOTES.md`. Residual scan: 0 hits for lane names, `aws`, `ip-172`, `ec2`, `qubes-lab`, lab paths and instance IDs. IPv4 left: `127.0.0.1` and QEMU's user-network defaults `10.0.2.2` and `10.0.2.15`.
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` on all six final pages: 0 FAIL. Each page has one WARN, S6 long sentence on its `Models used:` line. That line is one list of steps and models, and the checker requires it as one line right before the disclosure line, so it stays as it is.
- `render_md.py --check` on all six final pages: 0 errors and 0 warnings. Desktop and phone screenshots, light and dark, were rendered; advisory 85 was looked at on desktop light and phone dark.
- Council, `--kind prose` on the six pages (`docs-prose.patch`), critic GPT 6.3 Astra for cut and reader in every round:
  - Round 1: clean. All 28 cuts applied, one removed fact restored, two skipped sentences deleted, three of the five reader questions led to text changes.
  - Round 2: clean. 58 of 61 cuts applied. Three were rejected because they distorted a fact: "Xen classifies both as security issues" (Xen hasn't decided anything), the deletion of the stale-entry proof's lead, and a second "Xen treats..." attribution. Two weakened facts were restored. The reader's question on the stale-entry prototype led to the "leaves the vectors" sentence and to the verifier's wording for what a fix must do.
  - Round 3, the last one the council allows: clean. 12 of 15 cuts applied. Cut 7 brought back "Xen classifies both as security issues" and was rejected again, cut 3 dropped the impact from the Impact section, and cut 12 re-created a W11 warning. The reader found one real error, "The same runs didn't crash with a prototype fix" (only release builds ran with the fix), which is fixed. Three skipped sentences were deleted. Every outcome is in `round-3/RESPONSES.md`.

## Models per step

| Step | Model |
|---|---|
| First finding of both bugs and the prototype fixes (EXP-U39) | mixed lane: Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5, Claude Fable 5.2 (from EXP-U39 `SUMMARY.md`) |
| EXP-U55 first pass: source reading, lab, source-build runs, scripts, XTF guests | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, every assistant message in `/srv/lanes/EXP-U55/out.jsonl`, 177) |
| EXP-U55-ver verification: source reading, runs on the shipped hypervisor, reproducers | Claude Opus 5.5 (every assistant message in `/srv/lanes/EXP-U55-ver/out.jsonl`, 102) |
| Later runs and test builds in the existing 08 proof folder | Claude Opus 5.5 and Claude Fable 5.2 (from that README) |
| This lane: resume checks, fact checks against the logs, scrub, all six pages, the council responses, notes and this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`; 86 assistant turns in this run at the time of writing, one of them stopped by a provider safeguard and rerun; no fallback model answered). Fable 5.2 was unavailable at lane start (`family.note`), so Opus 5.5 wrote instead of Fable |
| Council critic, cut and reader steps, rounds 1 to 3 | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| Attempts 1 and 2 of this lane | Claude Opus 5.5 (direct and `ai-gateway-anthropic` routes); stopped by provider errors before any output |

The `Models used:` line of each page names the same steps.

## Follow-ups for the orchestrator

1. Index pages (not edited here, per the brief): add advisories 85 and 86 to `README.md`, `advisories/README.md` and the folder 02 README, and the audit notes page to the audits list. Advisory 45 row `0013` could link to 85.
2. When EXP-U39-XEN-FABLE's mail-09 is released, its proof link can point at the new stale-entry folder, and its own test-build logs can go into that folder.
3. The existing 08 README says "The report to the Xen Project describes..." in the present tense. The report isn't sent yet, so the docs lane may want to adjust that sentence when the mail goes out.
4. The pages were written by Claude Opus 5.5 because Fable 5.2 was down. If the writer rule asks for a Fable pass once Fable is back, these six pages are the ones.

## Lab and cleanup

No VM, lab, build, job or monitor was started by this lane in any attempt. The scratch clone `/srv/lanes/FINDINGS-EXP-U55/tracker`, the staging copy and the render output on aws2 were deleted after the deliverables were copied.
