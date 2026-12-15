# FINDINGS-EXP-U40: tracker pages for the audit of the Debian 13, minimal and GNOME templates

The audit EXP-U40 found no security issue, so this lane wrote no advisory page. `docs.patch` adds one audit notes page and seven proof folders to the tracker: every finding with its verdict, the refuted claim with the reason, the earlier results rerun on Debian 13, and what was checked and found clean. Nothing was pushed, posted or mailed, and nothing is queued for a judge: there is no security fix and no reply owed.

## The patch

| | |
|---|---|
| Base | tracker `a532617aa5c2886a511ffa55e0b79f2efa5f55a8` (BASE.txt), the head at 15:20 UTC on 15 Dec. The pages were written on `078ae753`; the checkout was moved by fast-forward to `dc221b98` and then to `a532617a`, and none of the files that changed upstream in between is one of the 233 files here. |
| Files | 233 new files, listed in FILES.txt; no existing file is changed, moved or renamed |
| Size | 41,670 added lines, 2,575,560 bytes, sha256 `5d8769b08704943353443217ba1f21aa30e23938f70d53c0ce6b68b0bbff5c0d` |
| Apply with | `git apply docs.patch` (it holds one binary hunk, see below) |

`proofs/QubesOS__templates__debian-minimal-gnome-comparison/logs/unpacker-confinement.log` holds two NUL bytes. They end the SELinux labels that the test read from `/proc`, and the original log has them too. Git treats the file as binary, so the patch was made with `git diff --binary`, and `patch(1)` can't apply it. `git apply` warns about 393 lines with trailing whitespace; those are raw log lines kept byte for byte, so the gate must not run `--whitespace=fix`. A test apply on an index built from the base tree (`git apply --cached --check`, then `git apply --cached`) gave 233 blobs identical to the lane's files (0 mismatched); an earlier apply on a fresh clone at `dc221b98` gave the same. The eight pages in the patch are byte for byte the artifact of council round 8.

No index page was edited. Links the documentation lanes can add:

- `README.md`, `proofs/README.md` and the docs index: the audit page `docs/audits/exp-u40-2026-12-14.md` (the tracker had no `docs/audits/` folder) and the seven folders below.
- Back-links to the Debian reruns (`proofs/QubesOS__templates__debian13-reruns/`) from `proofs/QubesOS__qubes-core-agent-linux__qubes-open-desktop-entry/`, `proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/`, `proofs/QubesOS__qubes-core-admin__expire-on-resume/` (not rerun, with the reason) and `docs/not-sent-accounting-2026-12-12.md` (the two IPv6 limits stay at their maximum on Debian too).

## Findings

The second run (EXP-U40-ver, Gemini 4 Neon) wins where it disagrees with the first (EXP-U40, Claude Opus 5.5), and the pages say so. Sources are on the lab host under `R/` = `/srv/qubes-lab/runs/completion-20261212/`.

| Finding | Verdict | Tag | Where it went | Page | Sources |
|---|---|---|---|---|---|
| 01: a Debian 13 qube can't copy a file with one of 640 Unicode 15.1/16.0 characters in its name to a Fedora 44 qube (the Debian build regenerates the `libqubes-pure` table from ICU 76) | confirmed by both runs; tested two-line `debian/rules` change (three build arms, live copy before and after) | `bug:low` | tracker only | `proofs/QubesOS__qubes-linux-utils__debian13-file-name-allowlist/README.md` | `EXP-U40/finding-01/` (`poc/`, `patch/`), `EXP-U40/reruns/misc/misc-run.log`; `EXP-U40-ver/logs/verify_134.log`, `f01-enum-summary.json`, `trixie-container-verify.log` |
| 02a: the Debian package of `qubes-gnome-software-plugin` is `Architecture: all` with an x86-64 library, unversioned `Depends:`, six lintian errors; none of nine R4.3 repository indices ships it | confirmed by both runs | `bug:low` | tracker only | `proofs/QubesOS__qubes-gnome-software-plugin__debian-package-and-quit-on-close/README.md` | `EXP-U40/finding-02/poc/`; `EXP-U40-ver/logs/trixie-container-verify.log`, `repo-and-dup-check.log` |
| 02b: first-run claim that on Debian 13 the plugin never quits GNOME Software when its window closes | refuted by the second run: a close request to the visible window ends GNOME Software with the plugin and not without it (three conditions); the first run's helper probably hit an unmapped 1x1 window (its log doesn't record which) | none | tracker only, shown as refuted | same page | `EXP-U40/scripts/closewin.py`, `EXP-U40/flatpak/` step 8; `EXP-U40-ver/logs/verify_f02_live.log`, `verify_f02_ab.log` |
| 03: only Debian templates set `drop_unsolicited_na=1` (`80-qubes.conf` is installed by the Debian install target only) | confirmed by both runs; no security impact shown | `bug:low` | tracker only | `proofs/QubesOS__qubes-core-agent-linux__drop-unsolicited-na-debian-only/README.md` | `EXP-U40-ver/logs/verify_134.log`; `EXP-U40/reruns/net/walk-diff.txt`; package comparison rerun by this lane |
| 04: one desktop file with invalid UTF-8 stops the menu updates a qube starts (`UnicodeDecodeError` in dom0 `receive.py`) | confirmed by both runs | `bug:low` | tracker only | `proofs/QubesOS__qubes-desktop-linux-common__appmenus-invalid-utf8/README.md` | `EXP-U40/finding-04/poc/`; `EXP-U40-ver/logs/verify_134.log` |
| Earlier results rerun on Debian 13 (desktop entry over `qubes.OpenInVM` and qubes-core-agent-linux#715, the firewall-start leak and its `Requires=` drop-in, the two IPv6 limits, the qrexec client hang; ten of our qubes-core-agent-linux PRs as Debian packages) | same as on Fedora 44; the suspend/expiry result not rerun (dom0 decides rule expiry) | none new | tracker only | `proofs/QubesOS__templates__debian13-reruns/README.md` | `EXP-U40/reruns/` (`net/`, `openinvm/`, `misc/`, `runner.log`), `EXP-U40/poc/pr-debs/`; `EXP-U40-ver/logs/verify_134.log` |
| Template comparison (inventories, access control, handlers, package files, minimal templates as firewall qubes) | clean; the minimal-template traffic test is inconclusive | none | tracker only | `proofs/QubesOS__templates__debian-minimal-gnome-comparison/README.md` | `EXP-U40/inventory/fresh/`, `EXP-U40/lab/`, `EXP-U40/difference-tables.md`, `EXP-U40/scripts/`; package comparisons rerun by this lane |
| Flatpak and GNOME Software in templates (updates proxy, OSTree signatures, menu filter, icons) | clean | none | tracker only | `proofs/QubesOS__templates__flatpak-and-gnome-software/README.md` | `EXP-U40/flatpak/` |

Claims of the first run that no log shows, so no page claims them: dom0 keeping a generic icon twice after a failed first icon fetch, the mounts in a qube with PR #709, the content of the dom0 menu entry of the plain Flatpak application, and a first count of the agent package files (replaced by a rerun on the published packages). The audit page names all four. The first run's `proof-for-publish/` folders were not published as they were: the second run held `exp-u40-02` because of the refuted claim, and all seven folders were written new from the raw logs.

Duplicate check (15 Dec, about 13:25 UTC, repeated for the proof folders at 15:20): `docs/submissions.md` at tracker `dc221b98` (unchanged at `a532617a`) and the judge queue (items, claimed, done, held) have nothing from this audit; the nearest entries (qubes-core-agent-linux#705 on forwarding, qubes-desktop-linux-common#83 and #84, qubes-issues#11324 on icons) are other problems. The tracker has no `docs/audits/` folder and no proof folder or docs page for these topics, also at `a532617a`. Since 15 Dec the tracker's `work/` folder mirrors the lab run directory, including the raw EXP-U40 and EXP-U40-ver lane folders and this lane's council rounds; it is a raw mirror, not a proof folder, so the seven curated folders don't duplicate a record (see Follow-ups). All ten qubes-core-agent-linux PRs the pages mention (#703, #704, #705, #707, #709, #710, #711, #712, #714, #715) and qubes-core-admin#1036 are ours and still listed as open in the GitHub snapshot of 15 Dec 13:08 UTC.

## Scrubbing

The build replaced lab host names, lane and audit IDs, test qube prefixes and short tags with names of the same length, in byte dumps too (counts in `work/build-report.json` in the lane folder on aws2). Scans of all 233 files on 15 Dec, repeated on the final files at about 15:23 UTC: the 33 earlier patterns (lab hosts and aliases, lane and audit IDs, qube prefixes, AWS instance IDs and host names, private and lab IP addresses, tokens, private keys) give one hit, the `sort -k1,1` option in a script; the current address and name of each of the 12 host aliases in the ssh configuration give none beyond the words `dom0` and `127.0.0.1`; no public IPv4 address appears outside package version strings. What remains are generic work paths such as `/root/e2e/audit` and log headers like "standing nested Qubes OS 4.3.2 lab", which name no host.

## Checks

- `render_md.py --check`: 0 errors, 0 warnings on all eight pages (links, anchors, alt text, table widths). All eight final pages rendered at desktop and phone width in light and dark (`render/` in the lane folder on aws2); the audit page, the comparison and the reruns record were looked at. On a phone the wider tables scroll sideways, as on GitHub.
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures on all eight pages. One WARN is left on each page: S6 `long_sentence` on the `Models used:` line. That line keeps the trailer form of qubes-description-quality D2.1 (one line, every step and model), so it stays one sentence.
- Test apply: see "The patch".

## Council

| Round | Kind | Critics (actual models) | Result | Answers |
|---|---|---|---|---|
| 1 | plan | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking, 10 points | `round-1/RESPONSES.md` (all accepted into PLAN.md) |
| 2 | prose | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 in the Fable 5.2 slot | blocking, 29 points | `round-2/RESPONSES.md`: 28 fixed, 1 fixed in part with the reason, 1 non-blocking point rejected (the brief fixes the page path) |
| 3 | prose | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (spare; the Fable 5.2 slot ended without an answer) | blocking, 7 points | `round-3/RESPONSES.md`: all 7 fixed, all non-blocking points fixed |
| 4 | prose | GPT 6.3 Astra (Gemini 4 Neon ended after 7 s without an answer, Gemini 4 Carbon stopped at 900 s) | incomplete, 3 blocking points | `round-4/RESPONSES.md`: all 3 fixed, all non-blocking points fixed |
| 5 | prose, rerun of round 4 | GPT 6.3 Astra (Gemini 4 Neon and Gemini 4 Carbon both stopped at 900 s) | incomplete, 3 blocking points | `round-5/RESPONSES.md`: all 3 fixed, all non-blocking points fixed (one another way, with the reason) |
| 6 | prose, rerun of round 4 with lighter inputs | GPT 6.3 Astra (Gemini 4 Neon and Gemini 4 Carbon ended without a critique) | incomplete, 3 blocking points | `round-6/RESPONSES.md`: all 3 fixed, both non-blocking points fixed, one more of the same kind found and fixed |
| 7 | prose, the fourth complete round | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | blocking, 1 point (GPT); Neon "ready after the non-blocking changes", Carbon "ready" | `round-7/RESPONSES.md`: the point fixed; non-blocking points fixed, one kept with its evidence, one out of scope (see Follow-ups) |
| 8 | prose, arbiter round | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | **clean**, 0 blocking points (GPT "ready after the non-blocking changes", Neon and Carbon "ready") | `round-8/RESPONSES.md`: all three agreed with the two kept decisions; six optional points not applied, so the pages stay the round's artifact byte for byte (Follow-ups) |

Round folders: `/srv/lanes/council/FINDINGS-EXP-U40/round-N/` on aws2 and `COUNCIL/FINDINGS-EXP-U40/round-N/` in the lab run dir. Rounds 5 and 6 ran round 4 again, because an incomplete round doesn't count. Up to round 5 each critic got the full 2.5 MB docs.patch, and the prompt tells a critic to read every listed file; both Gemini critics ran out of time on it in rounds 4 and 5. In round 6 the critics got the eight pages, the answers and `EVIDENCE.md` (the exact log lines behind each point, cut with `sed -n`), with the raw files reachable by path; the Gemini critics then ended without a critique. Across all lanes on this host, the council summaries of the 14:00 UTC hour show Gemini 4 Carbon with 55 failures against 2 valid critiques and Gemini 4 Neon with 43 against 14, so the cause was the Gemini route, not these inputs. Round 7 got two files to keep the number of model turns low: `PAGES.md` (the eight pages, checked byte for byte against the checkout) and `ANSWERS.md` (the answers of rounds 4 to 6 with their evidence lines). Between round 4's input and the delivered patch only pages changed, the ones the answers name; every raw log and script is byte-identical. `git diff --shortstat` stayed at 233 files and 41,670 added lines through rounds 4 to 8. Counting only complete rounds, as the council skill does, round 7 was the fourth (after 1, 2 and 3), and round 8 was the one arbiter round the skill allows after it. The plan with its options and the maintainers' preference is `PLAN.md` in this lane dir.

## Models, per step

Counts are assistant messages per transcript; errored turns wrote nothing and are counted separately.

| Step | Model | Source |
|---|---|---|
| Finding, first run (EXP-U40): tests, inventories, reruns, tested patch | Claude Opus 5.5 | `EXP-U40-ver/SUMMARY.md` (1,422 of 1,422 assistant messages); that transcript is no longer on aws2, so this lane couldn't recount it |
| Verification, second run (EXP-U40-ver) | Gemini 4 Neon (ai-gateway, xhigh) | its own `SUMMARY.md`; transcript no longer on aws2 |
| Plan, proof folder build and scrub, page text, package comparisons, issue searches (this lane, attempt 1, 14 Dec) | Claude Fable 5.2 | attempt-1 transcript: 133 messages on `anthropic/claude-fable-5-2` and 55 on the ai-gateway route of the same model; 56 more on those routes and 9 on `anthropic/claude-opus-5-5` ended in an error |
| Attempt 2 (14 to 15 Dec), read only, ended on a full disk | Claude Fable 5.2 | attempt-2 transcript: 14 messages, 9 more ended in an error |
| Verification of the page claims against the logs, two page edits, rescan, render (attempt 3, 15 Dec) | Claude Fable 5.1 | attempt-3 transcript: 66 messages, 20 more ended in an error; the session stopped after 20 errors in a row |
| Revision after the checks and council rounds 2 to 4 (attempt 4, 15 Dec) | Claude Opus 5.5 | attempt-4 transcript: 107 messages on `anthropic/claude-opus-5-5` and 15 on the ai-gateway route of the same model, 25 more ended in an error |
| Fixes of rounds 4 to 7, rebase, checks, council rounds 5 to 8, patch, SUMMARY (attempt 5, this session, 15 Dec) | Claude Opus 5.5 (direct route, from about 14:30 UTC the ai-gateway route of the same model after a provider failure) | this session up to the patch: 117 messages (80 on `anthropic/claude-opus-5-5`, 37 on `ai-gateway-anthropic/claude-opus-5-5`), 17 more ended in an error |
| Council critics | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 | round SUMMARY.md files, "actual" column |

No Gemini or GPT model wrote any page text: none appears in the five writer transcripts. The pages carry this record as their `Models used:` line: "finding by Claude Opus 5.5, verification by Gemini 4 Neon, Claude Fable 5.2 and Claude Fable 5.1, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2, revision by Claude Fable 5.1 and Claude Opus 5.5" (the reruns and Flatpak records say "tests by Claude Opus 5.5" instead of "finding by", the comparison "tests by Claude Opus 5.5 and Claude Fable 5.2", and the file-name record adds "patch by Claude Opus 5.5").

## Follow-ups

- Six optional wording points of council round 8, not applied so the published pages stay the clean round's artifact (`round-8/RESPONSES.md` gives each with its evidence): the reruns title says "Earlier results of this tracker" although one of the four has no record here, and its second paragraph repeats the first sentence (GPT, Neon); the audit page's "none changes the direction of a name" could use the file-name record's wording (GPT); "the Debian start stopped there" could name the runtime (Neon); the reruns record could say that the earlier open-in-qube record already had a Debian script check (Neon); "ordinary letters and digits" could read "letters and decimal digits" (Neon); the comparison's timing sentence could put its main clause first (Carbon). The documentation lane can apply them with its own review.
- The tracker's new `work/` mirror (commit `28c8ea2c`, "work: mirror lab working data") publishes `work/EXP-U40/proof-for-publish/exp-u40-02-gnome-software-plugin/`, whose `report.md` and `poc/gnome-software-plugin-live.txt` still state the refuted quit-on-close claim that the second run held with "DO NOT PUBLISH AS-IS". Files under `work/EXP-U40/` and `work/EXP-U40-ver/` also name lab hosts (for example 14 matches in `work/EXP-U40-ver/SUMMARY.md` and 11 in `work/EXP-U40/SUMMARY.md` for `perf2bm`, `e2e1`, `aws3`/`aws4` or `lab2`). That mirror was written by another process and this lane changes no existing file, so it is left for the orchestrator; the curated pages here are the scrubbed record.
- If the tested `debian/rules` change for the file-name bug is ever sent upstream, its commit message must not claim the dom0 case without a run: either copy such a file to dom0 first or drop that sentence (Gemini 4 Carbon, round 7). The proof README already says no run copied a file to dom0.
- Pages outside this patch that the documentation lanes may want to update: the back-links listed under "The patch".

## Lane state

No VM, lab, container or remote job of this lane was running at the end (checked on 15 Dec: processes and containers on aws2, lab folders and qemu processes on aws3 and aws4). The sessions' work was reading the lab logs, writing the pages and comparing published packages. Nothing is left to remove. The local checkout `/srv/lanes/FINDINGS-EXP-U40/tracker` is deleted at the end.
