# FINDINGS-EXP-U46: the audit of qubes-builderv2's job graph, caches and CI, in the tracker

`docs.patch` adds 35 new files to the tracker: seven Markdown pages and 28 raw logs, scripts and patches. It changes
no existing file. Base: `9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50` (BASE.txt, the tracker HEAD of 15 Dec 14:22
UTC); `git apply --check --cached` passes there. sha256 of `docs.patch`:
`df7e2c80ea00f04057dbb411534dbcd3fab3442bbf15d3f6bf23938947c6c2fe`. Nothing was sent upstream, posted or queued.

## Every finding and where it is

| # | Finding | Verdict and kind | Page | Proof folder | Sources |
|---|---|---|---|---|---|
| 1 | openQA trigger API: symlinks in the repo archive of a pull request reach files of the openQA server | Confirmed on a real openQA instance, `sec:low`. Fix is QubesOS/openqa-tests-qubesos#70 (ours, open, no comment or review in the 15 Dec 13:08 UTC snapshot) | `advisories/02-outside-threat-model-worth-fixing/75-LOW-openqa-trigger-api-repo-artifact-symlinks.md`, audit page row 1 | published `proofs/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks/` (linked, unchanged); new `...-audit-runs/`; new `proofs/QubesOS__openqa-tests-qubesos__user-allowlist-check/` | EXP-U46 `finding-01/`, `findings.json`; EXP-U46-ver `raw-logs/openqa-three-arm-e2e.log`, `u46-patch-defects.md`, `findings.json`; EXP-U46-PR-REVIEW `VERDICT.md`; EXP-U46-FABLE-PR proof folder and model record |
| 2 | `qb list-deps` accepts dependency names that look like options or URLs | Confirmed, no security impact shown, `bug:low`, tracker only | `docs/audits/exp-u46-2026-12-14.md`, section "Finding 2" | new `proofs/QubesOS__qubes-builderv2__list-deps-option-like-names/` | EXP-U46 `finding-02/`; EXP-U46-ver `raw-logs/builderv2-02-03-check.log` |
| 3 | `.qubesbuilder` may name files by absolute path | Confirmed for the parsing and the path building, no security impact shown, `bug:low`, tracker only | audit page, section "Finding 3" | new `proofs/QubesOS__qubes-builderv2__qubesbuilder-absolute-paths/` | EXP-U46 `finding-03/report.md`; EXP-U46-ver `raw-logs/builderv2-02-03-check.log` |
| 4 | Lead: a symlink escapes copy-out through the staging rename of QubesOS/qubes-builderv2#274 | Refuted (validator test table and a bare-metal run, KSM off) | audit page, section "Finding 4, refuted" | new `proofs/QubesOS__qubes-builderv2__copy-out-staging-symlinks/` | EXP-U46 `covered-clean.md`, `evidence/exp3-qfile-depth-perf3bm.log` |
| - | Five earlier statements and fixes of finding 1 that changed (replaced, rejected, narrowed, not claimed) | as the table on the audit page says | audit page, "What later checks changed in finding 1" | `...-audit-runs/` | EXP-U46 `SUMMARY.md`; EXP-U46-ver `SUMMARY.md`; EXP-U46-PR-REVIEW `VERDICT.md` |
| - | Paths read and found clean (caches, job graph, other host code, builderv2-github, CI templates, the rest of the trigger API) | source reading at the audited commits | audit page, "Other paths read in the code" and "Not assessed" | - | EXP-U46 `covered-clean.md`, `cache-map.md`; the code at the five commits |

Where the verifier corrected the finder, the verifier's verdict is on the pages: the finder's fix `b7290b44` is
rejected (it refuses the real qubes-core-qrexec archive, and a failing `unzip` skips its check), and the evidence
for finding 1 is the real openQA instance, not the harness. The independent review narrowed two of the verifier's
statements (Apache refused the database symlink; the moved `client.conf` was planted by the test), and the audit
page says so.

Council rounds 4 to 6 found statements that the code at the audited commits contradicts or supports only in
part. Two were narrowed: the audit found no new way for one builder job to change what a later job trusts (the
known one is the copy-out gap that #274 fixes), and the Windows executor can miss a failed `scp` copy, which no
run tried. Five were corrected: the chroot cache is read by the build stages for RPM, Debian and Arch and by
the prep stage for RPM (not "the source stage"); the CI credential sentence covers only the GitLab templates and
the scripts they call, and names the old Travis script `scripts/gitlab-deploy`, which reads a GitHub token and
which no template calls; only the R4.2, R4.3 and devel templates take chroot caches from `main` of the builder;
`is_safe_dep()` accepts a name, or a name with a comparison operator and a version, refuses `..` components and
characters outside its pattern, and accepts file paths on purpose (the list-deps README had said it keeps "shell
characters and paths" out); and the precondition of advisory 75 is an `openQArun` comment without `PR_LABEL`.
With that parameter the API unpacks no archive: it answers HTTP 400 for a malformed label and HTTP 404 when no
GitLab trigger is configured, and only otherwise asks for a pipeline on `main`. The advisory also says now where
the two `unzip` calls are: in the handler of a run that a CI job requests and in the handler of an `openQArun`
comment.

## Duplicates and submission state

- Finding 1: QubesOS/openqa-tests-qubesos#70 is our own PR, listed in `docs/submissions.md` (line 34). The pages
  link it. Its published proof folder matches the lane's `proof-for-publish` copy byte for byte (`diff -r`, 15
  Dec), and no tracker commit from `14dd354b` to `9f1cb76a` changed it.
- Findings 2 and 3: no issue or PR by us or anyone (submissions.md, the snapshot, the JUDGE-QUEUE). They stay
  tracker notes, because non-security submissions are stopped.
- Finding 4: #274 is ours and open (submissions.md line 134; only a codecov comment in the snapshot); nothing new.
- Existing proof folders checked for overlap: `QubesOS__qubes-builderv2__copy-out-isolation` (#274, linked, not
  edited), `__host-git-config`, `__publish-state-fixes`, `__272` and `__273` (other topics). No folder duplicates
  another.

## Council

Prose rounds on the seven Markdown pages (`docs-prose.patch`), with EVIDENCE.md, PLAN.md, BRIEF-EXCERPT.md and the
previous round's RESPONSES.md as context. Files: `/srv/lanes/council/FINDINGS-EXP-U46/round-N/` on aws2 and
`COUNCIL/FINDINGS-EXP-U46/round-N/` on the lab host; this lane dir has copies of the answers
(`round-N-RESPONSES.md`).

| Round | Author named | Critics that answered (actual model) | Result |
|---|---|---|---|
| 1 | Claude Fable 5.2 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking, 22 points; all answered |
| 2 | Claude Fable 5.2 | Gemini 4 Neon (answered by Gemini 4 Neon and Gemini 4 Carbon), Claude Opus 5.5, Gemini 4 Carbon; GPT 6.3 Astra failed | blocking, 6 points; all answered |
| 3 | Claude Opus 5.5 | GPT 6.3 Astra, Gemini 4 Neon; the Anthropic slot (configured Claude Fable 5.2) was answered by Claude Opus 5.5, the author of the revisions, so it is not counted as independent | blocking, 6 points; all answered |
| 4 | Claude Opus 5.5 | Gemini 4 Neon, Gemini 4 Carbon; GPT 6.3 Astra returned a preamble only and the Anthropic slot no answer | clean, 2 valid critiques, 0 blocking; 7 non-blocking points, all fixed (two were wrong facts) |
| 5 | Claude Opus 5.5 | GPT 6.3 Astra, Gemini 4 Neon; Gemini 4 Carbon timed out after 900 s with a preamble only | blocking, 1 point (the list-deps sentence about paths, which was wrong); all points fixed |
| 6 (arbiter round) | Claude Opus 5.5 | first run at 13:39 UTC: none (every critic failed to start, `EMFILE` on aws2); second run: GPT 6.3 Astra, Gemini 4 Neon; Gemini 4 Carbon timed out | blocking, 1 point (the label branch of the trigger API, overstated by a round-5 fix); followed, all points fixed |
| 7 | Claude Opus 5.5 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean, 3 valid critiques, 0 blocking; 2 non-blocking points fixed (where the two `unzip` calls are, in the advisory; the HTTP 400 answer of the label branch, on the audit page) |
| 8 | Claude Opus 5.5 | GPT 6.3 Astra, Gemini 4 Neon; Gemini 4 Carbon ended without an answer | clean, 2 valid critiques, 0 blocking; one optional note kept (a pronoun on the audit page that Neon says needs no change) |

Round 6 is the one arbiter round that the council skill allows after round four, because round 5 still had a
blocking point; its decision was followed. Rounds 7 and 8 judge the text after that: round 7 was clean, two of
its non-blocking points were fixed, and round 8 judges exactly the text in `docs.patch`. No point of any round
was rejected without its evidence, and none is open. Round 8 is the last round: `docs-prose.patch` equals its
input byte for byte (`cmp`), and the pages were not changed after it.

## For the documentation lanes (this patch edits no index page)

- `README.md`, ranked table: a LOW row for advisory 75, for example "**openQA trigger API repo archives (LOW,
  openQA server only):** the author of a pull request can probably make the openQA trigger API move server files
  into a published build or publish symlinks to them, if someone requests a test run without a label; fix in
  QubesOS/openqa-tests-qubesos#70."
- `advisories/02-outside-threat-model-worth-fixing/README.md` and `advisories/README.md`: entries for `75-LOW`.
- `proofs/README.md`: rows for the five new folders.
- `advisories/WORKAROUNDS.md`: the three checks of the advisory (allow-list from `/proc/<MainPID>/environ`, the
  `unzip` count, the symlink listing and `runuser -u geekotest -- git ... status`), the workaround (set
  `USER_ALLOWLIST`, restart, check again; or apply the patch as `geekotest` and restart) and the function check.
- `patches/verified/final-completion-20261212/README.md`, row of patch `03`: it says "No security impact: only
  allow-listed Qubes members can trigger it." That holds only where `USER_ALLOWLIST` has a value; by default any
  GitHub user's `openQArun` comment is accepted (`api/gitlab_api.py` lines 40, 149-154 and 416-419 at
  `75ca7bdb`). The audit page says so; the row itself should be corrected at the source.

## For the orchestrator

- aws2 host limit: from about 13:39 UTC on 15 Dec every new `omo` process on aws2 failed with `EMFILE: too many
  open files, watch ...`, because root held 128 inotify instances, the default cap. The first run of council
  round 6 ended `incomplete` for that reason (three critics, no answer within 9 s). This lane raised
  `fs.inotify.max_user_instances` from 128 to 1024 at 13:43 UTC with `sysctl -w`. Nothing was written to
  `/etc/sysctl.d`, so a reboot resets it; `sysctl -w fs.inotify.max_user_instances=128` reverts it. Council rounds
  or lane starts of other lanes that failed around then may need a re-run. Whether to make the setting
  persistent is yours to decide.
- Unverified lead from a council critic (Gemini 4 Neon, round 6), not on the pages: the Arch chroot plugin of
  qubes-builderv2 joins the package list into one shell command without quoting
  (`qubesbuilder/plugins/chroot_archlinux/__init__.py` lines 61-86 at `12fc331b`). I confirmed the join by
  reading the code; nothing was run. A version constraint such as `gcc >= 11`, which `is_safe_dep()` accepts,
  would then be read by the shell as a redirection. It is a possible reliability bug next to finding 2 and needs
  its own check before anything is said about it.
- The text of our PR QubesOS/openqa-tests-qubesos#70 says "An allow-listed user must first request a test run".
  The code accepts the comment from any GitHub user unless `USER_ALLOWLIST` has a value. The advisory states the
  default and notes how the PR words it. Whether the PR text should be edited is for the PR's judge; nothing was
  queued here.
- Advisory number 75: free at `9f1cb76a` (folder `02` ends at 65); other findings lanes hold 66 and 67 (U41), 68
  (U38) and 76 (U49) in their own trees. If 75 is taken when the patch is applied, rename the file and change
  these references: `docs/audits/exp-u46-2026-12-14.md` (the `[adv]` link and "Advisory 75"),
  `proofs/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks-audit-runs/README.md` (the `[adv]` link and
  "Advisory 75"), `proofs/QubesOS__openqa-tests-qubesos__user-allowlist-check/README.md` (title, first sentence and
  the `[adv]` link).
- Audit page path: the brief prescribes `docs/audits/exp-u46-2026-12-14.md`. Two round-1 critics objected to the
  internal ID in a public path. If all lanes' audit pages are renamed together, also change the `[notes]` link in
  advisory 75.

## Checks

- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` on all seven pages after the last edit: 0
  FAIL. Warnings and their answers: S6 `[high]` on the `Models used:` line of each page, which is the prescribed
  one-line form (D2.1); `lead` on the list-deps README, whose first sentence names `qb list-deps`, the command a
  user types (W1).
- `render_md.py --check`: 0 errors and 0 warnings on all seven. Desktop (1280 px) and phone (390 px) renders were
  looked at for the advisory, the audit page and the stand-in page in earlier attempts; the edits after round 4
  change only sentences, no table or list layout.
- Scrub: a regex scan of the 35 files for lab host names, IP addresses, instance IDs, lane names and internal
  paths finds only `127.0.0.1`, package version fragments, the boot IDs that the proof logs keep, and the existing
  tracker folder `patches/verified/final-completion-20261212/`; each README lists its replacements.
- Facts re-checked against the code and the logs: listed in NOTES.md (15 Dec: blame of both `unzip` calls and of
  the rename loops, the allow-list code, the unit file, the tree of the patch and of #70, the function check, the
  after-fix results, `database.ini`, the chroot plugins, the local repository writers, the git ownership check in
  `git-owner-check.log`; after round 4: the stage list in `common.py`, the cache readers among the prep and build
  plugins, every secret-like variable name in qubes-continuous-integration, the callers of
  `scripts/gitlab-deploy`, and the `scp` calls of the Windows executor; after round 5: `is_safe_dep()` and its
  tests, the pattern of the tried patch, the chroot script of each CI template, and the `PR_LABEL` branch of
  `run_test_pr()`; after round 6: the answers of that branch, HTTP 400 and HTTP 404, the default trigger token,
  and the forms that `is_safe_dep()` accepts; after round 7: the two `unzip` calls, in `run_test()` and
  `run_test_pr()`).

## Models per step

From the transcripts of this lane's attempts (model of each assistant message, and of each edit or write call)
and the model record of EXP-U46-FABLE-PR, which counted the transcripts of the other lanes.

| Step | Model |
|---|---|
| Finding (EXP-U46) | Gemini 4 Neon (24 messages), Gemini 4 Carbon (3), Claude Opus 5.5 (18) |
| Verification of the finding (EXP-U46-ver) | Gemini 4 Neon (59 messages); Claude Fable 5.2 answered the first 7 and then declined |
| Second fix `f6e79b1d` (not used) | Gemini 4 Neon |
| Independent review (EXP-U46-PR-REVIEW) | Claude Opus 5.5 |
| Patch of #70 and its verification runs (EXP-U46-FABLE-PR) | Claude Fable 5.2; patch and shape reviews by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 |
| This lane, attempt 1 (14 Dec 19:59 to 22:11 UTC) | Claude Fable 5.2, all 212 messages: the first texts of six pages, the scrub and the proof folders, re-runs of the checks, the round-1 answers, the first round-2 revisions, the stand-in script |
| This lane, attempt 3 (15 Dec 09:43 to 10:09 UTC) | Claude Fable 5.1, all 75 messages: most round-2 revisions, the stand-in run and its README |
| This lane, attempt 4 (15 Dec 10:30 to 10:45 UTC) | Claude Opus 5.5 (31 messages; 20 failed turns on Fable 5.1): re-checks, no edits |
| This lane, attempt 5 (15 Dec 10:51 to 12:45 UTC) | Claude Opus 5.5, all 110 messages and all 34 edit or write calls: re-checks, corrections, the round-2 and round-3 answers, rounds 3 and 4 |
| This lane, attempt 6 (15 Dec from 13:10 UTC) | Claude Opus 5.5 (gateway route), all messages and all edit or write calls (88 and 46 when this summary was written): the answers and fixes of rounds 4 to 7, the re-checks after them, rounds 5 to 8, the inotify diagnosis, this summary |
| Council critics | see the council table |

No Gemini model wrote any page or text of this lane: no edit or write by a non-Anthropic model in any attempt's
transcript. The `Models used:` lines on the pages carry these steps.

## Not done

- No new lab run: the openQA evidence comes from the earlier lanes. This lane started no VM and used no lab.
- Nothing was sent to the trigger API of openqa.qubes-os.org.
- The index pages were not edited (brief).

## Cleanup

The tracker clone `/srv/lanes/FINDINGS-EXP-U46/tracker` was deleted after docs.patch was written.
