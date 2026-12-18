# EXP-U49-02-FABLE-A2 | 2026-12-17

The issue and the PR for EXP-U49-02 are ready for a judge. The bug: with ZFS in dom0, `zpool import -a` imports and mounts a ZFS pool that a qube wrote to its own volume. Both texts are clean in their last council round, and both queue items are in the judge queue. They replace `EXP-U49-ver-zpool-import-qube-volumes`, which stays held as superseded and must never be posted. One cleanup is left: `/srv/e2e/u49f` on aws3, because aws3 didn't answer SSH (see "Not done").

## Queue items

| Item | Kind | Target | Title |
|---|---|---|---|
| `JUDGE-QUEUE/items/EXP-U49-02-FABLE-A2-issue.json` | new-issue, "Bug report (Markdown template)" | QubesOS/qubes-issues | `` `zpool import -a` in dom0 imports a ZFS pool from a qube's volume [sec:mid] `` |
| `JUDGE-QUEUE/items/EXP-U49-02-FABLE-A2-pr.json` | new-pr | QubesOS/qubes-zfs | `Skip qube volumes in zpool import [sec:mid]` |

Security grounds, as both items open: the attacker is any compromised qube, which controls the contents of its own private volume and writes a ZFS pool there. The boundary is qube-controlled data reaching dom0's ZFS import, the ZFS kernel module and dom0's mount table. The precondition is ZFS installed in dom0 (opt-in) and the dom0 user running `zpool import -a`; a plain listing already makes the dom0 kernel load the qube's pool. Shown live on Qubes OS 4.3.2 with the shipped zfs 2.4.4-1 and 2.4.5-1: dom0 mounted a halted qube's dataset over `/usr/local/bin`, and the dom0 user's next `qvm-ls` ran the qube's script.

Order and placeholders:

- Post the issue first. The PR item has `fill_links` on the issue item, so the pre-judge launcher holds it until the issue is posted, and `links_step.py` then writes the issue URL into the body's `Fixes` line.
- The commit message ends with `Fixes QubesOS/qubes-issues#ISSUE`. The judge replaces ISSUE with the issue number when signing the commit; the tree stays 9ace9833c825f3f210bc1726018041f86e544196.
- Both texts link `PROOF_URL` to the same proof folder, published once.
- The issue carries no pointer to the PR: the PR's `Fixes` line links the two on GitHub, so the issue needs no edit after the PR is open.
- Kind and priority: `[sec:mid]` as EXP-U49-ver reviewed it across two model families. A priority judge may lower it to low for how rare ZFS in dom0 is; the issue's template and both title tags then change together.

## Files on the lab host (R = /srv/qubes-lab/runs/completion-20261212, lane dir R/EXP-U49-02-FABLE-A2/)

| File | What it is |
|---|---|
| `issue/title.txt`, `issue/body.md` | the issue (body sha256 04d00d7fc76a884dd9271cc876222405d89895a21ea513011120bde2a0b4d245) |
| `PR/title.txt`, `PR/body.md` | the PR (body sha256 50c4bb4728337f45041e3260fa1adb591b7c6a69db0e27c028e706a4f2804fb3, before placeholders) |
| `PR/qubes-zfs-zpool-import-skip-qube-volumes.bundle` | branch `fix/zpool-import-skip-qube-volumes`, head dc8cd5ff577a2e492795f9120538736128e7576f (unsigned), tree 9ace9833c825f3f210bc1726018041f86e544196, prerequisite b6b27b0ea4132b01ca1271c563d7bee505ce37fc (upstream main at 04:20Z); sha256 a276375cfbca3aa97a5e6ec15b52de04dedf883092bde98a4132ac56ebe6a6ef; verified against a fresh clone of upstream |
| `PR/commit-msg.txt`, `PR/0001-Skip-qube-volumes-in-zpool-import.patch`, `PR/diff-shortstat.txt` | the judged commit message, the commit as a patch, 2 files changed, 51 insertions(+) |
| `proof-for-publish/QubesOS__qubes-zfs__zpool-import-qube-volumes/` | the proof folder to publish: 64 files, 3.7 MB, README.md written by Claude Opus 5.5 (sha256 6b36c3c61c2f29b2218029d8c44c35f269e0e18ce983ecdc6a20d355ee2b266e) |
| `PLAN.md`, `facts-issue.md`, `facts-pr.md`, `NOTES.md` | text plan, the fact lists the texts were written from, lane notes |
| `checks/`, `council-logs/` | style-check outputs, council run logs |

## Council

| Item | Round | Critic and reader (answering model) | Result |
|---|---|---|---|
| EXP-U49-02-FABLE-A2-issue | 1 | openai/gpt-6.3-astra | clean, 6 cuts |
| EXP-U49-02-FABLE-A2-issue | 2 (last) | openai/gpt-6.3-astra | clean, 5 cuts |
| EXP-U49-02-FABLE-A2-pr (body, title, commit message) | 1 | openai/gpt-6.3-astra | clean, 18 + 4 cuts |
| EXP-U49-02-FABLE-A2-pr (body, title, commit message) | 2 (last) | openai/gpt-6.3-astra | clean, 9 + 4 cuts |

council.py accepts a cut or reader answer only when every answering model matches the one it asked, so GPT 6.3 Astra itself answered every call. Each round's `RESPONSES.md` answers every cut and reader point; they are in `/srv/lanes/council/<item>/round-N/` on aws2 and in `R/COUNCIL/<item>/round-N/` on the lab host. The final texts are the round-2 cut texts with these changes:

- "I reproduced this" is restored in both texts, as the security ground "what was shown"; style-check fails without it.
- "`zpool import -a` there" is restored in the PR's precondition sentence.
- Sentences the reader skimmed are deleted when they held no required fact: in the issue, why step 6 needs a new terminal; in the PR, the three sentences on how each search picks its candidates, "the fix lives in the package" and "The check ignores device ownership".

The earlier rounds are answered: EXP-U49-02-FABLE-issue round 2 (6 blocking points) and EXP-U49-02-FABLE-pr round 1 (7 blocking points). Their RESPONSES.md were corrected today wherever they described text the final versions don't have: the PR pointer in the issue, the mechanism and design sentences in the PR, and the lead warning. The patch is unchanged since patch round 3 (clean) and shape round 4 (ship, three valid critiques), both on tree 9ace9833c825f3f210bc1726018041f86e544196; only the commit message changed.

## Checks

| Check | Result |
|---|---|
| style-check `--kind issue` on the issue | 0 failures, 0 warnings |
| style-check `--kind pr-body` on the PR | 0 failures, 1 warning |
| style-check `--kind commit-msg` | 0 failures, 0 warnings |
| style-check `--kind shape` on the branch | 0 failures, 0 warnings, tree 9ace9833c825f3f210bc1726018041f86e544196 |
| style-check `--kind issue` on the proof README | 0 failures, 1 warning |
| scrub scan of the proof folder | no denylist entry, lab host name, instance ID or address; `/home/user` is dom0's user |
| `git -C /srv/qubes-lab/tracker check-ignore --no-index` on every proof path | no path ignored |

The PR warning is S6 long_sentence on the disclosure sentence. The one-sentence disclosure that names the models is the required form (user, 15 and 16 Dec), so it stays.

The proof README warning is S6 long_sentence on its `Models used:` line. The checker allows model names only on that one line, and splitting it would drop models that the page must list.

Duplicate search: none found at 01:23Z, in the tracker's submissions list, the judge queue, the GitHub snapshot and anonymous GitHub searches of QubesOS/qubes-issues, QubesOS/qubes-zfs and openzfs/zfs. At 04:45Z I repeated it against submissions.md (03:00Z), the snapshot (03:47Z) and the queue: still nothing apart from the superseded EXP-U49-ver item. The anonymous API wasn't queried again.

## Model record (from the transcripts)

| Step | Model |
|---|---|
| Finding (lane EXP-U49) | Claude Fable 5.2, Gemini 4 Neon, Gemini 4 Carbon |
| Verification and the issue's reproduction (EXP-U49-ver) | Claude Opus 5.5, the only model in its transcript |
| First version of the patch (EXP-U49-02-FABLE attempt 1) | Claude Opus 5.5 |
| The patch as sent, the CI builds, the compile check (attempt 2, 14 Dec) | Claude Fable 5.2 |
| Patch review, rounds 1-2 | GPT 6.3 Astra, Gemini 4 Neon, a critic set up as Claude Fable 5.2 (answering model not recorded) |
| Patch review, rounds 3-4 (round 4 the shape review) | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (actual models recorded) |
| Test arms, regression checks, scrubbed proof copies (attempt 5, 15 Dec) | Claude Opus 5.5; Claude Fable 5.1 read the build results once |
| Text reviews before this lane | issue: Gemini 4 Carbon, then GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon; PR: GPT 6.3 Astra and Gemini 4 Neon, plus a critic that answered as Claude Opus 5.5, the author's own model |
| This lane: fact lists, issue text, PR text, commit message wording and rewording, RESPONSES, proof README, bundle, queue items, this summary | Claude Opus 5.5 (anthropic/claude-opus-5-5 and the ai-gateway-anthropic route) |
| This lane: council critic and reader, rounds 1-2 of both items | GPT 6.3 Astra |

In this lane, the Claude Fable 5.1 turns (anthropic and ai-gateway-anthropic routes) only read files and reloaded skills. Several attempts of this turn were declined on Claude Opus 5.5 or failed on Fable 5.1, and the retry engine returned the work to Claude Opus 5.5. No Gemini or GPT model wrote code or text.

## Deviations

- `prose_writer.py` was refused twice for the issue text (exit 4; Fable 5.1 answered 404, so both runs fell to Claude Opus 5.5). The lane wrote the issue itself on Claude Opus 5.5 from `facts-issue.md`. The first PR draft came from `prose_writer.py` on Claude Opus 5.5.
- One style-check call passed the issue title through a bash string, so its backticks ran `zpool import -a` as a command on aws2 ("zpool: command not found"; nothing ran, aws2 has no ZFS). The rerun passed the title as an argument and is the recorded result.

## Not done

- `/srv/e2e/u49f` on aws3 (3.8 GiB, left by the earlier lane) isn't removed. aws3 didn't answer SSH in two tries at about 04:37Z and 04:42Z (connection timed out), so I couldn't check that no process uses it. The earlier lane's 15 Dec check found its VM off.

## Untested scope (said in the PR's spoiler and on the proof page)

Real hardware (the test system ran in a VM with QEMU disks), root on ZFS, and a device-mapper table reloaded read-only.


## Pre-judge hold, round 1 (17 Dec 22:33Z, lane SG-EXP-U49-02, Claude Opus 5.5)

Hold on EXP-U49-02-FABLE-A2-pr: the bundled commit dc8cd5ff still ended with `Fixes QubesOS/qubes-issues#ISSUE`. Fixed as asked: I made a new commit, 6e34a03db29238a22a8ae0b12d8f723a64897b8b, with `git commit-tree`. It has the same tree 9ace9833c825f3f210bc1726018041f86e544196, the same parent b6b27b0, the same author and author date, and our identity as committer. Its message differs from dc8cd5ff only in the last line, which now reads `Fixes QubesOS/qubes-issues#11424` (a diff of the two messages shows that one line; the code diff is empty). The bundle was rebuilt (sha256 7f03510790726b4127cfdbfe9d25c5d4ece85043d91e30da269a2da7c6731fb4) and verified against a fresh clone of QubesOS/qubes-zfs, whose main is still b6b27b0. I updated PR/commit-msg.txt and PR/0001-Skip-qube-volumes-in-zpool-import.patch and, in place in the item, head_commit, commit, commits, bundle_sha256, bundle_check, patch_file, signing, the placeholder note, style_check and notes.

Checks: checks/style-commit-msg-11424.txt (0 failures, 0 warnings; INFO only) and checks/style-shape-11424.txt (0 failures, 0 warnings, tree 9ace9833, same result as the shape check before). Nothing changed in the code, the PR body or the title, so no new council or shape round was needed; the shape review of tree 9ace9833 still applies.

Models for this step: commit message fill, bundle rebuild, checks and item update, Claude Opus 5.5 (this session's only model, PI_MODEL=claude-opus-5-5).


## CI failure on QubesOS/qubes-zfs#5 (17-18 Dec, lane SG-EXP-U49-02, Claude Opus 5.5)

The install job failed before it installed anything, and our change isn't the cause. Nobody has rerun the pipeline yet (GitLab API at 00:23Z on 18 Dec). In pipeline [3215604896](https://gitlab.com/QubesOS/qubes-zfs/-/pipelines/3215604896) the runner "Ramen (kvm)" couldn't resolve `cdn.registry.gitlab-static.net` while it pulled the `host-fc41` image, so CI's install script never ran. Nothing changes on the PR. I queued no pr-revision and posted no comment. A maintainer can rerun the failed jobs.

All runs were on aws2, because aws3 and aws4 timed out on SSH (23:47Z, and aws3 again at 00:07Z). The lane files are in R/EXP-U49-02-FABLE-A2/ on the lab host.

| Run | Result |
|---|---|
| CI install job [19099541445](https://gitlab.com/QubesOS/qubes-zfs/-/jobs/19099541445), public log | `docker pull` failed after 48 s: "dial tcp: lookup cdn.registry.gitlab-static.net: no such host" |
| CI's `gitlab-installv2` on that pipeline's own packages (build job 19099541444), CI's image | 228 packages, `Complete!`, exit 0 |
| Same builder outside CI (qubes-builderv2 a2cc57b, CI scripts 47b178b), PR head f84a0cfc | build passed with `Patch #0` applied; install: 228 packages, `Complete!`, exit 0 |
| Same builder outside CI, `main` b6b27b0 | build passed; install: 228 packages, `Complete!`, exit 0 |
| main's last pipeline [3151904848](https://gitlab.com/QubesOS/qubes-zfs/-/pipelines/3151904848), 4 Dec | install passed with the same image digest (`sha256:5087f906...`); repro failed with the same "not reproducible" line as the PR's |

The installed PR packages carry the fix: `libzfs.so.7.0.0` holds `DM_UDEV_DISABLE_DISK_RULES_FLAG` once in the CI-built and locally built PR packages, and not in main's.

The runs outside CI differ from CI in three places: podman behind the docker API socket, the builder and `host-fc41` images with `/etc/shadow` at mode 0600 (this host's AppArmor profile breaks `sudo` on a mode-0000 file), and Ubuntu's sq 0.33 behind a wrapper for the source signature check. A first install run on the unmodified image hit that `sudo` error, which also skipped `set -o pipefail`. So its exit code didn't reflect dnf, and I don't count it. The three install runs in the table used the 0600 image, where the executor's command runs as it does in CI.

### Files (lab host, R/EXP-U49-02-FABLE-A2/)

| File | What it is |
|---|---|
| `tracker-note-ci.md` | the tracker note: what failed, the evidence, and the tracker edit |
| `proof-for-publish/QubesOS__qubes-zfs__zpool-import-qube-volumes/` | the published proof folder plus `build/ci-2026-12-17/` (12 files) and three README edits; the judge republishes it |
| `README.diff` | the README change against the published page |
| `facts-ci.md` | the fact list both texts were written from, with each fact placed |
| `ci-2026-12-17/build-19099541444-artifacts.zip` | internal copy of CI's build artifacts (74 MB, sha256 a56f41584c3cc0059b39fc3e77decf83c3bb56c3cdd19f252c24b7a4c6a1f70d); GitLab deletes them one day after the run; not for publishing |
| `checks/style-proof-readme-ci.txt`, `checks/style-tracker-note-ci.txt` | style-check outputs |
| `council-logs/council-ci-note-r1.log`, `council-logs/council-ci-note-r2.log` | the council run logs |
| `ci-2026-12-17/run-files-unscrubbed.tgz` | the run logs and scripts as they ran, before the scrub, and the four raw CI job logs; not for publishing |

### Checks

| Check | Result |
|---|---|
| style-check `--kind issue` on the updated proof README | 0 failures, 1 warning |
| style-check `--kind comment` on the tracker note | 0 failures, 1 warning |
| `git -C /srv/qubes-lab/tracker check-ignore --no-index` on the 12 new paths and the README | nothing ignored |
| scrub scan of the new files | no host names, lane IDs, lane paths, boot IDs or signed URL parameters; the only addresses are 127.0.0.1 and a version string |

The README warning is S6 on the `Models used:` line. As before, the checker allows model names only on that one line, and splitting it would drop models the page must list. The tracker note warning is "headings in a comment": the note's title is a heading because the note is a tracker file, like the earlier `CLOSE-11414/tracker-note.md`, not a GitHub comment.

### Council

| Item | Round | Critic and reader (answering model) | Result |
|---|---|---|---|
| EXP-U49-02-FABLE-A2-ci-note (tracker note, proof-page lines) | 1 | openai/gpt-6.3-astra, all four calls | clean, 7 + 12 cuts |
| EXP-U49-02-FABLE-A2-ci-note | 2 (last) | openai/gpt-6.3-astra, all four calls | clean, 3 + 6 cuts |

Each round's `RESPONSES.md` answers every cut and reader point. They're in `/srv/lanes/council/EXP-U49-02-FABLE-A2-ci-note/round-N/` on aws2 and in `R/COUNCIL/EXP-U49-02-FABLE-A2-ci-note/round-N/` on the lab host. After round 1 I added one fact to both texts, at the second reader's question: in both repro runs only `python3-pyzfs` differed. Round 2 reviewed it. Each round rejected one cut, to the published half of the `build/` item in the proof page's "Files" list, because that text isn't part of this edit. Each round kept one skimmed sentence, "The script headers explain the differences from CI.", because it qualifies "in the same image".

### Not done

- `/srv/e2e/u49f` on aws3 (3.8 GiB, left by the earlier lane) still isn't removed: aws3 timed out on SSH at 23:47Z and 00:07Z.

### Model record for this resume

| Step | Model |
|---|---|
| CI investigation, the reproduction scripts, builds and installs, the evidence files, the tracker note, the proof-page edit, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, the session's only model: `PI_MODEL=claude-opus-5-5`) |
| Council prose rounds 1 and 2 on the tracker note and the proof-page lines (cut and reader) | GPT 6.3 Astra (`openai/gpt-6.3-astra`, the answering model in all eight calls of rounds 1 and 2) |

No new queue item: the PR text and commit don't change, and the earlier items stay as posted. The proof folder update is for the judge to publish. On aws2 I removed my builder image tag and the build scratch (13 MB of logs and scripts are left in `ci5/`).
