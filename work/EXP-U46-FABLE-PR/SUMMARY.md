# EXP-U46-FABLE-PR: summary

Result: ready for a judge. One new PR for QubesOS/openqa-tests-qubesos with one commit, title `api: refuse unexpected symlinks in a repo artifact [sec:low]`. Claude Fable 5.2 wrote the patch, the commit message, and the PR text and proof README up to the input of prose round 8. From 20:02 UTC the session ran on Claude Opus 5.5 after provider errors on Fable, and Opus wrote the text revisions after rounds 8, 9 and 10 and the later council answers. Queue item: `JUDGE-QUEUE/items/EXP-U46-FABLE-PR.json`. It supersedes the two earlier items of this finding.

Security grounds. Attacker: the author of a pull request on a repository that the openQA trigger API accepts (twelve by default), with no write access to it. What they control: the repo archive. In the three projects checked, GitLab starts a pipeline for a merge of the pull request within seconds and takes the CI configuration from that merge commit; that the author can change the archive is inferred from this, no pull request was opened to try it. Boundary: the build directory that the openQA web server publishes, against the other files of the openQA server. Precondition: an `openQArun` comment from an allow-listed user (GitHub search finds `openQArun` in comments on 84 pull requests of the organisation opened in 2026; the search does not tell commands from mentions). Shown, on a real openQA instance in a container with local stand-ins for GitHub and GitLab: on `main` a symlink named `repo` makes the API move the content of `/var/lib/openqa/db` (the queued command of another pull request) and of the API's own directory into a build that Apache and nginx serve, and symlinks to `/etc/openqa/openqa.ini`, `/etc/openqa/database.ini` and `/etc` are published, where nginx serves their targets. Only files of the openQA server are affected. Nothing was sent to the trigger API on openqa.qubes-os.org.

Keep or rewrite: rewritten. `f6e79b1d` (written by Gemini 4 Neon) with the reviewer's trim is correct, but it is not what I would write: +82/-26, five new imports, a resolver for relative symlinks that no real archive contains, and a return value that makes both callers answer 400. The new commit is +47/-26 with two imports. One helper, called from both entry points, unpacks with `zipfile` into a temporary directory next to the builds, re-creates only the symlinks that `repo-add` makes (the bare name of a regular file beside the symlink), raises on any other symlink as every other failure in the file does, and renames `repo/` into place. All three critics of the plan round chose this option.

| | |
|---|---|
| base | upstream `main` `75ca7bdbab520b1d09b50c30da3a412c19de3ac1` (unchanged on 14 Dec at 19:22 UTC) |
| commit | `6fd1e920db7099126d614827b8234868733b5283`, unsigned, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailer, +47/-26 in `api/gitlab_api.py` |
| tree | `e407fbde02ddf49a6655b1862e340c435581597d` (`git rev-parse HEAD^{tree}`), the tree of the shape round and of the proof |
| bundle | `bundle/openqa-tests-qubesos-repo-artifact-symlinks.bundle`, ref `refs/heads/fix/repo-artifact-symlinks`, sha256 `624a0001bc5b7351e341821ee95eca8a843fe6d1c66dae8a02ec5f14321efe80` |
| patch | `patch/0001-api-refuse-unexpected-symlinks-in-a-repo-artifact.patch`, sha256 `a5352c770ad2406a1557a76909310596a6d7f0af2a998ba04099cfb4e718a30f` |
| PR text | `pr/pr-title.txt`, `pr/pr-body.md` (`<PROOF_URL>` to fill in) |
| proof folder to publish | `proof-for-publish/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks/` |
| steps for the judge | `push.md` |

Proof on the final commit, in short: with the fix the API refuses all five crafted archives (HTTP 500, nothing moved, nothing published, no job), publishes the three real archives with the same content hash and the same hash over type, mode, path and symlink target as `main`, and the reverted commit gives the results of `main` again. The function-level check gives the expected result for 59 of 59 archives.

Paths below are relative to this lane directory, `/srv/qubes-lab/runs/completion-20261212/EXP-U46-FABLE-PR/`.

## Council record

`PLAN.md` holds the options, the trade-offs, the maintainers' preference with its evidence, and the decisions. The rounds are in `/srv/qubes-lab/runs/completion-20261212/COUNCIL/EXP-U46-FABLE-PR/round-N/` (also on the lane host under `/srv/lanes/council/EXP-U46-FABLE-PR/`). This table is generated from those folders.

| round | kind | reviewed | result | critics | answers |
|---|---|---|---|---|---|
| 1 | plan | `PLAN.md` | blocking (3 valid critiques, 9 blocking points) | GPT 6.3 Astra (blocks submission); Gemini 4 Neon (blocks submission); Claude Opus 5.5 (blocks submission) | RESPONSES.md |
| 2 | patch | first version of the patch, commit `b466c697` | blocking (3 valid critiques, 3 blocking points) | GPT 6.3 Astra (blocks submission); Gemini 4 Neon (ready after the non-blocking changes); Claude Opus 5.5 (ready after the non-blocking changes) | RESPONSES.md |
| 3 | patch | commit `39210fbc`, tree `9466aaec` | clean (3 valid critiques, 0 blocking points) | GPT 6.3 Astra (ready after the non-blocking changes); Gemini 4 Neon (ready); Claude Opus 5.5 (ready after the non-blocking changes) | RESPONSES.md |
| 4 | shape | final tree `e407fbde` (commit `e4f94a41`) | clean (3 valid critiques, 0 blocking points) | GPT 6.3 Astra (ship); Gemini 4 Neon (ship); Claude Opus 5.5 (ship) | RESPONSES.md, TREE |
| 5 | prose | PR title and text, first version | blocking (3 valid critiques, 9 blocking points) | GPT 6.3 Astra (blocks submission); Gemini 4 Neon (failed or refused (0)); Claude Opus 5.5 (blocks submission); Gemini 4 Carbon (blocks submission) | RESPONSES.md |
| 6 | patch | commit `6fd1e920` (same tree; only the message changed) | clean (3 valid critiques, 0 blocking points) | GPT 6.3 Astra (ready); Gemini 4 Neon (ready); Claude Opus 5.5 (ready) | RESPONSES.md |
| 7 | prose | PR text written again after round 5 | blocking (3 valid critiques, 6 blocking points) | GPT 6.3 Astra (blocks submission); Gemini 4 Neon (blocks submission); Claude Opus 5.5 (blocks submission) | RESPONSES.md |
| 8 | prose | PR text written again after round 7 | blocking (2 valid critiques, 3 blocking points) | GPT 6.3 Astra (blocks submission); Gemini 4 Neon (failed or refused (0)); Claude Opus 5.5 (failed or refused (0)); Gemini 4 Carbon (blocks submission) | RESPONSES.md |
| 9 | prose | PR text written again after round 8 | blocking (3 valid critiques, 1 blocking points) | GPT 6.3 Astra (ready after the non-blocking changes); Gemini 4 Neon (ready after the non-blocking changes); Claude Opus 5.5 (blocks submission) | RESPONSES.md |
| 10 | prose | arbiter round: candidate text for the open point of round 9 | blocking (3 valid critiques, 2 blocking points) | GPT 6.3 Astra (blocks submission); Gemini 4 Neon (ready); Claude Opus 5.5 (blocks submission) | RESPONSES.md |
| 11 | prose | confirmation round on the corrected text | clean (3 valid critiques, 0 blocking points) | GPT 6.3 Astra (ready); Gemini 4 Neon (ready); Claude Fable 5.2 (ready after the non-blocking changes) | RESPONSES.md |
| 12 | prose | confirmation of the one changed trailer line | clean (3 valid critiques, 0 blocking points) | GPT 6.3 Astra (ready); Gemini 4 Neon (ready); Claude Fable 5.2 (ready) | RESPONSES.md |

- Plan (round 1): the nine blocking points are answered one by one in its `RESPONSES.md`, all three critics chose option C, and the decision is at the end of `PLAN.md`. The skill asks for one plan round and then the decision, so the plan was not sent again.
- Patch (rounds 2, 3 and 6) and shape (round 4): round 2 found three faults, which were fixed in the helper and tested. Round 3 was clean. Round 4 is the shape round on the final tree: three times `ship`, nothing to delete, two of the three critics from other model families than the author. `round-4/TREE` records the tree hash. Round 6 judged the commit message only, after a critic of round 5 pointed at upstream commit 500709b: the tree is unchanged, so the shape round stands.
- Text (the prose rounds): the title is the commit subject plus the tag, which every critic chose over the longer title of the review. The text was written again after each blocking round, from `FACTS.md`. The body in `pr/pr-body.md` is byte for byte the artifact of the last prose round (`md5sum` in `NOTES.md`).
- The skill's limit of four rounds is counted per artifact: one plan round, three patch rounds with the shape round, and four prose rounds (5, 7, 8 and 9). Round 9 left one blocking point, so round 10 was the arbiter round the skill prescribes: all three critics chose the candidate text (option A), two with a correction to one sentence, which was applied. Round 11 confirmed the corrected text (clean). Its critic Claude Fable 5.2 asked that the `Models used:` line name it as a reviewer; round 12 confirmed that one-line change (clean, three times "ready").
- Critic independence: the council tool was told that the author of rounds 8 to 10 was Claude Fable 5.2, but Claude Opus 5.5 wrote those revisions, so in those rounds the Anthropic critic (Claude Opus 5.5) reviewed text from its own model. GPT 6.3 Astra and the Gemini critics were independent of both writers in every round. Round 11 names Claude Opus 5.5 as author, so its critics are GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2. The headings of the round-8 and round-9 answers carry a correction note.

## Proof on the final commit

All of it ran on commit `6fd1e920` (tree `e407fbde`), against `main` `75ca7bdb`.

- Function-level check (the review's harness, reworked for this helper): the unzip and rename code of `main` and the new helper run on the same archive in fresh directories, as an unprivileged user. 59 archives, six of them real, 0 not as expected. `harness/final-run.jsonl`, `harness/final-table.md`. It ran on the lane host; it takes seconds.
- The real stack: the openQA web UI container image of openSUSE (Leap 15.6) with PostgreSQL, Apache and two nginx configurations, the API under uwsgi as `geekotest:www`, requests sent as signed `openQArun` webhooks and as the CI job's call. Three passes: `main`, the fix, the fix reverted. Logs: `e2e/final2/out/` (`before-main.log`, `after-fix.log`, `reverted.log`, `environment.log`, `checks.log`). It ran in a throwaway container on a lab KVM host after its capacity check said OK; the host's boot id and KSM state (on) are in `NOTES.md`. An earlier run of the same tree, as commit `e4f94a41`, is in `e2e/final/out/` and gives the same results line for line apart from commit hashes, the build minute and temporary names. `e2e/dry/` holds the trial of the scripts on the lane host with an older tree (`9466aaec`); it is not proof of the final commit.
- The repository has no CI and no tests. `py_compile` passes on both trees, and `pyflakes` prints the same single warning on both (`checks.log`).
- Public evidence: `plan-evidence/archive-origin.log` (who controls the archive), `plan-evidence/openqarun-count.log` (how common the precondition is), `plan-evidence/real-archives-links.log` (six real archives), `plan-evidence/production-public-head.log` (public HEAD responses of openqa.qubes-os.org).

## PR text and proof folder

- `pr/pr-body.md` is built from `pr/pr-template.md` and the logs by `pr/build_body.py`: 608 visible words by the style checker's count, one table of three rows, four folds (before, after, reverted, regression), then the `Models used:` line and `Written with AI assistance.`
- `style-check`: PR body 0 FAIL, 1 WARN (S6 on the `Models used:` line, the prescribed form); commit message 0 FAIL, 1 WARN (`api:` prefix, which the repository's guide lists); branch shape 0 FAIL, 1 WARN (73 changed lines, 26 of them the two copies of the block that the helper replaces). The sentences are in `NOTES.md`.
- `render_md.py --check`: 0 errors and 0 warnings for the PR body and for the proof README; the README was looked at on desktop and phone, light and dark.
- The proof folder has no lab host, qube or lane names and no model names outside the `Models used:` line (scan at the end of `assemble_proof.sh`). Its `README.md` passes `style-check --kind issue` with 0 FAIL.

## The review's required changes

- R1, title and visible text: the text is new. The title is the commit subject plus the tag, not the title the review proposed; the council chose it (D2.1 of the description skill, and the subject is what lands in this repository).
- R2, fold summaries: new folds, named by what they hold, with no host names and no version strings.
- R3, proof folder: a new folder built from this lane's runs, without lab names, lane names or "arm" wording, and without the withdrawn patch.
- R4, the trim: replaced by the rewrite.
- R5, provenance: Claude Fable 5.2 wrote the patch. The model record is below.
- Optional points: the patch reads at most 4096 bytes of a symlink target and creates a symlink only when its target is a regular file. The re-read of the PR head in `run_test_pr()` is not part of this PR (see "Follow-up for the orchestrator").

## Model record

| step | model | source |
|---|---|---|
| finding | Gemini 4 Neon (24 messages), Gemini 4 Carbon (3), Claude Opus 5.5 (18) | transcript of lane EXP-U46 |
| verification of the finding | Gemini 4 Neon (59 messages). Claude Fable 5.2 answered the first 7 and then declined | transcript of lane EXP-U46-ver |
| earlier patch `f6e79b1d`, not used | Gemini 4 Neon | lane EXP-U46-ver |
| independent review | Claude Opus 5.5 (47 messages). An earlier attempt of that lane ran on GPT 6.3 Astra (9) and Gemini 4 Neon (13) and is not the review of record | transcripts of lane EXP-U46-PR-REVIEW |
| plan, patch, commit message | Claude Fable 5.2 | this lane |
| verification of the final commit (function check, the three passes on the openQA instance, compile and pyflakes) | Claude Fable 5.2 | this lane |
| PR title and text, proof README | Claude Fable 5.2 up to the input of prose round 8 (until 19:58 UTC); Claude Opus 5.5 for the revisions after rounds 8, 9 and 10 (from 20:02 UTC) | this lane |
| council answers | Claude Fable 5.2 for rounds 1 to 7; Claude Opus 5.5 for rounds 8 to 11 | this lane |
| this summary, the queue item | Claude Fable 5.2 (drafts), Claude Opus 5.5 (final state) | this lane |
| council critics | GPT 6.3 Astra and Gemini 4 Neon in every round (Gemini 4 Neon returned empty answers in rounds 5 and 8). Claude Opus 5.5 in rounds 1 to 10 (empty answer in round 8). Gemini 4 Carbon as the spare in rounds 5 and 8. Claude Fable 5.2 in rounds 11 and 12 | the rounds' `SUMMARY.md` |

This lane's transcript (`/srv/lanes/EXP-U46-FABLE-PR/out.jsonl` on the lane host): ai-gateway-anthropic/claude-fable-5-2: 1 messages with text or tool calls; ai-gateway-anthropic/claude-opus-5-5: 67 messages with text or tool calls; anthropic/claude-fable-5-2: 360 messages with text or tool calls; anthropic/claude-opus-5-5: 26 messages with text or tool calls; ai-gateway-anthropic/claude-fable-5-2: 11 turns that ended in a provider error with no text and no tool call; ai-gateway-anthropic/claude-opus-5-5: 15 turns that ended in a provider error with no text and no tool call; anthropic/claude-fable-5-2: 44 turns that ended in a provider error with no text and no tool call; anthropic/claude-opus-5-5: 11 turns that ended in a provider error with no text and no tool call. Claude Fable 5.2 did all the work until 19:58 UTC. From 20:02 UTC Claude Opus 5.5 did it, after provider errors on Fable; the Opus turns before that ended in provider errors and wrote nothing.

The line in the PR text and the proof README: `Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Gemini 4 Neon and Claude Fable 5.2, patch by Claude Fable 5.2, review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Fable 5.2 and Claude Opus 5.5.`

Second family: the finding and its first verification ran mostly on Gemini models. The independent review ran on Claude Opus 5.5, the proof of the final commit on Claude Fable 5.2, and the council had critics from OpenAI, Google and Anthropic in every round.

## Duplicate check

14 Dec, 19:22 to 19:24 UTC. Upstream: no issue or PR by `faycalbaklouti` in QubesOS/openqa-tests-qubesos; a search for symlink, unzip, artifact and zipfile finds only the closed #25 (a SecureDrop test); the open PRs #53, #56, #64, #66 and #69 are about other things. `tracker/docs/submissions.md` has no entry for this repository. The judge queue holds only the two earlier items of this finding, `EXP-U46-openqa-repo-artifact-symlinks-pr` (in `held/`) and `EXP-U46-ver-openqa-repo-artifact-unpack-pr` (in `items/` with a held note). This item supersedes both; their proof folders should not be published.

## For the judge

Claude Fable 5.2 appears under both "patch by" and "review by" in the `Models used:` line. Its reviews are prose rounds 11 and 12, of text revisions by Claude Opus 5.5. The shape review of the final tree `e407fbde` (round 4) was by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, none of which wrote the code.

The text revisions after prose rounds 8, 9 and 10 were written by Claude Opus 5.5, because provider errors moved the session from Claude Fable 5.2 to Opus at 20:02 UTC. The workspace rules name Opus 5.5 as the writer when Fable is not available, never Gemini; the `Models used:` line says "text by Claude Fable 5.2 and Claude Opus 5.5". If the judge wants Fable to have written every sentence, the text should go back to a Fable writer lane first.

## For the priority judge

The tag is `[sec:low]`, as the independent review judged it. One fact is newer than that review: on openqa.qubes-os.org, HEAD requests for the Arch database symlink of an existing build and for its target return the same length and ETag, so the web server there probably follows a symlink inside a build. The PR text states this as an observation with the inference marked. In the test, nginx served a file that only the openQA user can read (`database.ini`, mode 0640) when it passed `/assets` to the web UI. `/etc/openqa/client.conf` has the same owner and mode; no run requested it, and the PR text makes no claim about it.

## Clean-up

Every container this lane started is removed: the trial container on the lane host and the throwaway containers of the runs on the lab KVM hosts (the run script removes its container on exit; `podman ps -a` showed none afterwards). The staging directories on both KVM hosts and the pulled container image are removed too. No VM was started.

## Follow-up for the orchestrator

The re-read of the PR head, which the independent review mentioned and a council critic raised again in round 9, is a separate problem on `main` and is not in this PR. From the code of `api/gitlab_api.py` at `75ca7bdb` (not tested in a run): when an `openQArun` comment arrives while the `publish:repo` job still runs, `run_test_pr()` stores the comment (lines 537 to 557), and `github_event()` handles it again when GitHub reports the end of that pipeline (lines 422 to 435). That second call reads the pull request again and takes its head commit at that time (line 509). So a commit pushed after the comment, while the first pipeline runs, is the one whose archive the API unpacks and whose packages the scheduled jobs install, not the one the maintainer saw. Whether that meets the claim bar needs its own lane: a test on a private instance, and a check of how the maintainers already handle the related timing problem in `schedule_pr_build()`. The PR text states the precondition with this limit in one sentence, and the proof README gives the line references.

## Not done

- Nothing was pushed, posted or published; this lane has no credentials.
- No pull request was opened against a real repository and nothing was sent to the trigger API on openqa.qubes-os.org. Which directories there share a file system with the builds is not known.
- No openQA worker ran the scheduled jobs.
- Nothing limits the size of what an archive unpacks to, on `main` or with the fix. The proof README says so.
