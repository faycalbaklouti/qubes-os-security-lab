# FINDINGS-EXP-U34: the R4.4 development audit, written up for the public tracker

`docs.patch` adds 135 new files to the tracker and changes none: one audit notes page, four new proof folders, and two dated records inside existing proof folders. Base commit `5f068104` in `BASE.txt` (the tracker head at 16:04 UTC on 15 December), file list in `FILES.txt`. A second, Git-LFS-aware step adds four screen captures (`media-embeds.patch` and `media/`, see below). Nothing was pushed, posted or queued. This lane started no lab VM, and none of its processes is running.

The audit has no new security finding, so there is no advisory page and no judge-queue item (see "No advisory page"). No comment goes to any of the 19 pull requests.

## Findings: page, verdict, sources

`R` is `/srv/qubes-lab/runs/completion-20261212` on the lab host. Where the verifier corrected the finder, the page carries the verifier's verdict and says so.

| Finding | Verdict on the page | Rating | Page in the patch | Source files |
|---|---|---|---|---|
| Initial setup stops at the first system qube that fails to start, and skips the later steps | Seen on the test system (stop at the USB qube, last step run by hand, `labfix.log` line 14) and in an earlier 4.3.2 journal; task order and exception from the source. The empty `default_dispvm` is an inference from its default on `main` (none). Not a security issue | `bug:low`, tracker only | `proofs/QubesOS__qubes-anaconda-addon__initial-setup-stops-at-first-failure/README.md` | `R/EXP-U34/bringup/` (`labfix.log`, kickstart in `install.info`, screenshots), `R/EXP-U34-ver/SUMMARY.md` 1.2, this lane's `source-checks.log` (re-run 15 Dec 13:28 UTC with the `default_dispvm` section) and `user-report-search.txt` |
| Development templates have the R4.3 package repository enabled | Seen in the Fedora template; the verifier added the Debian template, and the page says so. May be intended; the audit did not ask the maintainers | `bug:low`, provisional (the verifier's rating), tracker only | `proofs/QubesOS__qubes-core-agent-linux__devel-templates-keep-r4.3-repos/README.md` | `R/EXP-U34-ver/logs/u34v_verify_live.log` section 5, `shipped_rpms_srpm_verify.log`, `R/EXP-U34/bringup/dom0/EXP-U34/template-update.log`, this lane's `source-checks.log` |
| Development Xen build: the patch sets for XSA-524, 525, 535, 543 still apply | Known finding seen again on the running system. The finder reported the fixes as missing; the verifier downgraded it to a duplicate of the earlier record, and the page says so. "Still apply", not "missing"; no equivalent change ruled out | `bug:low`, nothing sent | `proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/installed-system-2026-12-14/README.md` (existing folder) | `R/EXP-U34/xsa/`, `R/EXP-U34-ver/logs/` (live section 1, shipped packages), this lane's `source-checks.log` |
| dom0 of a development install trusts the R4.3 package keys | Known finding in the other direction (two download-only updates, each keeping one R4.3-signed package); the four security grounds are in the first paragraph | `sec:mid`, as the open issue; nothing new sent | `proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys/devel-install-2026-12-14/README.md` (existing folder) | `R/EXP-U34-ver/logs/` (live section 2, shipped section 3), `R/EXP-U34/regression/254/run.log` |
| The key that signs the weekly ISO is not in qubes-secpack | Not a vulnerability; no trusted chain to that key was established | `bug:low`, tracker only | section of `proofs/QubesOS__r4.4-devel__install-from-weekly-iso/README.md` | `R/EXP-U34/install-sources/`, this lane's `key-source-checks.log`, the public page of QubesOS/qubes-issues#8106 |
| One new connection after firewall tightening (case 704) | Not seen again in 11 later probes, cause unknown; not counted as a finding. The same model ran the two follow-up runs and the re-check, and the page says so | none | note in `proofs/QubesOS__r4.4-devel__open-pr-regression-set/README.md` | `R/EXP-U34/regression/logs/704-*.log`, `diag-704-c.log`, `R/EXP-U34-ver/logs/u34v_s6.log` |
| 19 open pull requests on the development packages | 17 reproduced, 1 with its conditions only (qubes-core-admin-linux#255), 1 not run (qubes-core-agent-linux#712). All 19 still open in the snapshot of 15 Dec 13:08 UTC | the PRs' own tags | `proofs/QubesOS__r4.4-devel__open-pr-regression-set/README.md` | `R/EXP-U34/regression/`, this lane's `source-checks.log` |
| Install sources, bring-up, checks that found no problem | Listed with their logs | n/a | `docs/audits/exp-u34-2026-12-14.md`, install record | `R/EXP-U34/install-sources/`, `bringup/`, `covered-clean.md` |

### Where the pages differ from the lane summaries (checked against the raw logs)

1. "18 of 19 still reproduce on `main`" (finder and verifier) is "17 reproduced, 1 conditions only, 1 not run, on the R4.4 development packages": the wrong-disk boot of #255 was not repeated. `main` is claimed only for the 21 files under test (pin logs and `source-checks.log`).
2. Secpack commits: `761ada7` added three of the four development keys, `eded22e` added the Arch Linux and Ubuntu keys, and the community-templates key came with `50666c7`, whose signature nobody checked.
3. The widget capture of case 1022 was taken at 15:27 UTC, after case 1022 ended at 14:54 UTC; the second step claims no time for the crash.
4. The verifier's first re-run of the 704 probe (section 6 of its live log) failed on a shell quoting error; its clean re-run (`u34v_s6.log`) blocked 8 of 8.
5. The one-off new connection is "not seen again in 11 later probes, cause unknown", not "refuted" as the verifier wrote: the original log line is a real observation whose cause was never found.
6. Normal-use checks were incomplete for four pull requests (1000 restore exit 2, 190, 254 real download, 1022), not three, and one bug check of 1000 (a disposable gone after the qubesd restart) could not run.
7. The candidate list has 44 pull requests (19 in, 25 out), as the finder's `regression-states.md` lists them. The verifier's "38 (19 and 19)" is a miscount.
8. The dom0 update changed or added 48 packages (41 from the testing repository, 7 from Fedora); the 49th in the update log is the separate `openssh-server` install for the lab.
9. qubes-core-agent-linux#715 is tagged `[sec:mid]` (retagged 14 Dec 21:05 UTC; the finder listed `bug:mid`), so eight of the 17 reproduced bugs carry a security tag.
10. The verifier's statement that a missing default disposable template "fails closed" was not tested, so the page doesn't make it.
11. The flow-offload table is not new in R4.4 (0 differing lines between `release4.3` and `main`), as the verifier said.
12. Initial setup: the source shows the task order and the exception, but the clones hold no pyanaconda task queue, so the page rests the stop on the two observed runs (the R4.4 lab log and the 4.3.2 journal) and gives the Whonix-Gateway case as an inference.
13. "Under heavy load" at first boot was only in the finder's internal `LAB.md`; the pages no longer give load as the reason for the qrexec timeout. The load statements that stay cite published lines (`overlay-boot-under-load.log` 9 and 11, `254/run.log` 31, `overlay-settings.sh` header).
14. qubes-core-admin-linux#255 was revised after the audit; its fix-record link points to `QubesOS__qubes-core-admin-linux__255-no-hostonly`, the folder its body links now.
15. The #254 result was two separate download-only updates, each keeping one package (`254/run.log` lines 50-72), not one update that kept both.

## No advisory page

No finding of this audit is a new security issue. The one security-tagged item, dom0 trusting the R4.3 keys on a development install, is a known finding of an earlier audit: QubesOS/qubes-issues#11404 with qubes-anaconda#42, qubes-qubes-release#38 and qubes-core-admin-linux#254, all open. This audit adds a dated record with the four grounds, the self-check and the fix state inside that finding's proof folder. The tracker has no advisory page for that finding in `advisories/` yet; writing one belongs to that finding's record and the documentation pass, not to this audit (follow-up below).

## Checks

- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` on all seven pages and on the four pages of the second step: 0 FAIL. One WARN on each page, `S6 long_sentence` on the `Models used:` line. Answer: that line is the required model disclosure in its fixed one-line form (AGENTS.md rule 4, description skill D2.1), so it stays one sentence.
- `render_md.py --check` on every page, before and after the second step: 0 errors, 0 warnings. Rendered and viewed this session: the template record on a phone in dark mode, the setup record on the desktop with the second step applied, and the notes page on a phone, where its four-column tables scroll sideways as GitHub shows wide tables on phones (they fit on the desktop). Earlier attempts rendered and viewed the other pages.
- The publisher's sequence on a clean clone of the tracker at the base in `BASE.txt`: `git apply --3way --whitespace=nowarn docs.patch` exits 0 with no stderr, `git add -A` stages 135 new files, `check_index.py` PASS (89 linked issues), `pytest test_index.py` 10 passed, `secret_scan.py` PASS (135 paths). Then the second step on that clone: four PNGs staged as LFS pointers, `check_index.py` PASS, style 0 FAIL, render 0 findings.
- Raw files: 128 text files (the audit's logs and scripts, and this lane's source checks with their logs), scrubbed with the publisher's own substitution list plus the internal run names and lab qube names (`test-<role>`), line counts unchanged. The only internal string left is the run directory `completion-20261212` inside paths, which many published tracker files already carry.
- Every number and line link on the pages was checked against its log; the checks of this session are listed in the round-3 responses.
- Source checks written by this lane and published: `key-source-checks` (install record), `source-checks` in the setup, template, Xen and regression folders, and `source-checks-712` in the regression folder (new this session, run 15 Dec 14:08 UTC on `origin/main` `573c5c057134`, the tested commit: both files that qubes-core-agent-linux#712 adds are absent, and the fstab line it changes still has `mode=600`). The setup folder's check was re-run on 15 Dec 13:28 UTC with a new section for the default of `default_dispvm`; its other sections match the 14 Dec run line for line.

## Council

| Round | Kind | Author | Critics that answered (actual models) | Result | Answers |
|---|---|---|---|---|---|
| 1 | plan | Claude Fable 5.2 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking, 13 points | `ROUND1-RESPONSES.md` |
| 2 | prose | Claude Fable 5.2 | GPT 6.3 Astra, Claude Opus 5.5; Gemini 4 Neon and Gemini 4 Carbon returned nothing | blocking, 12 points | `ROUND2-RESPONSES.md` |
| 3, first run | prose | Claude Opus 5.5 | GPT 6.3 Astra only; the run stopped when the writing session ended | no result | `ROUND3-PARTIAL-RESPONSES.md` |
| 3, second run | prose | Claude Opus 5.5 | GPT 6.3 Astra; Gemini 4 Neon and Gemini 4 Carbon hit the 900 s limit | incomplete, 6 blocking points from Astra | `ROUND3-RESPONSES.md` |
| 4, first attempt | prose | Claude Opus 5.5 | none: all three critics ended without a verdict at 14:30 UTC, as in other lanes' rounds | no result | (no points) |
| 4 | prose | Claude Opus 5.5 | GPT 6.3 Astra; Gemini 4 Neon and Gemini 4 Carbon hit the 900 s limit | incomplete, 2 blocking points from Astra | `ROUND4-RESPONSES.md` |
| 5 | prose | Claude Opus 5.5 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean, 0 blocking points; non-blocking points applied | `ROUND5-RESPONSES.md` |
| 6 | prose | Claude Opus 5.5 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | blocking, 1 point from Gemini 4 Neon (accepted and fixed) | `ROUND6-RESPONSES.md` |
| 7 (arbiter) | prose | Claude Opus 5.5 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean, 0 blocking points; one statement found not to match its log, corrected | `ROUND7-RESPONSES.md` |
| 8 | prose | Claude Opus 5.5 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean, 0 blocking points; one wording point not changed | `ROUND8-RESPONSES.md` |
| 9 | prose | Claude Opus 5.5 | GPT 6.3 Astra, Gemini 4 Neon; Gemini 4 Carbon hit the 900 s limit | clean, 0 blocking points | `ROUND9-RESPONSES.md` |

Records: `/srv/lanes/council/FINDINGS-EXP-U34/` on aws2 and `R/COUNCIL/FINDINGS-EXP-U34/` on the lab host, copied into `council/` in this lane dir. Round 4 judged `pages.patch` (the seven pages, byte for byte the first part of docs.patch) with the raw logs as files in the checkout, because both Gemini critics ran out of time on the 11,775-line docs.patch in round 3. They ran out of time on that too, so round 5 judged `CHANGES-SINCE-ROUND-4.diff` (45 changed lines) as its main artifact, with `pages.patch` and `media-embeds.patch` as the full texts and at most five log spot-checks. Round 5 was clean; its non-blocking points were applied, and round 6 judged those changes (`CHANGES-SINCE-ROUND-5.diff`) the same way. Round 6 found one blocking point, which was correct and was fixed. Round 7 was the one arbiter round that the process allows after round four, on `CHANGES-SINCE-ROUND-6.diff`. It was clean, but one critic showed that a statement in three places did not match its log (two download-only updates described as one); the brief requires every claim to match its log, so the three sentences were corrected and round 8 confirmed exactly those changes (`CHANGES-SINCE-ROUND-7.diff`); it was clean. Before delivery the model lines turned out to leave out Gemini 4 Carbon, which reviewed rounds 5 to 8, so the seven lines were corrected and round 9 confirmed that change (`CHANGES-SINCE-ROUND-8.diff`); it was clean too. `pages.patch` and `media-embeds.patch` are byte-identical to round 9's inputs, so the published text is exactly what the last round judged. Rounds 8 and 9 go past the process's four rounds and one arbiter round; each only confirmed a correction (a statement that didn't match its log, then a disclosure gap), and no point stayed open between the author and a critic. Every point of every valid critique is answered in the responses file of its round.

## The second step: four screen captures (needs one LFS-aware copy)

`docs.patch` has no image and no sentence that depends on one, because every PNG in the tracker is a Git LFS pointer and a PNG inside a patch does not reliably become one. The captures and their embeds are ready as a separate step, tested on the clean clone after `docs.patch`:

- `media/proofs/...` in this lane dir: four PNG files at their tracker paths (the R4.4 desktop with a qube window, the initial-setup choices, the initial-setup error, the Domains Widget error dialog at 15:27 UTC). All four were viewed: none shows a lab qube name, host name or address, and each matches its alt text.
- `media-embeds.patch`: adds the embeds and the sentences that rest on them to three READMEs and removes one "not covered" line from the notes page.

To publish it after `docs.patch` is in the tracker: in the tracker checkout on the lab host, `cp -r <lane dir>/media/proofs .`, then `git apply --3way --whitespace=nowarn <lane dir>/media-embeds.patch`, then the normal gate push. If this step never runs, the published pages are still complete.

## Follow-ups for the documentation pass (this lane may not edit existing pages)

- Link `docs/audits/exp-u34-2026-12-14.md` from the README or an audit index; the tracker has no `docs/audits/` folder yet.
- `proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/README.md`: link `installed-system-2026-12-14/`.
- `proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys/README.md`: link `devel-install-2026-12-14/`; its "not tested: a devel ISO" note is now partly covered.
- The key finding (`sec:mid`, QubesOS/qubes-issues#11404) has a proof record but no advisory page in `advisories/`.

## Duplicate check

Nothing here becomes a PR, issue, comment or mail, and no judge-queue item was written. For the two non-security bugs, four GitHub searches on 14 December found no existing report: two about initial setup (published as `user-report-search.txt` in its folder) and two about the template repositories (`upstream-search.txt` in this lane dir; not published, because its listing stops at 8 of 16 hits). The GitHub snapshot of 15 Dec 13:08 UTC shows the 19 pull requests, QubesOS/qubes-issues#11404, QubesOS/qubes-anaconda#42 and QubesOS/qubes-qubes-release#38 open, with unchanged title tags.

## Models per step

From the transcripts of this lane (`out.jsonl` of attempts 1 to 3 and of this session) and, for the finder and verifier, from the verifier's record (`R/EXP-U34-ver/SUMMARY.md`, lines 50-51), because their transcripts are no longer on aws2.

| Step | Models |
|---|---|
| Finding and testing (lane EXP-U34) | Claude Opus 5.5 (install sources, lab install, bring-up, base image, XSA checks, the regression runs; 1,295 assistant turns); Gemini 4 Neon as refusal fallback (log audit, the 704 follow-up runs, teardown, internal summaries; 348 turns) |
| Verification (lane EXP-U34-ver) | Gemini 4 Neon, all turns, by its own record |
| Source checks and log checks for the pages | Claude Fable 5.2 (source-check logs, 14 Dec 20:09 to 21:30 UTC), Claude Opus 5.5 (14 Dec from 21:39 UTC, and this session: the re-run setup check and the new 712 check), Claude Fable 5.1 (attempt 2) |
| Page text | Claude Fable 5.2 (attempt 1), Claude Opus 5.5 (attempt 1 after a refusal, attempt 3, and this session), Claude Fable 5.1 (attempt 2). Attempt 4 ended after a provider suspension with no successful turn. No Gemini model answered any turn in this lane |
| Review (council) | see the council table |
| Tests | none new in this lane |

This session ran on Claude Opus 5.5 for every answered turn (the writer gate: Fable 5.2 constrained): 101 turns on the direct `anthropic` route and 36 on `ai-gateway-anthropic` after a provider retry, the same model on both routes. No other model answered a turn. The `Models used:` line on every page follows this table.

## Files in this lane dir

`docs.patch`, `BASE.txt`, `FILES.txt`, `SUMMARY.md`, `STATUS`, `PLAN.md`, `PAGES-INDEX.md`, `pages.patch` (the pages part of docs.patch, byte for byte, as the last round judged it), `NOTES.md` (skills loaded), `upstream-search.txt` (the four GitHub searches of 14 December, internal), `ROUND1-RESPONSES.md`, `ROUND2-RESPONSES.md`, `ROUND3-PARTIAL-RESPONSES.md`, `ROUND3-RESPONSES.md`, `ROUND4-RESPONSES.md`, `ROUND5-RESPONSES.md`, `ROUND6-RESPONSES.md`, `ROUND7-RESPONSES.md`, `ROUND8-RESPONSES.md`, `ROUND9-RESPONSES.md`, `CHANGES-SINCE-ROUND-4.diff` to `CHANGES-SINCE-ROUND-8.diff` (what each later round judged), `media-embeds.patch`, `media/` (four PNGs), `council/` (the round folders).
