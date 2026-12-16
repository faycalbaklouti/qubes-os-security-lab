# FINDINGS-EXP-U58: the EXP-U58 audit in the public tracker

The EXP-U58 audit covers the SecureDrop Workstation data paths that a hostile server, submission or USB drive reaches. It is written up for the tracker in `docs.patch`: one audit notes page and four new proof folders, with the raw logs, scripts and one screenshot. There is no advisory page, because none of the audit's own findings is a security issue. The finder and the verifier agree on that, and the raw logs support it. Nothing was pushed, posted or queued. The orchestrator's publisher applies `docs.patch` through the tracker gate.

## Deliverable

- `docs.patch`: `git diff` of the tracker clone against `BASE.txt` (`f01c88fbcaf115404c43a37aa1b95d26ca48cbfc`, the tracker head at about 09:20 UTC on 16 December), with the new files added by `git add -N`. It holds 31 new files and 6948 added lines, and changes no existing file. `FILES.txt` lists the 31 paths.
- The screenshot is a Git LFS file in the tracker, so `docs.patch` carries its pointer. The object is in `lfs-objects/51/61/516143dc...`, listed with its hash and size in `LFS-OBJECTS.txt`.
- `proof-for-publish/`: the four proof folders in full, with the real PNG (30 files). The audit notes link all four, and the proof pages link each other, so the publisher's step for linked proofs publishes them in one push before it applies the patch. FINDINGS-EXP-U32 used the same layout on 16 December.
- Test apply: `git apply --cached` of `docs.patch` onto `BASE.txt` in a scratch index succeeded, and all 31 blobs equal those of the clone (0 mismatches). The tracker head moved 13 commits since `BASE.txt`, all in `work/`, and none touches these paths.
- The publisher's scrub map (`ops/tools/publish_proof.py`) matches nothing in these files, so the published copies stay identical to the patch.

## Pages

| Page | Content |
|---|---|
| `docs/audits/exp-u58-2026-12-15.md` | audit notes: the findings table with verdicts and tags, the repeats of EXP-U37, why none is a security issue, the corrections, what was checked clean, what wasn't covered, versions and test levels, and the state upstream |
| `proofs/freedomofpress__securedrop-client__export-drive-label-with-at/` | finding 01: the cause with permalinks, the four live runs (installed, test change, change undone, `Work at Home`), the normal exports, the parse check, and how to check it |
| `proofs/freedomofpress__securedrop-client__hostile-server-sync/` | findings 02, 03 and 04: one section each for 02, 03 and 04e, a table of the known parts 04a to 04d, the repeat of EXP-U37-06, and the checks that held |
| `proofs/freedomofpress__securedrop-workstation__sd-viewer-export-file-type/` | finding 05: the cause in the Salt states and the file-type list, the two disposables, and how to check it |
| `proofs/freedomofpress__securedrop-workstation__live-checks-2026-12-15/` | the admin qubes, the preloaded disposables, the updater window with the screenshot, and the repeats of EXP-U37-01 and EXP-U37-04, with the setup and versions |

## Findings, verdicts and sources

Where the verifier corrected the finder, the pages follow the verifier and say so (audit notes, "Where the second review corrected the live run"). Where the raw logs contradict both, the pages follow the logs and say so ("Where the raw logs correct both notes").

| Finding | Verdict on the pages | Tag | Where it went | Sources |
|---|---|---|---|---|
| EXP-U58-01: the export tool takes the text after the last " at " of a drive label as the mount point | confirmed live in three arms plus `Work at Home`; verifier lowered it from `bug:mid` to `bug:low`, which the pages follow | `bug:low` | tracker only (non-security) | `EXP-U58/live-logs/02-usb-export.log`, `02b-usb-disk-hashes.log`, `scripts/u58_usb_and_f04.py`, `finding-01/report.md`; `EXP-U58-ver/logs/check-f01-mount-parse.log`, `logs/checks/check_f01_mount_parse.py`, `SUMMARY.md` |
| EXP-U58-02: a message or file that was never encrypted is accepted | confirmed (Bun driver against a stand-in server in the real qubes, plus a GnuPG check); verifier corrected the packet type (compressed data, not literal data) | `bug:low` | tracker only | `EXP-U58/live-logs/01-client-sync-hostile-api.log` lines 1025 and 1026, `scripts/u58_mock_api.py`, `u58_sync_driver.ts`; `EXP-U58-ver/logs/check-f02-gpg-literal.log` |
| EXP-U58-03: a negative or huge server file size breaks the download timeout | negative size live (line 1712); the 1 ms timer shown by the verifier on Node 18.19.1 and Bun 1.4.4, not in Electron | `bug:low` | tracker only | sync log lines 1030 and 1712; `EXP-U58-ver/logs/check-f03-spawn-timeout.log` |
| EXP-U58-04a, b, d: unbounded JSON responses in `sd-proxy`, no cap on gunzip output, request ID checked only in lowercase | confirmed live; duplicates of advisory 55, row 6, and its patch (the finder's "no duplicates" was wrong) | `bug:low` | nothing new | sync log lines 1028, 1065 to 1070; advisory 55 and `patches/verified/expansion/c1-top-community/freedomofpress__securedrop-client.patch` |
| EXP-U58-04c: a streamed response starting with `{` is buffered as JSON | confirmed live; a trade-off upstream accepted in securedrop-client#3734, with proposal #3660 open | `bug:low` | nothing new | sync log line 1029; `EXP-U58-ver/logs/upstream-search/threads.txt` |
| EXP-U58-04e: U+202E in file names is accepted; a gzip header over 1 KB fails the item | confirmed live | `bug:low` | tracker only | sync log lines 621 and 626; SecureDrop `store.py` at `69452b5` (verified to match upstream) |
| EXP-U58-05: in `sd-viewer`, `.sd-export` files default to the export tool | the default confirmed live in two disposables; the export tool starting was not shown; related to securedrop-workstation#842 | `bug:low` | tracker only | `EXP-U58/live-logs/01b-viewer-file-isolation.log`, `scripts/u58_item1b_viewer.py` |
| Repeat of EXP-U37-04 (USB device with storage and keyboard functions) | facts only: four arms on the grsec kernel, as the verifier read them. The security assessment belongs to EXP-U37, whose publishing lane owns the advisory (held judge item `EXP-U37-ver-sdw-usb-composite-keyboard`). This lane didn't open the EXP-U37 or EXP-U37-ver material. | - | live checks page | `EXP-U58/live-logs/05-finding-04-3arm.log`, `00-versions.log` |
| Repeat of EXP-U37-01 (a qube outside SecureDrop asks for `@dispvm`) | facts only: the policy decisions in three arms. The finder's claim that the disposable wrote to `sd-log` is contradicted by its own log (marker found in no run), and the pages say so | - | live checks page | `EXP-U58/live-logs/04-finding-01-3arm.log` |
| Repeat of EXP-U37-06 (source deleted and added back with a new key) | confirmed; duplicate of securedrop-client#3776 (open, "not a security issue" per its author; checked 16 December) | - | sync proof page | sync log lines 1142 and 1158 |
| Repeat of EXP-U37-05 (updater with non-UTF-8 network check output) | the window aborted with exit code 134; the pages say that the script replaced the check's output and that the other two window states were mocked too | - | live checks page | `EXP-U58/live-logs/07-sdw-updater-gui.log`, `scripts/u58_updater_gui.py`, `screenshots/sdw-updater-autolaunch.png` |
| Checked clean | export formats and refusals, archive extraction (source), schema and path checks, malformed data, 500 sources, the 5 MB request limit, the in-place key change, other submissions absent in viewer and preloaded disposables, admin qubes, `rpm -V` and policy hashes | - | audit notes table, proof pages | `EXP-U58/covered-clean.md` checked against the logs above, `03-sd-admin-probes.log`, `06-preload-two-submission.log`, `12-final-rpm-verify.log` |

## Corrections from the raw logs

Neither lane note had these right. Each is stated on the pages.

1. Admin qubes: the verifier counted 16 calls that returned 0. The log has 111 calls: 92 refused, 12 returned 0, 6 returned 1 and 1 returned 127. Eighteen are services that the Qubes OS default policy allows from every qube (`90-default.policy` and `90-default-linux.policy`). The clipboard call from `sd-admin` to `sd-admin-vault` is allowed by line 9 of `31-securedrop-admin.policy`, whose SHA-256 at `b7f8edbd` equals the installed file.
2. The disposable repeat: no `sd-log` write was shown, and the client timed out where policy allowed the call.
3. The updater: the "Network Unavailable" and "All updates complete!" states used a replaced network check and replaced update steps, not the real check.
4. The viewer check: the log shows only that the content of another submission's file was absent from the disposable's temporary and home folders, not where the opened file landed.
5. The final policy hashes: the final log has only the final hashes. This lane compared them with the versions log, and all eight match.

## Decisions

1. Paths: the audit notes use the path the brief gave, `docs/audits/exp-u58-2026-12-15.md`, like the tracker's other `exp-uNN` pages. The proof folders have descriptive names without internal IDs.
2. No advisory page and no `advisories/04-community-projects/` change: no security finding.
3. Four proof folders, not one per finding: findings 02, 03 and 04 share one 202 KB log and three scripts, so they share one folder with a section each. The live checks folder holds the clean checks and the repeats.
4. Not published: the finder's `PATCH-SPEC.md` files (fix specifications written by Gemini; the pages say in words what a fix has to do), the finder's and verifier's reports, `findings.json`, `covered-clean.md` and summaries (internal records, checked against the raw logs and rewritten), `scripts/harness_export_mount.py` (its output wasn't saved), the verifier's GitHub search scripts and results (internal tooling; the pages link the threads), and the style-check logs.
5. Scrub map, declared on each page: `e2e-exp-u58-f01-atk` became `non-sd-qube` (12 times in the log, once in a script); `/root/exp-u58/` became `/root/test/` (17 times in 5 scripts); the verifier's scratch path became `securedrop-client/` (once); six lines about other lanes' qubes (`qdb-test`, `l1b-cl`, `l1b-fw`, `j2-pdf`, `qrx-src`, `qrx-dst`) were removed from `00-versions.log`. The `u58` and `U58` names stay, because some sit inside hashed or encrypted test data, and each page explains them. Boot IDs stay: they identify no host and show that all logs come from one dom0 boot. The loopback address `127.0.0.1` stays. Every other byte is as the scripts printed it.
6. The U+202E character stays in the sync log, because it is the evidence. The page warns that GitHub flags the file for bidirectional text.
7. The finder's scripts are published as they ran, as evidence, like the scripts in other proof folders of the tracker. No text written by a Gemini model is published: every page was written in this lane.

## Checks

- `render_md.py --check`: 0 errors and 0 warnings on all five pages (final text).
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures and 0 warnings on all five pages (final text). Earlier warnings, all fixed: S6 long sentences, W11 code-name density, S11 parentheticals, W12 possessives, and table cells too long for phones.
- Quoted spans: every backticked span and code-block line on the pages appears in the published raw files or in the audited source at the cited commits. The exceptions are placeholders such as `<DISPOSABLE>`, and two strings that line 295 of the export log shows in Python's escaped form.
- Cited lines: 134 log line references checked against the published copies, 0 mismatches.
- Code references: every cited line of `securedrop-client` at `72630be6` and `securedrop-workstation` at `b7f8edbd` was read in the source fetched from GitHub. The two Qubes OS policy files were read in the lab host's clones at the commits linked.
- Scrub scan over all 31 files: no lab host names, lane names, lab paths, instance IDs or IP addresses other than `127.0.0.1` (the remaining `EXP-U58` is part of the throwaway test key's user ID, declared on the page). The publisher's scrub patterns match nothing.
- Council (prose, `faycalbaklouti/qubes-os-security-lab`, author `anthropic/claude-opus-5-5`, the Markdown part of `docs.patch`), three rounds, each with GPT 6.3 Astra as cut critic and reader. Round 1 was clean (39 cuts, lead restated). The reader found four accuracy points, all fixed: the disk check didn't name the folder of each run, the admin summary counted the clipboard call among the default services, "got a disposable" went beyond the log, and the security conclusion needed scoping to this audit's own findings. Round 2 was clean (24 cuts). Its reader found two more statements beyond the logs ("reached a disposable", and a "Not covered" line that read as if the `.sd-export` file was never opened) and one unclear search, all fixed. Round 3 was clean (39 cuts, lead restated, 0 open reader points). It is the last round allowed, so its input ships unchanged: the Markdown part of `docs.patch` equals `round-3/inputs/docs-prose.patch` (sha256 `2925468c...`). Each round's `RESPONSES.md` answers every cut and reader point. All files are in `/srv/lanes/council/FINDINGS-EXP-U58/` on aws2 and in `COUNCIL/FINDINGS-EXP-U58/` on the lab host.

## Submission state and duplicates

- `docs/submissions.md` (refreshed 16 December, commit `c2c14974d`) and the GitHub snapshot of 09:29 UTC list only securedrop-workstation#2070 and #2071 for SecureDrop. Both are about drive labels with spaces in `copy_pub_key_to_usb`, which is unrelated code. The judge queue holds `EXP-U37-ver-sdw-usb-composite-keyboard` (held, another lane's), `R3-securedrop-workstation-2070-pr-link` and two RESUBMIT items for #2070 and #2071; none covers 01 to 05.
- Nothing was queued: the findings are non-security, and non-security submissions are stopped (user decision, 14 December). The EXP-U37-04 repeat adds no second item for that bug.

## Models per step

Measured from the transcripts on aws2.

| Step | Model | Source |
|---|---|---|
| EXP-U58 finding: harnesses, the live run, the finder's reports | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`), 298 assistant messages, no other model | `/srv/lanes/EXP-U58/out.jsonl` |
| EXP-U58-ver verification | Claude Opus 5.5, 72 assistant messages in the run that wrote the verdicts. The two earlier attempts, which recorded no verdicts, had 40 Opus 5.5, 4 GPT 6.3 Astra and 1 Fable 5.2 messages | `/srv/lanes/EXP-U58-ver/out.jsonl`, `attempt-*/out.jsonl` |
| This lane: source checks, scrubbing, all five pages, checks, `RESPONSES.md`, this summary | Claude Opus 5.5. The writer gate chose it because Fable 5.2 was unavailable (`family.note`). Attempt 1 (00:32 to 09:14 UTC): 30 messages, all `claude-opus-5-5`, two turns declined by the provider's safeguards, no page written. This run: 120 messages, all `claude-opus-5-5`, 66 on the `anthropic` route and 54 on `ai-gateway-anthropic` after the retry engine moved the session at about 09:50 UTC | `/srv/lanes/FINDINGS-EXP-U58/attempt-1/out.jsonl`, `out.jsonl` |
| Council critic, cut pass and reader | GPT 6.3 Astra (`openai/gpt-6.3-astra`) in all rounds | `/srv/lanes/council/FINDINGS-EXP-U58/round-*/SUMMARY.md` |

No Gemini model wrote any text of the pages. The model line on each page reads: "finding and live run by Gemini 4 Neon, second review by Claude Opus 5.5, text by Claude Opus 5.5, text review by GPT 6.3 Astra."

## Other notes

- Accidental deletion: a scratch cleanup `rm -f /tmp/fx-*.txt` on aws2 also removed six scratch files of FINDINGS-EXP-U32 (`fx-grp-ad7.txt`, `fx-grp-f30.txt`, `fx-grp-head.txt`, `fx-mine.txt`, `fx-pub.txt`, `fx-names.txt`), outputs of its `countfiles.sh`. That lane finished on 15 December and was published on 16 December, its script recreates the files, and nothing depends on them. This lane's scratch has stayed in its own folder since.
- No VMs, labs or remote jobs were started. The tracker clone on aws2 is deleted after delivery.
- Follow-ups from round 3's reader, not applied because round 3 is the last round: say "stayed empty of that export" in the lead of the export page; say which folder the standalone parse command runs from; scope "An honest server sends neither" to SecureDrop `develop` at `69452b5`, since older releases weren't read; link the two repeat sections of the live checks page to the EXP-U37 write-up once it is published.
- Follow-ups for other lanes: the documentation lanes add the links from the index pages. The EXP-U37 publishing lane can link `proofs/freedomofpress__securedrop-workstation__live-checks-2026-12-15/logs/05-finding-04-3arm.log` as the cross-family evidence instead of copying it. The patch behind advisory 55, row 6, still carries a `Co-authored-by: sisyphus-dev-ai` trailer that current rules forbid (the verifier's note).
