 
4096 .
20480 ..
5 STATUS
3409 SUMMARY.md
19125 VERDICT.md
4096 earlier-attempt-gemini
4096 independent-check
4096 proof-for-publish
127 VERDICT.md
VERDICT: confirmed [sec:low] ready

Reviewer: Claude Opus 5.5, the independent model family. The finder (EXP-U46) and the verifier (EXP-U46-ver, Gemini fallback after Fable declined) both ran on Gemini 4 Neon. This review covers commit `f6e79b1dc0cc948ab9257554a24c72f44915bf1c` on `QubesOS/openqa-tests-qubesos` main `75ca7bdbab520b1d09b50c30da3a412c19de3ac1`. That commit is still upstream main (anonymous clone on 14 Dec; the last upstream commit is from 11 Dec).

In short: the bug is real and the fix is correct. It is a security bug in Qubes' test infrastructure, not in Qubes OS. A stranger's pull request can make the openQA trigger API move server files into the public asset directory once a maintainer starts a routine test run. Priority is low. The verifier's container run on a real openQA stack is enough for a ready (non-draft) PR. Before posting, four things must change (section 6). The PR text must stop implying that Apache served the file symlinks. The proof folder must lose our internal names. The patch should drop about 15 dead lines; the diff is attached and gives the same result in all 32 of my test cases. And the queue item must record who wrote the patch.

## 1. Security grounds, kind and priority

Attacker: anyone who opens a pull request on a repository in `repo_allowlist`, which lists 12 QubesOS repositories by default in `api/gitlab_api.py`.

What they control: the archive of the `<version>:publish:repo` job in their pull request's GitLab pipeline. `get_job_from_pr()` picks that job by substring match from the pipeline linked in the PR's `continuous-integration/pullrequest` status. I checked the GitLab side independently. `ci_config_path` is the default `.gitlab-ci.yml` on qubes-core-admin, qubes-core-qrexec and qubes-linux-kernel. Their `pr-*` branches exist and are unprotected. GitLab keeps symlinks in artifacts: the real qubes-core-qrexec artifact (job 18935130851, downloaded anonymously) has two symlink entries made by Arch `repo-add`. So a changed `.gitlab-ci.yml` in the pull request decides what the archive contains.

Precondition: an allow-listed member comments `openQArun`, which is the routine way to test a pull request. The maintainer's review is a weaker gate than it looks. `run_test_pr()` reads the PR head when the webhook is handled (main line 509), and again when a queued command fires after CI (main lines 426-435). A push made after the review, while CI still runs, is therefore the commit whose archive gets unpacked.

Boundary: files on the openQA server outside `/var/lib/openqa/factory/repo/<buildid>/`. The service already treats pull request and comment input as untrusted (owner, repo, branch and user allow-lists, the webhook HMAC, argument regexes), so this crosses a boundary the code means to hold. It does not reach Qubes OS users, because packages and releases are signed outside openQA.

What was shown, by the verifier, on openSUSE Leap 15.6 with real openQA 5, Apache 2.4.58 (`configure-web-proxy -p apache`), PostgreSQL and openqa-cli, the API running as `geekotest:www`, everything on one filesystem:

- A symlinked top-level `repo` made the rename loop empty `/var/lib/openqa/db` (the API's `STATE_DIR`), `/var/lib/openqa/tests/qubesos/api` (the service's `WorkingDirectory`) and `~/.config/openqa` into `/assets/repo/<buildid>/`. Apache served the moved files with HTTP 200.
- File symlinks inside `repo/` were published, but stock Apache refused them with 403. The verifier's container has `Options None` in openSUSE's `httpd.conf`, and openQA's factory `<Directory>` block (checked upstream) sets no `Options`. Only the web UI daemon on localhost:9526 served them, and Apache does not proxy `/assets` to it (`ProxyPass /assets !`).

I reproduced the core of this myself against the code (section 5). On main, the outside directory was emptied and links leaving `repo/` were published. With the fix, every case was refused.

Attempts to refute or downgrade:

- "Maintainers review a PR before `openQArun`, and openQA already runs PR packages as dom0 on test machines." True, and it is the main reason for low priority. But the PR's packages run on a separate test machine, not on the openQA server, and the head re-read above lets a later push replace what was reviewed.
- "Production may keep `/var/lib/openqa/share` on its own filesystem, so `os.rename` fails with EXDEV." That limits which directories can be emptied, not whether the bug exists. Anything the service can write on the asset filesystem stays reachable. In the repository's own example setup (`openqa_vm_setup.md`: openSUSE, Apache, `chown -R geekotest /var/lib/openqa/tests/qubesos`), that includes the whole test distribution and the API code. Production was not checked.
- "Apache blocks file symlinks." In stock openSUSE Apache, yes. But the Arch update test (`extra-files/update/atestrepo.py`) points pacman at `https://openqa.qubes-os.org/assets/repo/<build>/vm/archlinux/pkgs`, whose `qubes-test.db` is a symlink. That suggests production follows at least some symlinks there. Not checked, so it stays out of the security claim.
- "The secrets that matter would be exposed." Not shown. The GitHub App key, webhook secret and GitLab tokens come from `/etc/default/gitlab-api` (root-owned directory, out of reach of the move). The documented openqa-cli key lives in `/etc/openqa/client.conf`. The `~/.config/openqa` case in the proof is the verifier's own placement. Don't claim key disclosure.

Kind: `sec`, not `bug`. An untrusted outsider makes a server-side service move files from outside its publish directory into it and serve them. That is a symlink-following flaw across the boundary the API enforces, demonstrated before the fix, with it and with it reverted, on the real openQA stack.

Priority: `low`, not `mid`. It needs a maintainer's `openQArun`. The damage stays on the project's test server: files the service can write on the asset filesystem get relocated and published, and testing breaks until they are restored. It has no effect on Qubes OS users or signed packages, and the production layout and proxy options are unverified.

## 2. Patch review: f6e79b1d against main 75ca7bdb

Facts checked: the bundle commit has parent 75ca7bdb. Author and committer are `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, with no `Co-authored-by` or `Signed-off-by` trailer. The subject is `api: unpack repo artifacts safely in a staging directory` (56 characters, the repo's `api:` prefix). The body has 10 lines wrapped at 71 characters or fewer, which is the C5.1 maximum. `git am` of the queued `.patch` on main gives the same tree as the bundle (`90ad3ef5`). The diff is +97/-26 in `api/gitlab_api.py` only and applies cleanly to current main. The repository has no CI lint. The file compiles on Python 3.12, which production already needs because the file uses PEP 701 nested quotes in f-strings.

Line by line (line numbers in the patched file):

- 304-317 `_resolve_repo_symlink`: resolves a link target lexically from the link's own directory inside `repo/`. It refuses absolute targets and any `..` that climbs above `repo/`. Correct. Because the publish step now renames `repo/` itself instead of flattening its children, relative links keep their meaning after publishing. That closes the escape-after-flattening case (`repo/a/l -> ../../repo/key.pub`).
- 320-331: same download as before; an archive that is not a zip gives 400.
- 334-356: every entry must be under `repo/` with no `..`. Symlink entries must sit below `repo/`, not be named like a directory, be UTF-8, and resolve inside `repo/`. Regular files, directories and mode-less entries are extracted; FIFOs and device entries are refused. Correct.
- 359-366: a private 0700 staging directory inside `TARGET_REPO_DIR` (same filesystem, so the final rename is atomic). `zipfile` itself never creates links and drops `..` and absolute components. Correct.
- 371-383: links are created only after all files exist, only to regular files that are not links themselves (so no chains and no directory links), and only where nothing exists yet. Correct.
- 384-390: one rename publishes the build. `finally` removes the staging directory on every path, exceptions included. Correct.

Remaining paths, as asked:

- Absolute paths: refused in entry names (`parts[0]` is `/`) and in link targets (`startswith('/')`).
- `..`: refused in entry names. In link targets it is allowed only while the path stays inside `repo/`.
- Hard links: the ZIP format has no hard-link entry, and `zipfile` creates none.
- Nested archives: never unpacked on the server. A nested zip is published as an ordinary file; I tested one that contains an absolute symlink.
- Also covered: a symlinked top-level `repo`, links to directories, link chains in either order, link and file name clashes, special files, entries outside `repo/`, corrupt and encrypted members, and the unzip exit-code-2 leftover that broke the first patch (b7290b44). No failure leaves anything behind.
- Unchanged from main and DoS-only: a zip bomb can still fill the disk, and `zf.read()` of a symlink entry has no size cap (memory).

Normal artifacts: every `openqa_repo` CI template (r4.1, r4.2, r4.3 and devel in qubes-continuous-integration) archives only `repo`. The only symlinks the CI scripts create are Arch `repo-add` links to files in the same folder, and the fix allows those. On the two real archives, main and the fix publish the same tree (contents, modes, link targets), except the empty `repo/` folder main leaves behind. No test reads that folder: the tests only use `$repo_url/key.pub`, `host`, `vm/...` and `vm/archlinux/pkgs`. The fix no longer copies file modes from the archive; it uses the service umask (systemd default 022). An executable file therefore becomes 0644, which does not matter for files served over HTTP.

Style and size, which need a change (R4 below):

- About 15 of the 97 added lines are dead or repeat another check:
  - the NUL checks on names and targets (`ZipInfo` already cuts names at NUL);
  - `name.startswith('/')` (already refused by `parts[0] != 'repo'`);
  - `seg in ('', '.')` (`PurePosixPath` never yields them);
  - `if not entries` (the `isdir` check covers it);
  - `os.path.islink(extracted_repo)` (`zipfile` cannot create links);
  - the `realpath`/`commonpath` re-check (`isfile` already fails through any link, and targets are lexically inside `repo/`);
  - `os.path.lexists(link_path)` (`os.symlink` raises `FileExistsError`, which is caught);
  - the `os.path.exists(repo_dir)` raise (a rename onto a non-empty directory fails anyway);
  - `os.chmod(extracted_repo, 0o755)` (`zipfile` already creates the folder with the umask; under a stricter umask it only widens the top folder).

  On 14 Dec Marek said he doesn't want unfiltered LLM output, and `qubes-code-quality` C8 row 6 requires every hunk to be needed.
- `_resolve_repo_symlink` is the only underscore-prefixed helper in a file whose other helpers have none.
- The rest reads like the file: `respond(400, ...)`, `os.path.join`, no comments, and one call replacing the two copied blocks.

A smaller design would keep `unzip` and only check links in the staging directory before the rename, at about 30 lines. I don't recommend switching to it. Dropping `unzip` takes a C archive parser out of the server's attack surface, and the tested design is sound.

## 3. Ready or draft

Ready. The changed code is a pure-Python unpack step with no WSGI- or proxy-specific logic. It ran as `geekotest:www` on a real openQA stack from the same family as the repository's own documented setup (openSUSE, Apache via `configure-web-proxy`, openqa-cli), with real production archives, before the fix, with it and with it reverted, and it scheduled real openQA jobs. Three things were not exercised: openqa.qubes-os.org itself (only maintainers can deploy there), uwsgi and the GitHub webhook route (both unchanged), and live GitHub and GitLab (served locally). None of them can change what `unpack_repo_artifact()` does. The PR states the one gap a reviewer needs to know: which directories share the production asset filesystem.

## 4. Duplicates

None. In `QubesOS/openqa-tests-qubesos`, anonymous GitHub searches for `symlink` and `unzip` return 0 items. `artifact` returns only #25 (SecureDrop test, unrelated), `author:faycalbaklouti` returns 0, and a PR title search for `api` returns 0. Judging by their titles (the core API quota was used up, so I couldn't list their files), none of the 5 open PRs (#53, #56, #64, #66, #69) is about `api/`. In `QubesOS/qubes-issues`, `gitlab_api` and `"publish:repo"` return 0, and the hits for `openQArun`, `openqa unzip` and `openqa symlink` (#11172, #10696, #10316, #7469) are unrelated. On our side, `tracker/docs/submissions.md` has no openqa-tests-qubesos submission. The JUDGE-QUEUE holds only this item and the withdrawn original in `held/`, and its done and claimed folders have nothing on openqa-tests-qubesos.

## 5. My own run (independent of the verifier)

Host `qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`, Python 3.12.3, UnZip 6.00 (Debian); KSM is irrelevant (no timing or memory claim). `independent-check/review_unpack_test.py` loads `_resolve_repo_symlink()` and `unpack_repo_artifact()` unchanged from the patched file (sha256 `4b70dc64...`, blob `1ee98355`). It runs main's code next to them (real `unzip` with stdin on `/dev/null`, as under systemd, then the rename loop) on the same archives. Only the HTTP download is stubbed. Both real archives were downloaded from GitLab (jobs 18935130851 and 18945262303).

| 32 archives | main 75ca7bdb | fix f6e79b1d | fix with the R4 trim |
|---|---|---|---|
| Real qubes-core-qrexec (Arch links) and qubes-core-admin | published | same files, modes and links, without the empty `repo/` | same as f6e79b1d |
| Symlinked `repo` to an outside directory (absolute, relative) | outside directory emptied | refused, nothing changed | same |
| Links to an outside file, escape after flattening, directory link, chains, `..`/`.`/empty/`//` targets, link-named directory | links published | refused | same |
| Names `../x`, `/abs/x`, `repo/../repo/x`, `C:/x`, FIFO, `repo` as a file, no `repo/`, file and directory clash, corrupt member | published, or error with a partial build directory left | refused, nothing left | same |
| Encrypted member; build directory already exists | error, partial files left; error | error (500), nothing left | same (`OSError` instead of `FileExistsError` in the second) |
| Harmless odd targets (`key.pub/`, `key.pub/../key.pub`) | published | published as broken links | same |

No case changed anything outside the target directory, and no case left a staging directory behind. The logs are `independent-check/review-run.jsonl` (f6e79b1d) and `review-run-trimmed.jsonl` (trimmed). A copy without lab names for the proof folder is in `proof-for-publish/QubesOS__openqa-tests-qubesos__safe-repo-artifact-unpack-function-check/`.

## 6. Required before posting

R1. PR title and visible text. Use the title `api: stop a PR's repo artifact from moving or exposing server files [sec:low]`: 67 characters before the suffix, and it says where the attacker comes from, per the 14 Dec rule. Replace everything above the first `<details>` in `EXP-U46-ver/finding-01/planned/pr-body.md` with `independent-check/pr-body-visible.md`, then keep the four folds and `Written with AI assistance.` last. The new text is 246 visible words by the D6 counter, and every part is within its D2.2 budget (37/60, 69/70, 48/60, a 3x3 table, 44/60). The current text says file symlinks "exposed `database.ini` via `openqa-webui`" and that `~/.config/openqa` was moved. Both overstate what a production reader should expect, for the reasons in section 1.

R2. Fold summaries in the same file. Replace these two lines:
- `<details><summary>Before (unmodified 75ca7bdb on openSUSE Leap 15.6 openQA + apache2): dir-symlinks move server files to /assets/repo (HTTP 200) and file-symlinks expose /etc/openqa/database.ini</summary>`
  with `<details><summary>Before (75ca7bdb on openSUSE Leap 15.6 with openQA and Apache): a symlinked repo folder moves server files into /assets/repo, and file symlinks are published (Apache refuses them, the web UI daemon serves them)</summary>`
- `<details><summary>Reverted (back to 75ca7bdb on openSUSE Leap 15.6 openQA + apache2): dir-symlink moves and file-symlink exposure reproduce again</summary>`
  with `<details><summary>Reverted (back to 75ca7bdb on openSUSE Leap 15.6 with openQA and Apache): the moves and the published file symlinks come back</summary>`

R3. Proof folder `EXP-U46-ver/proof-for-publish/QubesOS__openqa-tests-qubesos__safe-repo-artifact-unpack/`, before publishing:
- In `openqa-three-arm-e2e.log`, drop lines 58-88: the `=== COMPARISON: EXP-U46 patch b7290b44` section about our own withdrawn patch. Keep it in `raw-logs/` only.
- Rename the case `u46-patch-bypass` to `unzip-error-leftover` in the log and in `openqa_full_e2e.py`.
- Replace the headers `=== ARM 1: stock 75ca7bdb`, `=== ARM 2: revised fix f6e79b1d` and `=== ARM 3: reverted ...` with `=== stock 75ca7bdb`, `=== fix f6e79b1d` and `=== reverted (same tree as 75ca7bdb)`.
- Rename the log to `openqa-e2e.log`, and the README heading "Three-arm result" to "Stock, fix and reverted". D6 row 9 counts "arms" as internal vocabulary.
- Optionally drop the first line (`host=<container id> boot_id=...`).

R4. Code. Apply `independent-check/suggested-trim-on-top-of-f6e79b1d.diff` (+12/-27, giving +82/-26 against main) into the single commit, so the PR stays one commit. It removes only the dead lines listed in section 2 and renames the helper to `resolve_repo_symlink`. My harness gives the same outcome as f6e79b1d in all 32 cases; the only difference is the error type when the build directory already exists, a 500 either way. After applying it, rerun the verifier's `openqa_full_e2e.py` (stock, fix, reverted) in the same openSUSE openQA container plus `unpack_check.py`, publish those logs, and sign exactly that tree (C5.4).

R5. Patch provenance in the queue item. Fable 5.2 declined, and the Gemini fallback wrote f6e79b1d. Have Fable apply R4 if it will; otherwise record that the Gemini fallback wrote the patch and this review (Opus 5.5) wrote the trim. Record that this review is the second-family review.

## 7. Optional, not blocking

- Refuse symlink entries larger than 4 KiB before reading them: one line, `if zi.file_size > 4096: return False`. `zipfile` stops reading at the declared size. It only guards against a memory DoS.
- Refuse a link that doesn't resolve once created (`os.path.isfile(link_path)`), so odd targets like `key.pub/` are not published as broken links. Harmless either way.
- Shorten the commit body to 8 lines or fewer; it is at the C5.1 maximum of 10.
- Not for this PR: the head re-read in `run_test_pr()` (section 1) also lets a push after review change which packages run as dom0 on the test machines. The maintainers already note a related TOCTOU in `schedule_pr_build()`. It could become a separate tracker note.
[exit 0]