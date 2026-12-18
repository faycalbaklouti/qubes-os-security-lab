# FINDINGS-EXP-U35-A2: the EXP-U35 audit in the public tracker

`docs.patch` publishes the whole EXP-U35 audit (the VirtIO-GPU device server planned for Qubes OS, rutabaga_gfx and virglrenderer) in faycalbaklouti/qubes-os-security-lab. It adds advisory 11 for the one security finding, the audit notes page `docs/audits/exp-u35-2026-12-14.md`, and seven new proof folders: 118 new files, no existing file changed (FILES.txt). It reuses the published `proofs/virgl__virglrenderer__amdgpu-gem-blob-size/` unchanged and edits no index page. It was made on tracker `7a81f735` (BASE.txt). `git apply` puts the same 118 files, byte for byte, on the lab host checkout's head `bbe1f1c0` and on GitHub's main `62a8ab80` (18 Dec 08:36 UTC), and on the latter all nine pages pass `render_md.py --check`. At 09:06Z `git apply --check docs.patch` also passed on the lab host's tracker checkout itself, then at `79e25547` (09:04Z, which contains `62a8ab80`), where `advisories/04-community-projects/` still ends at `10-`. This lane replaces FINDINGS-EXP-U35, whose docs.patch was lost.

Council: three prose rounds, the cap, each with GPT 6.3 Astra (another family than the author, Claude Opus 5.5) doing the cut pass and the reader test. All three are clean (0 open reader points); the cuts were 28, 50 and 21. The published text is the cut text of round 3 with one cut rejected, because it moved a link target out of its link (the sentence keeps its round-3 input wording, which the readers of rounds 1 and 2 read verbatim), and one double space collapsed. A script confirmed that every line of the nine pages is a line of round 3's cut text or of its input. Every critic point is answered in `R/COUNCIL/FINDINGS-EXP-U35-A2/round-{1,2,3}/RESPONSES.md`.

## Findings: page, verdict, sources

`R` = `/srv/qubes-lab/runs/completion-20261212` on the lab host. `A2` = `/srv/lanes` on aws2.

| # | Finding | Verdict | Page | Sources |
|---|---|---|---|---|
| 7 | virglrenderer amdgpu native context accepts a blob whose size differs from its GEM buffer; the VMM unmaps or maps over its own memory | confirmed, `sec:mid`; Qubes OS not affected | `advisories/04-community-projects/11-MEDIUM-virglrenderer-amdgpu-gem-blob-size.md`; fix record `proofs/virgl__virglrenderer__amdgpu-gem-blob-size/` (published 15 Dec, reused); self-checks `proofs/virgl__virglrenderer__amdgpu-blob-size-exposure-checks/` (new, run 18 Dec) | finder `A2/EXP-U35/out/finding-07`, `evidence/f05-f07-three-arms.log`, fuzzing C1; verifier `A2/EXP-U35-XFAM/tmp/review/ver/logs/01-virgl-independent-3arm.log`; review `R/EXP-U35-XFAM/VERDICTS.md`; fix `R/EXP-U35-F07-FABLE`; mail `R/EXP-U35-F07-MAIL`, `R/JUDGE-QUEUE/done/EXP-U35-F07-MAIL.md` |
| 1 | qubes-virtgpu-host Xen build drops the grant mapping before rutabaga writes replies through it | confirmed, `bug:low`; not security while no system can run the code | audit notes; `proofs/QubesOS__qubes-virtgpu-host__xen-grant-lifetime/` | verifier `ver/logs/04-f01-live-baremetal-3arm.log` (bare metal, KSM off), `03-...`, `05-...`, dom0 script from `A2/EXP-U35-ver/out.jsonl`; finder `evidence/live-xen-gntdev-*`, `stock*.log`, `fixed*.log`, `third-arm-revert.log`, `finding-01/poc`, `finding-01/patch` |
| 2 | rutabaga_gfx cross-domain: `cmd_size` 0 loops forever, memory grows | confirmed, `bug:mid`, DoS only; growth stated without a figure (KSM on) | audit notes; `proofs/magma-gpu__rutabaga_gfx__cross-domain-guest-commands/` | verifier `ver/logs/02-rutabaga-independent-3arm.log`; finder `evidence/xdomain-*.log`, `third-arm-revert.log`, `t1-empty-ring-replay.log`, `finding-02..04`; 18 Dec `code-state-check.log` |
| 3 | rutabaga_gfx cross-domain: empty ring panics | confirmed, `bug:low`, own server only | same | same |
| 4 | rutabaga_gfx cross-domain: `INIT` with then without a channel, destroy hangs | confirmed with the mechanism corrected by the verifier, `bug:low`; the finder's leak claim withdrawn | same | same |
| 5 | virglrenderer amdgpu: NULL `ctx->shmem` before the shmem blob | confirmed, `bug:low`, DoS only | audit notes; `proofs/virgl__virglrenderer__amdgpu-shmem-null-deref/` | verifier `ver/logs/01-...`; finder `evidence/f05-f07-three-arms.log`, `third-arm-revert.log`, `finding-05/patch`; 18 Dec `code-state-check.log` |
| 6 | virglrenderer 1.3.0 lacks 375e6cb9 and 9368c896 | already fixed upstream, `bug:low`, packaging note | audit notes; `proofs/virgl__virglrenderer__1.3.0-missing-drm-fixes/` | finder `evidence/t2-130-drm-munmap-three-arms.log`; verifier `ver/logs/01-...` (last section); 18 Dec `drm-commits-since-1.3.0.log` |
| - | amdgpu `cs_submit` with an unknown context passes NULL on | duplicate of open MR !1651, dropped | audit notes; recorded in the finding 5 folder | finder `fuzzing.md`, `evidence/replay-stock-vs-fixed.log`; `R/EXP-U35-XFAM/VERDICTS.md`; 18 Dec `code-state-check.log`, `mr-diff-check.log` |
| - | fuzzing and triage | every artifact assigned to a cause; totals 172,389,526 executions, 27.7 core-hours (recomputed from `campaigns.json`) | `proofs/QubesOS__qubes-virtgpu-host__fuzzing-2026-12-14/` | finder `A2/EXP-U35/out/fuzzing/`, `evidence/*replay*`, `t2-c1-sigbus-mock-artifact.log`, `build-env.txt`, `A2/EXP-U35/env.sh` |
| - | no preview packages; heads | checked 14 and 18 Dec | `proofs/QubesOS__qubes-virtgpu-host__no-preview-packages/` | finder `evidence/preview-packages-check.log`, `heads-ls-remote*.txt`; 18 Dec `repo-check.log`, `heads-at-publication.log` |
| - | clean checks, not covered | found clean, each with its reason | audit notes | finder `covered-clean.md`, `trust-map.md`, `files-read.md`, `not-merged.md`; verifier spot checks in `R/EXP-U35-ver/SUMMARY.md` |

Where the verifier corrected the finder, the pages carry the later verdict and the audit notes list each correction: finding 4 (mechanism, leak claim), finding 7 (second effect, VMM list, rewritten fix), finding 1 (bare-metal three arms), finding 2 (no memory figure, KSM on).

## What happened to the raw records

- The lab host's lane dirs were restored on 16 Dec 16:54 from the tracker's `work/` mirror, and the tracker's `.gitignore` keeps `*.log` out of it. So `R/EXP-U35/evidence/` and `R/EXP-U35-ver/logs/` lack their logs.
- The finder's records are complete in `A2/EXP-U35/out/` (its lane dir on aws2).
- The verifier's records are in `A2/EXP-U35-XFAM/tmp/review/ver/`, which the review lane copied on 14 Dec 14:24 UTC. The sizes equal the verifier's own `ls` of its logs (16207, 8175, 7619, 6716 and 670 bytes).
- The verifier's dom0 script of the bare-metal run was removed with its working folder. `poc/dom0-run-bare-metal.sh` is the script as the verifier's tool call sent it (`A2/EXP-U35-ver/out.jsonl`), names scrubbed; the README says so.
- The check logs of FINDINGS-EXP-U35 (library, package, origin, option, DRM commits, repositories, heads) were lost; its scripts survived in `R/FINDINGS-EXP-U35/work/`. This lane ran them again on 18 Dec, unchanged, and added `code-state-check.sh`, `upstream-fix-state.sh` and `mr-diff-check.py`.

## State on 18 December 2026 (new records)

- qubes-virtgpu-host main `b81683f9` unchanged; qubes-vhost-frontend `2df70bc8` (4 newer commits, no backend-request channel or shared-memory handler by name search); rutabaga_gfx main `481477db` (code of findings 2 to 4 unchanged); virglrenderer main `b8fcefb9`, newest tag 1.3.0, findings 5 and 7 unfixed.
- No merge request updated since 14 Dec, nor !1651, adds a blob-size check to an amdgpu file (diffs read); !1651 still open; 0 issues updated since 14 Dec; the virglrenderer-devel archive lists no month after September 2026.
- R4.3 `current`, `current-testing`, `security-testing` (dom0 fc41, templates fc41 to fc45) and the Debian R4.3 suites have no package of the stack; R4.4 paths answer 404. `rdevel` was checked on 14 Dec only.
- Package check: only Arch Linux virglrenderer 1.3.0-2 has the amdgpu renderer; Fedora 45 1.3.0-2, Debian sid 1.3.0-1 and Debian 13 1.1.0-2 don't.

## Submissions and duplicates

- `docs/submissions.md` (GitHub main `62a8ab80`): no virgl, virtgpu, rutabaga or amdgpu entry. `R/GITHUB-SNAPSHOT/INDEX.json` (taken 18 Dec 08:54:16Z, 234 items): no item matches virgl, virtgpu, rutabaga, amdgpu or vhost.
- Finding 7: mailed as `[RFC PATCH]` on 16 Dec 19:53 UTC (`R/JUDGE-QUEUE/done/EXP-U35-F07-MAIL.md`, `ops/completion-2026-12-12/ACTIONS.md` line 996); `advisories/UPSTREAM-STATUS.md` line 75 records no reply. On 18 Dec at about 08:57 UTC `JUDGE-QUEUE/items/` still had EXP-U35-F07-FABLE, EXP-U35-F07-MAIL and EXP-U35-ver-virglrenderer-amdgpu-blob-size, `held/` the FABLE and ver items, and `done/` the mail. The FABLE and ver items carry the same fix as a GitLab MR: sending them as well would be a second submission of the mailed fix, unless a developer asks for an MR.
- Findings 1 to 6 are non-security, so under the 14 Dec stop nothing was prepared for upstream; the pages are the tracker notes. This lane queued no judge item.
- No other lane has created advisory 11, the audit page or any of the seven folders (checked on `bbe1f1c0` and on GitHub's `62a8ab80`, where `advisories/04-community-projects/` still ends at `10-`). The only other tracker page about qubes-virtgpu-host is the `qubes-virtgpu-host` section of advisory 53 (`02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-...`), an earlier hardening patch for guest-controlled sizes. It is a different finding, and the audit notes link that patch in their clean-checks table.

## Leads with no verdict (not on any public page)

1. rust-vmm/vhost-device main, vhost-device-gpu: a `xen` feature and iovecs built from temporary `ptr_guard_mut()` guards (`backend/virgl.rs:101,295`, `backend/gfxstream.rs:236,377`), the pattern of finding 1. Source reading only (verifier and review); needs a live Xen grant-mode run before anything is claimed. Others' code: tracker only.
2. virglrenderer `msm_renderer.c:1052`, `msm_renderer_fence_retire` reads `mctx->shmem` without a NULL check. A NULL dereference, DoS only, msm (ARM). Not reviewed further.

## Models per step

| Step | Model | Record |
|---|---|---|
| Finding, harness runs, fuzzing, prototype fixes (EXP-U35) | claude-fable-5-2, claude-opus-5-5, gemini-4-carbon, gemini-4-neon. Prototype commits: finding 1 claude-opus-5-5; findings 2 to 4 claude-fable-5-2; finding 5 two-guard version claude-opus-5-5, single-guard version (published) gemini-4-carbon; finding 7 prototype (not published) gemini-4-carbon. Fuzz target 1 written by claude-fable-5-2; target 2 by claude-opus-5-5, gemini-4-carbon and gemini-4-neon; nested run of finding 1 by claude-opus-5-5 | `A2/EXP-U35/out.jsonl`, `attempt-1/out.jsonl` (measured here with `who_committed.py`, `who_ran.py`, `models_by_file.py`) |
| Verification (EXP-U35-ver) | ai-gateway/gemini/gemini-4-carbon (28) and gemini-4-neon (19) assistant messages; bare-metal run by gemini-4-carbon | `A2/EXP-U35-ver/out.jsonl` |
| Cross-family review (EXP-U35-XFAM) | anthropic/claude-opus-5-5 | `R/EXP-U35-XFAM/SUMMARY.md` |
| Fix for finding 7, its tests (EXP-U35-F07-FABLE) | claude-opus-5-5 and claude-fable-5-2, harness by gemini-4-carbon and claude-opus-5-5 | the published proof README, `R/EXP-U35-F07-FABLE/models-line.txt` |
| Mail (EXP-U35-F07-MAIL) | claude-opus-5-5, claude-fable-5-1 | `R/EXP-U35-F07-MAIL/SUMMARY.md` |
| Check scripts reused from FINDINGS-EXP-U35 | claude-fable-5-2 and claude-opus-5-5 | `R/FINDINGS-EXP-U35/SUMMARY.md` |
| This lane: every page and README, the reruns of 18 Dec, the new check scripts, the build and check scripts, PLAN.md, the round answers, this summary | anthropic/claude-opus-5-5, 229 of 229 assistant messages when this summary was written (no refusal fallback) | this session's transcript (`/srv/lanes/FINDINGS-EXP-U35-A2/out.jsonl`) |
| Council, rounds 1 to 3 (cut pass and reader test) | openai/gpt-6.3-astra in every round; no critic failed or refused | `/srv/lanes/council/FINDINGS-EXP-U35-A2/round-N/SUMMARY.md`, copied to `R/COUNCIL/FINDINGS-EXP-U35-A2/` |

Claude Opus 5.5 wrote every page, table and README. GPT 6.3 Astra's cut passes (deletions and shorter rewordings of existing sentences) were applied as the council tool prescribes, apart from the restorations and the one rejected cut listed in each round's RESPONSES.md; the pages disclose that step as "text review by GPT 6.3 Astra". No Gemini model wrote or changed any text here.

## Style-check WARNs (0 FAIL on all nine pages; 32 WARN, logs in `final-checks/`)

- S6 (8): the `Models used:` line of every page except the exposure README. The disclosure rule wants every model of every step in that one line.
- W11 in reproduction steps (10): rutabaga lines 79 and 81 (twice), finding 1 lines 63 to 66 and 68, fuzzing lines 69 and 96. The reader has to type these commands, files and paths.
- W11 in file lists (3): rutabaga line 92, packages line 43, exposure line 69. Each names the files it describes.
- W11 in sentences on the mechanism, the fixes and the harness (6): rutabaga lines 19, 27 (twice), 39 and 54, finding 1 line 14. The function, error, feature and program names are what a developer searches for, and the lead of each page says the effect in plain words first.
- W11 elsewhere (5): finding 1 line 49 gives the tested package versions, line 87 the qube names of the replacement note; packages line 7 lists the search terms; exposure lines 27 and 56 explain the `ldconfig` path and the `ps` width test of the commands above them.
- No other WARN remains.

## Render and phone width

- `render_md.py --check`: 0 errors, 0 warnings on all nine pages, in the clone and on GitHub's main with the patch applied. Desktop and phone screenshots of the final advisory and audit notes, light and dark, were looked at (kept on aws2 in `/srv/lanes/FINDINGS-EXP-U35-A2/work/render-final/`): headings, lists, tables, links and code blocks render as intended.
- The advisory and the audit notes have no table wider than a phone. Eleven data tables in proof READMEs are 328 to 509 px wide at the 324 px phone width and scroll sideways there (fuzzing 11, 23, 38; packages 9, 21; finding 1 5, 28; rutabaga 13, 31; finding 5 5, 18).

## Checks on this exact patch

- Leftover scan of the raw files (`build_proofs.py`) and of `docs.patch`: no host name, IP address, instance ID, lane name, internal path or secret. Lowercase `exp-u35` remains inside programs and fuzzer inputs, where it is a context name, a memfd name or a temp folder; the inputs keep their digests.
- Hex dumps: 11 inputs, each restored by `xxd -r` to its bytes (checked by the build script), digests in `reproducers/SHA256SUMS`.
- Every line quoted in a text block of the nine pages appears in a published file (`check_quotes.py`, 0 misses).
- Counts recomputed from the records: fuzzing totals, artifact buckets of A1, A2 and B1, the C0 and C1 artifacts, the package and library results.
- `git apply` on fresh worktrees of `bbe1f1c0` and of GitHub's `62a8ab80`: rc 0, 118 files identical to the clone's. The final scripts and logs of these checks are `final_checks.sh` and `final-checks/`.

## For the publisher

- Apply with `git apply docs.patch` from the tracker root. Don't use `--whitespace=fix`: the trailing spaces are part of verbatim log lines.
- Index pages are left to the documentation lanes: the row for advisory 11 in `advisories/04-community-projects/README.md`, the advisory link in the virglrenderer row of `advisories/UPSTREAM-STATUS.md`, and the root README.
- The advisory's `Models used:` line names who wrote the fix but not who reviewed it. The fix's own proof page (`proofs/virgl__virglrenderer__amdgpu-gem-blob-size/README.md`, line 147) has "review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5"; adding that clause after "fix by Claude Opus 5.5 and Claude Fable 5.2," is the exact change (council skill 5c). This lane didn't make it because round 3 was the last allowed round; as a judge fix it needs its own review round.
- The prototype fix published for finding 5 (`prototype-fix/` of the null-deref folder) is the single-guard version that Gemini 4 Carbon wrote on 14 Dec, before the 16 Dec rule that Claude writes every prototype. The page calls it a tested prototype, not a proposed patch, and its models line says who wrote it. Nothing is queued with it; if it ever goes upstream, a Claude lane writes the fix again.
- The `Models used:` line of each page names the writer and the critic of the text. If the judge wants the cut pass named on its own, "text review and cuts by GPT 6.3 Astra" is the exact change; it would be a change after the last council round.
- The source lanes' own proof folders (`R/EXP-U35/proof-for-publish/*`, `R/EXP-U35-ver/proof-for-publish/*`) are superseded by these folders and should not be published as well.

## Process note

The context was compacted during council round 2. The page edits made right after it (08:41Z to 08:58Z: the round-2 follow-ups, the Fedora/Debian wording, the rejection of round-3 cut 36) came before the skills were loaded again at 09:03Z, which the workspace rules ask for after a compaction. After the reload they were read against the skills: each passed style-check, the follow-ups went through the round-3 cut pass and reader test, and the rejected cut restores a sentence the earlier readers saw (NOTES.md).

## Hygiene

No VM, lab, GPU or fuzzing job was started. The Podman containers of the package and library checks ran with `--rm` on aws2. The tracker clone and its apply-test worktree are deleted at the end. The lane's scripts and check logs stay in `work/` and are copied to the lab host lane dir.
