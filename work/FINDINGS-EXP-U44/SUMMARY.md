# FINDINGS-EXP-U44: the CTAP and U2F proxy audit, published in the tracker

`docs.patch` adds the audit EXP-U44 (first pass) and EXP-U44-ver (second pass) to faycalbaklouti/qubes-os-security-lab: one audit notes page and five proof folders, 38 new files, 5,043 lines, no change to an existing file. It applies to tracker `111b0fc553e99d21d064cabdad76f6f4c118af98` (BASE.txt; checked with `git apply --cached --check` against that tree on 15 Dec), and also to `28c8ea2cf204084abcc145dae51f1f3349149e82`, the lab host tracker's head at 15:13 UTC (same check, exit 0). FILES.txt lists the files. Its SHA-256 is `40e2dac5deeda7ce3515db5a793d43c40079fc8896f56b253ef63f995ed99458`, byte for byte the artifact of the clean council round 7.

No finding is a security issue after the second pass, so the patch has no advisory page. Nothing was queued, posted or mailed.

## Pages

| Page | What it holds |
|---|---|
| `docs/audits/exp-u44-2026-12-14.md` | The audit notes: result, the check and workaround for the PIN service, what was audited and how, every finding with verdict and tag, the second pass's corrections, what was checked and found clean, the open upstream issues seen in the runs, earlier tracker pages, not tested |
| `proofs/QubesOS__qubes-app-u2f__clientpin-and-request-size/` | Finding 1 (1a PIN commands, 1b request size and empty request), with "Am I affected" and the tested change |
| `proofs/QubesOS__qubes-app-u2f__proxy-and-parser-errors/` | Finding 2 (four error-handling bugs), with the tested change |
| `proofs/QubesOS__qubes-desktop-linux-manager__global-config-ctap-policy/` | Finding 3 (3a to 3d, Global Config on `main`), with a headless run of the real handler class |
| `proofs/QubesOS__qubes-app-u2f__two-keys-register-wait/` | Finding 4 (two keys) |
| `proofs/QubesOS__qubes-app-u2f__access-control-and-key-handle-scoping/` | The checks that held, the software key and all client scripts |

## Every finding

The second pass's verdict is the one the pages state; where it corrected the first pass, the notes page says so in "What the second pass corrected".

| Finding | Verdict on the pages | Tag | Where it went | Page | Source files |
|---|---|---|---|---|---|
| 1a. A qube allowed `ctap.ClientPin` can set a PIN on a key without one, change a PIN it knows, and spend the retries (three each time the key is plugged in) | Downgraded from medium (first pass) to low: a maintainer removed the `security` label on QubesOS/qubes-issues#11131 ("only about the security of external hardware keys"); changing the PIN needs the current PIN (second pass, `0x31` with a wrong one) | `bug:low` | Tracker only. Duplicate of https://github.com/QubesOS/qubes-issues/issues/11131 with the fix https://github.com/QubesOS/qubes-app-u2f/pull/44 (both by others) | clientpin-and-request-size, notes row 1a | EXP-U44 `findings.json` finding-01, `finding-01/report.md`, `logs/test4_clientpin_and_modinfo.log`, `three_arm_*.log`, `pytest_before_after.log`; EXP-U44-ver `verdicts.json`, `logs/03_finding01_live.log` |
| 1b. The four services read a request of any size (64 MiB in, about 355 MiB peak) and fail on an empty one | Downgraded to low: denial of service by a qube the policy already allows. Both passes measured the size on `ctap.GetInfo` only and sent the empty request to all four (`rc=1` each); the other three read the same way in the source | `bug:low` | Tracker only (non-security, found by code analysis) | clientpin-and-request-size, notes row 1b | EXP-U44 `logs/test5c_rss_real64.log`, `test5_malformed_oversized_twotokens.log`; EXP-U44-ver `logs/03_finding01_live.log` |
| 2. Four error-handling bugs (PIN list not hidden and `KeyError: 6`, CTAP2 parse error unanswered, U2F register `P1=0x00` refused, malformed allow list) | Confirmed live in both passes. Three of four already had a tracker patch (H07, S6); only `P1=0x00` is new (second pass corrected the first). One trigger of the second bug, a register request without `rp.name`, is reported upstream as QubesOS/qubes-issues#11162, and QubesOS/qubes-app-u2f#42 and #43 (by others) make it parse | `bug:low` | Tracker only | proxy-and-parser-errors, notes row 2 | EXP-U44 finding-02, `logs/test123_allowed_denied_scoping.log`, `three_arm_part2c_and_f2.log`; EXP-U44-ver `logs/02_clean_and_scoping.log`, `logs/04_finding02_live.log` |
| 3a. Global Config on `main` writes `ctap.ClientPin * <qube> <USB qube> allow` | Both passes rated it a bug. The pages list it as a design note: commit `a8d226d` intends the rule, its tests expect it, and QubesOS/qubes-issues#8604 asked for it (council round 2, D4.5). It removes the default the project lead described on #11131 | `feat:low` | Tracker only (in no release) | global-config-ctap-policy, notes row 3a | EXP-U44 finding-03; EXP-U44-ver `logs/01_env_and_f03.log`; this lane's `logs/global-config-check.txt` |
| 3b. The U2F tab lists `@anyvm` rules for the info and PIN services as errors (its own "U2F off" file, deny rules for single PIN commands) | Found by the second pass, confirmed by this lane's run of the real class | `bug:low` | Tracker only | global-config-ctap-policy, notes row 3b | EXP-U44-ver `logs/01_env_and_f03.log` section 3; `logs/global-config-check.txt` |
| 3c. "U2F off" denies `+u2f.Register`, which nothing registers | Confirmed, no effect (the default policy denies every argument) | `bug:low` | Tracker only | global-config-ctap-policy, notes row 3c | source of v4.3.26 and `364dc8a` |
| 3d. On `main`, the conflict check skips the two new services | Confirmed from source only | `bug:low` | Tracker only | global-config-ctap-policy, notes row 3d | source of `364dc8a` |
| 4. With two keys, a registration waits for the slower key and its credential is discarded | Confirmed live in both passes; "no cancel is sent" is from source only (second pass) | `bug:low` | Tracker only | two-keys-register-wait, notes row 4 | EXP-U44 finding-04, `logs/test5cd_oversized_and_twotokens.log`; EXP-U44-ver `logs/05_finding04_live.log` |
| Checks that held (unpermitted qube refused, per-credential scoping incl. QSB-120 cases, wrong-service and forbidden CTAP2 commands refused, no shell injection, self-targeting proxy refused, qubes-python-fido2 packaging clean) | Held in both passes | - | Tracker only | access-control-and-key-handle-scoping, notes "Checked and found clean" | EXP-U44 `covered-clean.md`, `logs/test123_allowed_denied_scoping.log`; EXP-U44-ver `logs/02_clean_and_scoping.log`, `logs/07_cleanup_perf3bm.log` (published as `07_cleanup.log`) |
| Seven open upstream issues tried (#11302, #11208, #11162, #11131, #10981, #9001, #8847) | Five showed the symptom of the issue; for #11208 the runs show the PIN token request failing at the key, not the Chromium timeout, and for #8847 one part only (no browser was run) | - | Notes table only; nothing posted | notes "Open upstream issues seen in the runs" | EXP-U44 `triage.md`, the logs named in the table |

No finding was refuted: the verifier's `verdicts.json` has one downgraded and three confirmed findings. Claims narrowed by this lane against the raw logs, on top of the second pass: a qube alone takes the retries from eight to five (zero needed two replugs); the first pass tried seven of the fourteen open issues with the proxy's label, not all; five of those seven showed the symptom of the issue, not six (#11208 is a Chromium timeout, and the runs show a request failing at the key); the credentials of the two-key test were not discoverable, so a hardware key would normally keep nothing (not tested); 3a is a design note; Global Config 4.3.26 was installed, not opened, so its rows rest on the source of the tag; the `0x36` result shows a CTAP2 registration refused without a PIN (a U2F registration on the same PIN key worked, `three_arm_part2c_and_f2.log` line 65), not one under a denied policy; the request size was measured on one service, not four; the bugs of finding 2 are not all unreported, since #11162 covers one trigger of the second; the refused `P1=0x00` registration is new, not a known problem (council round 5).

## For the documentation lanes

Advisory 25 (`advisories/02-outside-threat-model-worth-fixing/25-LOW-qvm-template-u2f-and-defense-in-depth.md`) and `audit/tcb/historical-qsb-gap-components.md` (finding 04) call the PIN commands medium and state the PIN change without its precondition. This patch doesn't edit them (the brief forbids edits to existing pages). Please add the link to `proofs/QubesOS__qubes-app-u2f__clientpin-and-request-size/README.md`, the precondition (the current PIN), and the low rating with the maintainers' reason. The README, advisories index and other index pages need the links to the new notes page and proof folders.

Seven wording points of the clean council round 7 were not applied, so that the published text stays the reviewed one (details in `round-7/RESPONSES.md`). Please apply them with your next change to these pages:

| Page | Now | Rewrite |
|---|---|---|
| notes, line 7 | "without attaching the key to that qube" | "without attaching the key to the qube that uses it" |
| notes, line 87 | "It did create one, and no policy file has it." | "It did create one, and `60-registered-arguments.policy` has no line for it." |
| two-key, line 3 | "and no policy file has it" | "and `60-registered-arguments.policy` has no line for it" |
| PIN, line 76 | "If a line allows a qube, that qube can do what this page shows." | "If one of these lines allows a qube and no rule before it denies the call, that qube can do what this page shows." |
| notes, line 90 | "The corrections above narrow claims, lower ratings, and fix wrong statements." | delete; "No finding was refuted." stays |
| access, line 25 | "a block of requests that has two PIN requests which the proxy passes on" | "a block of requests that includes two PIN requests that the proxy passes on" |
| PIN, line 94 | "It reads at most 7610 bytes of a request" | optional: add "and refuses a request longer than 7609 bytes" |
| PIN, line 227 | "the second pass's check of the patch files" | optional: "the check of the patch files in the second pass" |

## Duplicate and submission check

No item of ours covers this audit's findings. `docs/submissions.md` at tracker `111b0fc5` (refreshed 15 Dec 12:53 UTC) and every JUDGE-QUEUE folder (items, claimed, done, held, held-released, prejudge, verdicts) have no match for `u2f`, `ctap` or `fido`. In GITHUB-SNAPSHOT (taken 15 Dec 13:08 UTC, 238 items) only two items mention `u2f`, both ours and both about qrexec's argument registration on `main`, where `u2f.Authenticate` is the example service: https://github.com/QubesOS/qubes-issues/issues/11378 and https://github.com/QubesOS/qubes-core-qrexec/pull/262 (`[bug:mid]`, token checks and file mode in `policy.RegisterArgument`). No EXP-U44 finding is about that. The PIN part is upstream as QubesOS/qubes-issues#11131 with QubesOS/qubes-app-u2f#44, both by others: duplicate of https://github.com/QubesOS/qubes-app-u2f/pull/44. Everything else is non-security and stays in the tracker under the 14 Dec decision.

## Checks

- `render_md.py --check` on all six pages: 0 errors, 0 warnings (last run after the round-5 changes, which is the reviewed text). Desktop and phone renders made; the phone renders of the findings table and the proxy-errors steps were looked at, and all 14 tables fit the 390 px view.
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` on all six pages: 0 FAIL. The one WARN per page is S6 on the `Models used:` line: the disclosure rule requires that trailer on one line, so it stays. The `[low]` INFO items were read; the passives they list have the topic as subject (S3 allows that), and the one S2 INFO on the proxy-errors page ("The `KeyError` for the entry without an ID") names the topic of its sentence.
- Every round-4 and round-5 point was checked against the published logs or the source before the change (files and lines are in the round's RESPONSES.md). Earlier checks still hold: every `text` block on the pages appears verbatim in a published log, except two blocks of the access page that the page presents as a setup summary and an example policy; every cited log line and count was checked on 15 Dec. The 32 logs, scripts and tested diffs are byte for byte the same as in round 3.
- Scrub scan of all 38 files for host names, lab qube names, lane names, addresses and instance IDs (attempt 4): no hit (only `127.0.0.1` in the WebAuthn test script and a spec section number in a diff comment). This session changed only the six pages and added no names.
- The tracker moved from `da82577` to `111b0fc` during the lane (9 commits, none on a path of this patch). A fast-forward of the clone stopped on an LFS download; the clone was reset to `111b0fc` with LFS downloads skipped, and the 38 files were restored from a backup with their SHA-256 sums checked.

## Council

Files: `/srv/lanes/council/FINDINGS-EXP-U44/round-N/` on aws2 and `COUNCIL/FINDINGS-EXP-U44/round-N/` on the lab host, each with PROMPT.md, the critiques, SUMMARY.md (round 2 has none) and RESPONSES.md. The skill allows four ordinary rounds and then one arbiter round with `--question`; rounds 5 and 6 of that arbiter round were incomplete, so round 7 repeated it.

| Round | Kind | Valid critiques (blocking points) | Not done | Result |
|---|---|---|---|---|
| 1 | plan, author Claude Fable 5.2 | GPT 6.3 Astra (4), Gemini 4 Neon (4), Claude Opus 5.5 (2) | - | blocking, 10; choice 1A, 2B, 4C |
| 2 | prose, author Claude Fable 5.2 | Gemini 4 Neon (4), Claude Opus 5.5 (1) | GPT 6.3 Astra and Gemini 4 Carbon (error turns) | no SUMMARY.md: the run stopped with the lane session, 14 Dec 22:03 UTC |
| 3 | prose, author Claude Opus 5.5 | GPT 6.3 Astra (5), Gemini 4 Neon (0), the Fable 5.2 slot answered by Claude Opus 5.5 (1), the author's own model, so not independent | - | blocking, 6 |
| 4 | prose, author Claude Opus 5.5 | GPT 6.3 Astra (3), Gemini 4 Neon (4) | Gemini 4 Carbon (timeout) | blocking, 7 |
| 5 | prose, arbiter round with `--question` | Gemini 4 Neon (1) | GPT 6.3 Astra (no text after 81 s), Gemini 4 Carbon (timeout) | incomplete |
| 6 | prose, arbiter round repeated | none | all three (timeout; aws2 load 31, 46 critic sessions) | incomplete |
| 7 | prose, arbiter round repeated, lighter context | GPT 6.3 Astra (0, "ready after the non-blocking changes"), Gemini 4 Neon (0, "ready") | Gemini 4 Carbon (timeout) | clean |

Every point of every round is answered in that round's RESPONSES.md: accepted and changed, or for round 7 recorded for the documentation lane (table above). The last round's artifact is the shipped `docs.patch` (same SHA-256).

## Models per step

| Step | Model | Source of this record |
|---|---|---|
| Finding and tested patches (first pass, EXP-U44) | Claude Opus 5.5 | The second pass's `verdicts.json` (`audited_lane_model`). The first pass's transcript is on neither aws2 nor the lab host, so this is not checked against a transcript |
| Verification, and finding 3b (second pass, EXP-U44-ver) | Gemini 4 Neon (ai-gateway, xhigh), 0 refusals | Its own `verdicts.json` and SUMMARY.md; transcript not found either |
| This lane's own checks (repository versions, the Global Config headless run, the patch apply check) | Claude Fable 5.2 | Lane attempt 1 transcript (anthropic and ai-gateway-anthropic routes) |
| Text of the pages | Claude Fable 5.2 (attempts 1 and 2), Claude Fable 5.1 (attempt 3, round-2 fixes), Claude Opus 5.5 (attempt 5: the retries sentence, the round-3 changes, the model lines; attempt 6: the round-4 and round-5 changes) | Lane transcripts, counted per assistant message: attempt 6 (`out.jsonl` of this session) has 96 assistant turns, all `anthropic/claude-opus-5-5`, and 2 error turns; no Gemini or other non-Anthropic turn wrote anything |
| Council answers (rounds 2 to 7) and this SUMMARY.md | Claude Opus 5.5 | Attempts 5 and 6 |
| Council critics | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (valid answers; see "Council"); Gemini 4 Carbon never gave a valid answer | `council.py` SUMMARY.md of each round (`actual` model column) |

The `Models used:` lines on the six pages name the same reviewers (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5) and writers (Claude Fable 5.2, Claude Fable 5.1, Claude Opus 5.5); rounds 4 to 7 added no new model with a valid answer, so the lines stay as reviewed.

Lab use: this lane started no VM, no lab job and no package swap; nothing to remove. The local tracker clone is deleted at the end.
