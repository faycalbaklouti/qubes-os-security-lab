# FINDINGS-EXP-U49: the ZFS storage pool audit in the public tracker

This lane publishes the results of the audit EXP-U49 (the ZFS storage pool for qubes) and of its verification EXP-U49-ver in faycalbaklouti/qubes-os-security-lab. It adds one advisory, one audit notes page and six proof folders. Nothing was pushed, posted or mailed. This lane started no VM and ran no test; its only command on a lab host was one read-only query on the bare-metal Qubes OS 4.3.2 dom0 `perf3bm` (hostname, boot ID, release, `ls -l` of three command paths and `/sbin`, `rpm -q`) on 15 Dec at 10:27 UTC. The orchestrator's publisher applies `docs.patch` through the tracker gate.

## Deliverable

| File | Content |
|---|---|
| `docs.patch` | `git diff` of the tracker clone with the new files added (`git add -N`), pages first (`git diff -O order.txt`): 53 new files (8 Markdown pages, 37 logs, 8 scripts), 6806 inserted lines, SHA-256 `1c71f97eda551f6e61554c57947fc57170490d031196804f5dc421f4f6f490ae` |
| `BASE.txt` | `b0a401bc8ad03ac0bce3a28193ab962b6b629e7e`, the tracker head when the clone was fast-forwarded on 15 Dec. The pages were written on `14dd354b`; the clone was fast-forwarded on 15 Dec, no commit in between touches any of the 53 paths, the diff was byte-identical before and after the fast-forward, and `git apply --cached --check` on a clean index of `b0a401bc` exits 0 |
| `FILES.txt` | the 53 paths, in patch order |
| `SUMMARY.md` | this file |
| `STATUS` | one line, written last |

## Findings and pages

| # | Finding | Verdict | Tag | Page | Proof folder | Sources |
|---|---|---|---|---|---|---|
| 02 | `zpool import` in dom0 reads ZFS pools that qubes wrote to their volumes; `-a` imports and mounts them, and the dom0 user's `qvm-ls` ran the qube's script | confirmed by both labs, wider than first reported (a qube on the default LVM pool too) | `sec:mid` | `advisories/02-outside-threat-model-worth-fixing/76-MEDIUM-OPTIN-zfs-dom0-zpool-import-mounts-qube-pools.md`, and the audit page | `proofs/QubesOS__qubes-issues__zpool-import-qube-volumes/` | finder `finding-02/report.md`, `raw/logs/09`, `10`, `12b`, `12c`; verifier `SUMMARY.md`, `verdicts.json`, `logs/04`, `05`, `07-*`, `08`, `08b`, `09a`, `10*`, `logs/host/dom0-*` |
| 01 | the udev helper for ZFS volumes answers "not a qube volume" when `zvol_id` fails | downgraded: the code path is real (forced failure shown live), but no failure that a qube or normal use could cause was shown; the search at the default timeout found none in five scenarios, a negative result that stays unverified because it depends on timing and ran only with KSM on; the link to QubesOS/qubes-issues#10013 is not shown | `bug:low` | audit page | `proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/` | finder `finding-01/report.md`, `raw/logs/07`, `11`, `12c`, `13`, `13b`; verifier `logs/04`, `07-*`, `09`, `11`, `13`, `14`, `15`, `tracker-notes.md` |
| 03 | with the LVM devices file switched off, LVM in dom0 reads the ZFS volumes of qubes | a variant of our QubesOS/qubes-issues#11413; nothing new sent | `sec:low`, as #11413 | audit page | `proofs/QubesOS__qubes-issues__lvm-devices-file-zfs-zvols/` (README; its logs are in the isolation folder) | finder `finding-03/report.md`, `raw/logs/07`, `09`, `10`, `12b`; verifier `verdicts.json` (checked against the lvm2 configuration, not rerun) |
| 04 | the storage driver keeps some properties of a dataset it adopts | confirmed, no security impact by itself (an administrator has to prepare the dataset first) | `bug:low` | audit page | `proofs/QubesOS__qubes-core-admin__zfs-pool-container-properties/` | finder `finding-04/report.md`, `raw/logs/06`, `10`, `10b`, `10c`; verifier `tracker-notes.md`, driver source at `54618967` |
| 05 | ZFS units and `cryptsetup.target` form an ordering cycle at boot | confirmed in four boots | `bug:low` | audit page | `proofs/QubesOS__qubes-core-admin-linux__zfs-units-cryptsetup-ordering-cycle/` | finder `finding-05/report.md`, `raw/logs/12b`; verifier `logs/07-*`, `12`, `12b` |
| clean | twelve isolation checks (ten in the default configuration, two with one setting changed), three narrowed claims about `zpool import`, two checks that are not conclusive | n/a | | audit page, section "Checked and found clean" | `proofs/QubesOS__qubes-core-admin__zfs-pool-isolation-checks/` | finder `covered-clean.md`, `raw/logs/00` to `12c`; verifier `tracker-notes.md` |

The verdicts are those of the verifier's `verdicts.json` (02 confirmed `sec:mid`; 01 downgraded `bug:low`; 03 a variant of #11413, `sec:low`; 04 and 05 confirmed `bug:low`). Where the verifier corrected the finder, the pages follow the verifier and say so (audit page, "Corrections to the first report").

## Duplicates and submissions

- `docs/submissions.md` on the lab host (checked 15 Dec after 13:30 UTC) and the GitHub snapshot (`taken_at` 2026-12-15T13:08:50Z, 238 items) have no item about `zpool import` or ZFS pools. QubesOS/qubes-issues#11413 is ours (submissions.md line 66), and finding 03 links to it instead of filing anything.
- The only queue item for finding 02, `JUDGE-QUEUE/items/EXP-U49-ver-zpool-import-qube-volumes.json`, is held: `JUDGE-QUEUE/held/EXP-U49-ver-zpool-import-qube-volumes.md` (orchestrator, 14 Dec 15:21 UTC) says "superseded by EXP-U49-02-FABLE ... Never post this item." The lane EXP-U49-02-FABLE holds only `PLAN.md` and `CONTEXT.md` (14 Dec 16:22), with empty output folders and no STATUS. This lane prepared no upstream item.
- Existing tracker records are linked, not copied: `proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file/` (#11413) and `proofs/QubesOS__qubes-core-admin__zfs-remove-empty-parent/` (QubesOS/qubes-issues#9855, the leftover `.exported` dataset seen in the isolation run).
- Advisory number 76 is free on `b0a401bc` (the folder ends at 65) and claimed by no other publishing lane on aws2 or the lab host (66 and 67 by FINDINGS-EXP-U41, 68 by FINDINGS-EXP-U38, 75 by FINDINGS-EXP-U46).

## For the publisher

- Publish `docs.patch` only. The verifier's folders `EXP-U49-ver/proof-for-publish/QubesOS__qubes-issues__zpool-import-qube-volumes/` and `.../QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/` have the same names as two folders in this patch. The folders in this patch replace them: they carry the same second-lab logs, scrubbed, one copy each, with READMEs written for the tracker. The verifier's folders were written for the held issue and must not be published on their own.
- The patch adds files only; it edits no index page. The documentation lanes add the links from `README.md` and `advisories/README.md`.
- `git apply` warns about trailing whitespace (5 warnings shown). Every such line is copied verbatim: from the logs, from one published script, and three quoted log lines inside code blocks of two READMEs. Those lines must stay as they are.

## Not published, and why

- Scripts that changed dom0 or wrote test data: ZFS install, pool and image building, writing images into qubes, the forced `zvol_id` failure, helper edits, prototype installs (`13`, `13b`, which also replaced the sudo configuration), lifecycle runs, reboot preparation, the helpers `obs.sh` (switches the LVM devices file off for two commands) and `audit.sh` (changes audit rules), and `02-check-updates.sh` (queries repositories). The published scripts only print state.
- Logs that add nothing a page relies on. First lab: `01`, `03` and `04` hold only a note from the agent's tool that the job went to the background, `05` only the job start and a domain list, `12-reboot-1` and `14-teardown-cleanup` record host-side steps and name the host, and `13c-lvm-control-and-tc01` is a regression run with the unreviewed prototypes installed. Second lab: `01-net-and-update` (packages before the update; the update transcript `dom0-update.log` is published), `03-zfs-install` (a package list; the install transcript `dom0-zfs-install.log` is published), `05a-fix-timeout` (stopped the planting script and set the qrexec timeout of the two test qubes to 600 s), the two `10z-cleanup` logs, and the host logs, which name the host (except `13-throttle.log`, which is published). No claim on any page rests on these files: `check_excerpts.py` and the claim index find every cited line in the published files.
- The renaming tool `patch-zfs-label.py`, the test images, the prototype patches of findings 01, 02 and 04 and the OpenZFS draft: none was reviewed, and the run that tested three of them prints `0 leaked!` above a line that reports one volume (audit page, "Corrections to the first report").
- The finder's reports and the verifier's held issue text: they are summaries, and the pages are written from the logs.

## Checks

All of these were run again on 15 Dec at `b0a401bc`, after the last edit of the pages (the answers to round 5).

| Check | Result |
|---|---|
| `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` on the eight pages (`--sec` on the advisory) | exit 0 on every page, 0 FAIL. One WARN per page: `S6 long_sentence` on the `Models used:` line. Kept, because AGENTS.md rule 4 prescribes that line as one plain line before `Written with AI assistance.` |
| `render_md.py --check --repo-root <clone>` on the eight pages | 0 errors, 0 warnings on every page (links, anchors, alt text). Desktop and phone renders, light and dark, were looked at on 15 Dec before round 3 and after round 4 (`render/`, `tmp/render-*`), and the advisory again after the last edit (`tmp/render-adv-r6/`, desktop light and phone dark crops of the changed section). The advisory's tables fit a 390 px phone; verbatim traces, the workaround's second command and the wider reference tables scroll sideways there, as code blocks do |
| quoted lines (`check_excerpts.py`) | every line in a code block that quotes a log is in a published file; the four command lines of the advisory (`rpm -q zfs`, the workaround and the verify command) are instructions for the reader |
| claim index (`make_evidence4.py`, `EVIDENCE.md`) | 110 claims, each found at a line of a published file, 0 missing |
| `git apply --cached --check docs.patch` on a clean index of `b0a401bc` | exit 0; 53 files, 6806 insertions |
| scrub scan of all 53 files for lab host names, lane names, lab paths, instance IDs and addresses | one false hit, the package version `0.7.2.2` |
| facts re-checked on 15 Dec by the previous run | OpenZFS import search at tags zfs-2.4.4 and zfs-2.4.5 on GitHub (libzutil files identical); `overlay` and `cachefile` in the 2.4.4 manual; the QSB-078 quote; three command paths on a bare-metal Qubes OS 4.3.2 dom0 (read-only `ls`, 10:27 UTC) |

## Council

Item `FINDINGS-EXP-U49`, files in `/srv/lanes/council/FINDINGS-EXP-U49/` on aws2 and `COUNCIL/FINDINGS-EXP-U49/` on the lab host. Every round has `SUMMARY.md` and `RESPONSES.md`.

| Round | Kind | Critics that answered (actual model) | Result | Answers |
|---|---|---|---|---|
| 1 | plan | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking, 10 points | `round-1/RESPONSES.md`, choice recorded in `PLAN.md` |
| 2 | prose | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (with Neon answering part of the Carbon slot); the Opus 5.5 slot gave no verdict | blocking, 21 points | `round-2/RESPONSES.md` |
| 3 | prose | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon; the Fable 5.2 slot ran on Opus 5.5 and gave no verdict | blocking, 14 points | `round-3/RESPONSES.md` |
| 4 | prose | GPT 6.3 Astra (3 blocking), Gemini 4 Neon and Gemini 4 Carbon (ready after non-blocking changes); the Fable 5.2 slot gave no verdict | blocking, 3 points | `round-4/RESPONSES.md` |
| 5, first run (arbiter, `--question`) | prose | GPT 6.3 Astra (ready after non-blocking changes, nothing blocking); both Gemini critics stopped after 7 to 8 s | incomplete | `round-5-incomplete-1/RESPONSES.md` |
| 5, second run | prose | none: all three stopped after 7 to 8 s (a launch failure; two other lanes lost their critics the same way at 12:05 and 12:15 UTC) | incomplete | `round-5-incomplete-2/RESPONSES.md` |
| 5, third run | prose | GPT 6.3 Astra and Gemini 4 Neon, both "ready after the non-blocking changes", nothing blocking, all three round-4 points settled; Gemini 4 Carbon gave no answer (842 s) | clean | `round-5/RESPONSES.md`: two precision fixes (the advisory's "possibly compromised" advice now covers an import that mounted filesystems; the import record no longer counts the throttle log among logs with a shorter header) and three wording fixes, eight lines on four pages |
| 6 (confirmation of the eight lines changed after round 5) | prose | GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, all "ready", nothing blocking; each confirmed the eight lines against the logs | clean (3 valid critiques, 0 blocking points) | `round-6/RESPONSES.md`: the optional remarks of Neon and Carbon kept, as all three critics advised; no change after the round |

The last round, 6, reviewed exactly the delivered `docs.patch` (SHA-256 `1c71f97e...`; `cmp` with `round-6/inputs/docs.patch` is identical). The choice after each round is recorded at the end of `PLAN.md`.

## Models per step

Counts are assistant messages (`message_end` events) in this lane's transcripts.

| Step | Model | Source |
|---|---|---|
| finding (EXP-U49, 14 Dec) | Claude Fable 5.2 for the lab boot, the ZFS install, the setup steps `00` to `06` and the first source notes; then Gemini 4 Neon and Gemini 4 Carbon for the experiments `07` to `13b`, the source cross-checks, the prototypes and the write-up | the finder's `SUMMARY.md`, "Environment and model attribution"; its transcript is on neither aws2 nor the lab host, so this rests on that summary |
| verification (EXP-U49-ver, 14 Dec) | Claude Opus 5.5 for every step | the verifier's `SUMMARY.md`, line 3 ("`out.jsonl` on aws2 lists only that model"); that transcript is no longer on aws2 |
| plan and first drafts of the eight pages (this lane, 14 Dec 20:00 to 21:22 UTC) | Claude Fable 5.2 | `attempt-1/out.jsonl`: 151 messages; it wrote the page files |
| short fallback turns (14 Dec 21:23 to 21:25 UTC) | Claude Opus 5.5 | `attempt-1/out.jsonl`: 5 messages; no page edit |
| internal decisions on the round-2 points (14 Dec 21:26 to 22:10 UTC) | GPT 6.3 Astra, as refusal fallback | `attempt-1/out.jsonl`: 107 messages; its only file edits were `NOTES.md` and the decision table in `round-2/RESPONSES.md`; no page text |
| reading the state (15 Dec) | Claude Fable 5.1, which then declined | `attempt-2/out.jsonl`: 33 messages (29 direct, 4 over the ai-gateway route); no file written in the tracker |
| every revision of the eight pages after round 2, the evidence layout, the evidence index, the author's answers in `round-2/RESPONSES.md` ("Author's changes") and in rounds 3 to 6, this summary | Claude Opus 5.5 | `attempt-2/out.jsonl`: 224 messages (52 direct, 172 over the ai-gateway route); this session (15 Dec from 13:27 UTC): 64 messages direct, then at least 39 over the ai-gateway route after a provider failure at 14:30 UTC; it wrote the eight-line revision after round 5, over the ai-gateway route |
| review | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 (round 1 only) | the council table above |
| tests | none run by this lane | it re-read the logs, the OpenZFS source at the tags on GitHub, and three command paths on a bare-metal Qubes OS 4.3.2 dom0 (read-only `ls`) |

The pages' model line agrees with this table: "finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon, verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5."
