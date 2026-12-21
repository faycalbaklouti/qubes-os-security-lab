# DOCS-PROOF-X0075-20261221: proof page for Xen finding X44-0075-01

skills loaded: clear-human-communication qubes-description-quality qubes-code-quality (loaded at lane start, 2026-12-21 ~12:40 UTC; checked again after context compaction, 2026-12-21 15:06 UTC, before the last edits).

## Result

The lane adds a new proof folder to the tracker: `proofs/xenproject__xen__ptwr-x87-null-put-fpu/`. It follows the layout of the sibling page `proofs/xenproject__xen__pae-pdpt-page-overrun/`, with the logs inside the folder, a `SHA256SUMS` file and one sentence on what was replaced in the run logs. No existing file changed. `docs.patch` is a `git diff --cached` against the base commit in `BASE.txt` (bd5f583619de42aae4bb4ebe9ee4d338f60bf50b). It has 18 file entries (see `FILES.txt`) and applies cleanly to that commit (`git apply --cached --check` on a temporary index of the base commit: APPLY_OK).

| File | What it is |
|---|---|
| `README.md` | New proof page, 166 lines |
| `SHA256SUMS` | SHA-256 of the 16 published log copies; `sha256sum -c` passes |
| `logs/*.serial.log` (8) | Xen serial consoles of the 8 boots, byte-identical to the lab originals in `R/XL-009/logs/` (SHA-256 compared with the lab host copies) |
| `logs/*.log` (8) | Run logs of the 8 boots. I replaced the lab host name with its private IP, our lane and finding names, the lab tool name and test titles and paths, and removed the objdump fragment of the test program. The page says so in one sentence. |

## What the page says

- The lead says what breaks and who can trigger it. A 64-bit PV guest kernel needs no device, option or privilege to crash the host, and one x87 store to one of its own page tables is enough. In the lab, all 8 boots of local release builds of Xen 4.22.0 (R4.4 sources) and Xen 4.19.6 (R4.3 sources) crashed.
- It then says who in Qubes could do it: dom0 and the QEMU stub domains run in PV mode. A stub domain could do it after a QEMU takeover, and a qube switched to PV mode could do it from its own kernel. Both cases are inferred from the configuration and weren't reproduced on Qubes OS.
- It states that only denial of service was shown, which the Qubes security model excludes, cites Xen's SUPPORT.md for PV guest support, and says there is no fix yet.
- Results table: build, instruction, boots, result. It is followed by one fold with the decisive lines, byte for byte, with file names and line numbers. These are the first `fsts` boot on each build (version, build-id, RIP 0, cr2, call trace through `put_fpu`, page walk, `FATAL PAGE FAULT`) and the KSM and normal-use lines of a run log.
- Test setup table: builds and patch commits, compiler, dom0, CPU (SMEP and SMAP on, CET-IBT not exposed), KSM off on the KVM host and in dom0, the XTF guest, and 8 boots.
- Why it happens: the code path in words, function names only, and the introducing commit `abf5fb62f7` linked.
- Affected versions table (upstream heads rechecked on 21 Dec; links are Markdown reference links so the table fits a phone), what a fix has to do (in words, no patch), and what wasn't tested.
- Steps and models table, then the disclosure sentence.
- Left out, as the brief asked: reporting status, exploit steps, test source, lab names, lane IDs and a link to `LAB.md`.

## Facts corrected, with sources

1. **The lab logs weren't public.** The fact sheet (`R/XEN-WAVE-TRIAGE-B3-20261221/FACTS-X44-0075-01.md` line 148), `TRIAGE.md` (lines 181 and 193) and both reviews say the XL-009 logs are on the tracker's origin/main under `work/XL-009/`. They aren't. At the base commit, `git ls-tree` shows only `LAB.md`, `STATUS`, `SUMMARY.md` and `scripts/` there, because tracker `.gitignore` line 14 (`*.log`) kept `work/XL-009/logs/` out. The brief asked me to quote the logs at a fixed commit from the mirror, which is impossible as things stand. So the page publishes the logs in its own folder, which `.gitignore` line 31 (`!proofs/**/*.log`) allows. The serial logs are unchanged and the run logs are scrubbed as listed above. The fold quotes those published files, and the full logs are linked relative to the page, so they resolve at whatever commit the publisher makes. **Follow-up for the mail writer:** `TRIAGE.md` line 193 says the mail to the Xen security team should state that the crash logs are already public on origin/main. That isn't true until this patch is published. The mail should link this proof page instead.
2. No other statement needed a correction. The X44-0075-01 finding isn't in `docs/submissions.md` and has no JUDGE-QUEUE item, done note or held note. Nothing in `advisories/retracted/` touches it.

## What I couldn't verify independently

- The code-level explanation ("Why it happens", "What a fix has to do", the other tables without FPU hooks) comes from the fact sheet, the triage and the two accepted reviews. I didn't re-read the Xen source in this lane. I checked only that the three upstream heads (staging `28bd01fa26a3`, stable-4.22 `59e7e3917930`, stable-4.19 `f671f965a517`) hadn't moved, with `git ls-remote`, and the introducing commit's date and first release through the GitHub API.
- "No public XSA through XSA-552 covers this path" and the XSA-551 sentence come from the triage and REV duplicate checks (xsa.json, 550 entries).
- The fold line numbers count LF-terminated lines, which is how `grep -n`, `sed -n` and git count them. The serial logs also contain lone CR characters from the console. So a viewer that treats a lone CR as a line break shows other numbers for the same lines; the quoted text itself matches byte for byte. I couldn't check how GitHub's blob view numbers these files without posting.
- The builds aren't the shipped Qubes RPMs (Debian GCC 14.2.0, not Fedora GCC 14.3.1). The page says so. Nothing was run on a Qubes dom0 or a real stub domain.

## Checks

- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` on the final README gave **0 failures, 0 warnings**. Only INFO lines remain (length, a few heavy subjects and agentless passives). The verbatim fold blocks are exempt, and the checker flagged none of them.
- I also ran the same checker on this SUMMARY.md: 42 failures, all expected for an internal lane record that must name lanes, paths, tools and models (`internal` and `model-name` rules), plus 21 WARNs on parentheticals and identifier density. This file isn't published. Only the proof folder is.
- `render_md.py --check` on the final README gave **0 errors, 0 warnings**. Before the last edit it warned about a 68-character link run in the Affected versions table, which made the table scroll sideways on a phone. I fixed it with Markdown reference links (same targets).
- Renders: I looked at desktop light, desktop dark, phone light and phone dark with the folds closed, and desktop light with the folds open. The tables fit at 390 px and the fold summary says what's inside. The screenshots are in `renders/`. There's no before render because the file is new (see `renders/NOTE.txt`).
- Each of the three fold blocks matches the cited lines of its log file byte for byte (script check against the published copies). The serial logs match the lab originals by SHA-256.
- Leak scan of every added line in `docs.patch` (private IPs, cloud host names, lab host names, instance IDs, lane and finding IDs, `/srv` and `/root` paths): no hits. `git add -A` took all 18 files, so none is caught by the tracker `.gitignore`.

## Council

Critic in all rounds: `openai/gpt-6.3-astra` (another family than the writer). Records are in `/srv/lanes/council/DOCS-PROOF-X0075-20261221/` on aws2 and `R/COUNCIL/DOCS-PROOF-X0075-20261221/` on the lab host.

| Round | Kind | Result | Answers |
|---|---|---|---|
| 1 | plan | 2 blocking points: fix status by revision; serial logs assumed clean | Both fixed: table says what each row rests on; all 16 logs scanned. See `round-1/RESPONSES.md` |
| 2 | prose | clean, 12 cuts, 0 open reader points | Cuts taken with 3 restorations; see `round-2/RESPONSES.md` |
| 3 | prose | **clean**, 7 cuts, 0 open reader points | 6 cuts taken, the trigger clause kept (the brief requires it); reader point 5 applied ("local release builds" in the lead). See `round-3/RESPONSES.md` |

## Models used (from this lane's transcript)

| Step | Model |
|---|---|
| Plan, log scrubbing and checks, README text, all edits, renders, style and render checks, this summary | Claude Opus 5.5 (`claude-opus-5-5`): all 425 assistant messages of `out.jsonl`, no other model. The writer gate started the lane on Opus 5.5 because Fable 5.2 was unavailable (`family.note`). |
| Council critique, rounds 1 to 3 | OpenAI GPT 6.3 Astra (`openai/gpt-6.3-astra`, as reported by council.py) |

The steps-and-models table on the page comes from the step records: `R/XF44-0075/SUMMARY.md` (finder: Gemini 4 Neon), `R/XV-008/SUMMARY.md` (Opus 5.5; the earlier Gemini attempt was discarded), `R/XV-008S/SUMMARY.md` (Opus 5.5, declined turns rerun on Opus 5.5), `R/XL-009/SUMMARY.md` (Gemini 4 Neon), `R/XEN-WAVE-TRIAGE-B3-20261221/SUMMARY.md` (Opus 5.5), `R/XEN-WAVE-TRIAGE-B3-REV-20261221/SUMMARY.md` (Gemini 4 Neon) and `R/XEN-WAVE-TRIAGE-B3-REV2-20261221/SUMMARY.md` (Gemini 4 Neon, then Gemini 4 Carbon after provider errors). Every step had a model on record, so no row says `not recorded`.

## Deliverables in this lane dir

`docs.patch`, `BASE.txt`, `FILES.txt`, `renders/` (README desktop light and phone light with folds closed, desktop light with folds open, NOTE.txt), `PLAN.md`, `docs-readme.patch` (README part only, for reading), this `SUMMARY.md`, and `STATUS`. Nothing was pushed, committed, posted or queued. The publisher applies `docs.patch` through the tracker gate.
