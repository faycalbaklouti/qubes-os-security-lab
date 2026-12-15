# Evidence index for the pages in docs-prose.patch

The pages are new files of the tracker (github.com/faycalbaklouti/qubes-os-security-lab): one advisory, one audit
notes page and five proof READMEs. They are documentation for users and maintainers, not a PR body or an issue.
Every claim should match a raw file. All paths below are readable on this host.

Tracker clone with the new files: `/srv/lanes/FINDINGS-EXP-U46/tracker` (referred to as T).
Source trees at the audited commits: `/srv/lanes/FINDINGS-EXP-U46/srcrepos/` (referred to as SR).
Raw lane material, unscrubbed: `/srv/lanes/FINDINGS-EXP-U46/src/`.

The folder `T/proofs/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks/` is the published proof of
QubesOS/openqa-tests-qubesos#70 (tracker commit 4c136ed6, part of the base). Its README had its own council and is
context only: it is not part of the artifact, and the patch does not change it.

## Advisory 75 (openQA trigger API)

| Claim | Where to check it |
|---|---|
| Twelve repositories by default; the commenter is checked only when `USER_ALLOWLIST` is set (default: not set); the test instance set it | `SR/openqa-tests-qubesos/api/gitlab_api.py` lines 37, 40, 149-154, 416-419; `.../openqa-stack/scripts/setup.sh` line 116; unit file `api/gitlab-api.service` (`EnvironmentFile`) |
| Author controls the archive: no custom CI path, bot mirrors to an unprotected branch, first pipeline after 10 to 16 s (three repositories) | `T/proofs/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks/who-controls-the-archive.log` |
| On `main`: `repo -> /var/lib/openqa/db` empties the directory, files served 200 by Apache and both nginx setups | `.../openqa-stack/before-main.log`, section "archive whose only entry is the link repo -> /var/lib/openqa/db" |
| On `main`: the API's own files leave the checkout and are served | same log, section "repo -> /var/lib/openqa/share/tests/qubesos/api" |
| On `main`: symlinks to `openqa.ini`, `database.ini`, `/etc`; Apache 403; nginx 200 for `openqa.ini` and `etc/passwd`; `database.ini` 200 only when nginx passes `/assets` on | same log, section "repo/key.pub and the links"; mode 0640 in `.../openqa-stack/environment.log` |
| On `main`: `unzip` fails, the symlink stays, nginx serves the target | same log, section "leak -> /etc/openqa/openqa.ini followed by the entry leak/x" |
| With the fix: HTTP 500, nothing published or moved, no job; real archives with the same hashes | `.../openqa-stack/after-fix.log` (compare the two sha256 lines per real archive with `before-main.log`) |
| Reverted run equals `main` | `diff before-main.log reverted.log` differs only in build minute, commit lines and temporary names |
| The only requests to openqa.qubes-os.org: job list (GET) and headers of four files in each of two builds; it answers as nginx and returns the Arch database symlink with the size of its target | `.../openqa.qubes-os.org-public-head.log` |
| The API calls `unzip` in two places: for a run that a CI job requests and for an `openQArun` comment | `SR/openqa-tests-qubesos/api/gitlab_api.py` line 346 in `run_test()` (route `/api/run_test`, lines 299-300) and line 573 in `run_test_pr()` (line 489) |
| `unzip` since commit 500709b (June 2024) | `git -C SR/openqa-tests-qubesos log -1 500709b` |
| `grep -c "'unzip'"` prints 2 on `main` and 0 with the fix; `git apply` gives tree e407fbde; 47 insertions, 26 deletions | re-run by the author on 14 Dec; `/srv/lanes/FINDINGS-EXP-U46/work/gitlab_api.main.py` and `gitlab_api.fixed.py` |
| Patch command and function check as written in the advisory (`runuser`, `/tmp` paths, `python3.12`): apply exit 0; `53 archives, 0 not as expected with the patched code`; unfixed file stops with `AssertionError: unpack_repo_artifact() not found in <file>` | re-run by the author on 14 Dec in a sandbox copy of the checkout; script `.../function-check/unpack_check.py` |
| `git status` output after the API moved its own files | `.../openqa-stack/before-main.log`, section "repo -> /var/lib/openqa/share/tests/qubesos/api" |
| Made-up credentials read in earlier runs | `T/proofs/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks-audit-runs/harness/stock-run.log` line 5; `.../openqa-apache/openqa-e2e.log` line 51 |
| A comment with `PR_LABEL` unpacks no archive: HTTP 400 for a malformed or empty label, HTTP 404 without a GitLab trigger (the token is `None` by default), and only otherwise a pipeline with `ref` `main` | `SR/openqa-tests-qubesos/api/gitlab_api.py` lines 43, 440-442, 466 and 511-514; `T/proofs/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks/README.md` line 158 |
| The API reads the pull request again for a queued command | `gitlab_api.py` lines 425-435 and 502-509 |
| The Arch update test downloads the database symlink | `SR/openqa-tests-qubesos/extra-files/update/atestrepo.py` lines 60-64 |
| KSM on where the instance ran; no worker attached; nothing sent to production | the published folder's README, sections "The test instance" and "Not covered" |
| The allow-list check reads the environment of the running service; the seven stand-in cases | `T/proofs/QubesOS__openqa-tests-qubesos__user-allowlist-check/allowlist-standin.log` and `.sh`; unit file `SR/openqa-tests-qubesos/api/gitlab-api.service` (`EnvironmentFile=-`, `ExecStart=/usr/sbin/uwsgi`, `User=geekotest`) |
| `geekotest` owns the checkout in the setup notes | `SR/openqa-tests-qubesos/openqa_vm_setup.md` line 300 |
| Every revision since `500709b`: both `unzip` calls unchanged | `git -C SR/openqa-tests-qubesos blame -s 75ca7bdb -- api/gitlab_api.py` (lines 346 and 573 blame to 500709be) |
| PR #70: opened 14 Dec 22:02 UTC, head 077adcd1 with tree e407fbde, no comment or review; its text gives the precondition as an allow-listed user | `/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT/QubesOS__openqa-tests-qubesos__70.json` on the lab host (snapshot 15 Dec 09:56 UTC); `JUDGE-QUEUE/done/EXP-U46-FABLE-PR.md` |
| `database.ini` is `geekotest:root` 0640 and holds no password; nginx answers per setup | `.../openqa-stack/environment.log` line 40; `.../openqa-stack/before-main.log` lines 135-141 |
| `git status` as root on a checkout of another user stops with `detected dubious ownership`; as the owner it lists the deleted file (git 2.43); the test instance had `safe.directory "*"` | `/srv/lanes/FINDINGS-EXP-U46/git-owner-check.sh` and `.log` (15 Dec, this host); `.../openqa-stack/scripts/host-run.sh` line 24 |
| With the fix every crafted archive got HTTP 500, no job, nothing in `factory/repo`; `main` already answered 500 for the broken archive | `.../openqa-stack/after-fix.log` lines 79-140; `.../openqa-stack/before-main.log` lines 146-148 |
| Both rename loops are older than `500709b` | `git -C SR/openqa-tests-qubesos blame -s 75ca7bdb -- api/gitlab_api.py` (lines 348-349 `c0e18589`, 2021; 575-576 `acb2cd8b`, 2022) |
| Chroot cache reuse in the RPM, Debian and Arch plugins; the Windows plugin creates no chroot | `SR/qubes-builderv2/qubesbuilder/plugins/chroot_deb/__init__.py` lines 64-98, `chroot_archlinux/__init__.py` lines 125-160, `chroot_windows/__init__.py` lines 46-67 |
| Only build and sign stages write packages into the local repository | `grep -rn 'provision_local_repository(\|clean_local_repository(' SR/qubes-builderv2/qubesbuilder`; `template` and `installer` only copy it into a cage |
| The gap that #274 fixes | the text of QubesOS/qubes-builderv2#274 in `GITHUB-SNAPSHOT/QubesOS__qubes-builderv2__274.json` on the lab host |
| Model credits: finding, verification, review, patch and its reviewers | model record in `/srv/qubes-lab/runs/completion-20261212/EXP-U46-FABLE-PR/SUMMARY.md` (lab host), from the lanes' transcripts; patch rounds 2, 3, 4 and 6 in `COUNCIL/EXP-U46-FABLE-PR/` (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5) |

## Audit notes page

| Claim | Where to check it |
|---|---|
| First fix refuses the real qubes-core-qrexec archive and leaves a symlink when `unzip` fails | `T/proofs/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks-audit-runs/openqa-apache/openqa-e2e.log` lines 77 and 86 |
| Second pass: three directories emptied, Apache serves the moved files; file symlinks 403 on Apache, 200 from the web UI daemon | same log, lines 47 and 50-52 |
| Second fix: 2 real archives 200, 11 crafted archives 400 | same log, lines 105-119 |
| The moved `client.conf` was placed by the test | `.../openqa-apache/openqa_full_e2e.py`, function `reset_state` |
| Independent review narrowed the Apache and `client.conf` statements | `/srv/lanes/FINDINGS-EXP-U46/src/EXP-U46-PR-REVIEW/VERDICT.md` section 1 |
| Finding 2 on the unchanged code; the tried patch refuses `python3:any`; the Debian parser passes it on | `T/proofs/QubesOS__qubes-builderv2__list-deps-option-like-names/*.log` |
| Finding 3 | `T/proofs/QubesOS__qubes-builderv2__qubesbuilder-absolute-paths/*.log`; `SR/qubes-builderv2/qubesbuilder/plugins/fetch/__init__.py` lines 399-470 and 475-600; `common.py` lines 51, 90-107, 132-147 |
| Default verification mode is a signed tag | `SR/qubes-builderv2/qubesbuilder/config.py` lines 541-548 |
| Finding 4 refuted | `T/proofs/QubesOS__qubes-builderv2__copy-out-staging-symlinks/*.log`; `SR/qubes-linux-utils/qrexec-lib/validator-test.c` lines 278-290; `unpack.c` line 314 |
| No executor mounts `artifacts/`; only mount is `/dev/loop-control` | `SR/qubes-builderv2/qubesbuilder/executors/container.py` lines 109-160, 220-232 |
| Chroot cache reuse key; consumers use the cache as it is | `plugins/chroot_rpm/__init__.py` lines 64-95, 228; `plugins/build_rpm/__init__.py` lines 285-350 |
| `is_safe_dep()` accepts a name, or a name, an operator from `_OPS` and a version; it refuses `..` components and characters outside its pattern, and accepts file paths; the tried patch keeps them | `SR/qubes-builderv2/qubesbuilder/cli/cli_list_deps.py` lines 46-48 and 52-71; `tests/test_cli_list_deps.py` lines 74-85 (`/etc/fedora-release` at line 80) and 140-142; `T/proofs/QubesOS__qubes-builderv2__list-deps-option-like-names/list-deps-safe-dep.patch` (the new pattern lets a name start with `/`) and `list-deps-tests.log` |
| The templates for R4.2, R4.3 and devel take their chroot caches from `main` of qubes-builderv2; R4.1 uses the older script | `SR/qubes-continuous-integration/devel/gitlab-base.yml` line 73, `r4.2/gitlab-base.yml` line 72, `r4.3/gitlab-base.yml` line 73, `scripts/gitlab-chrootv2` line 13; `r4.1/gitlab-base.yml` lines 91, 115 and 137 |
| The stage is called `prep`; the build plugins for RPM, Debian and Arch and the RPM prep plugin copy from `cache/chroot/`, the other prep plugins and Windows don't | `SR/qubes-builderv2/qubesbuilder/common.py` lines 32-41; `plugins/source_rpm/__init__.py` lines 52 and 247-258; `plugins/build_rpm/__init__.py` lines 286-294; `plugins/build_deb/__init__.py` lines 289-302; `plugins/build_archlinux/__init__.py` lines 303-322; `grep -rn 'cache_dir\|"chroot"' SR/qubes-builderv2/qubesbuilder/plugins/source_*` finds only `source_rpm` |
| `distfiles/`: host verifies downloads by URL; git archives verified in the cage | `plugins/fetch/__init__.py` lines 399-470 (git archive), 475-600 (download and `verify-file`) |
| Local repository without signature checks | `plugins/chroot_rpm/mock/fedora.cfg` line 65; `plugins/build_deb/__init__.py` line 249 |
| `needs`, verification mode, maintainers, executor from `builder.yml` | `config.py` lines 433-495, 525-566, 640-680 |
| Cycle detection and stage order | `jobs.py` lines 150-225 |
| Source hash is SHA-512 over the tree without `.git` and `.gitignore` matches; skip logic | `component.py` lines 271-300; `plugins/build_rpm/__init__.py` lines 188-205 |
| Fetch: default signed tag, lower modes, skipped and forced fetch | `plugins/fetch/__init__.py` lines 139-173, 420-427, 489-496; `config.py` lines 541-548 |
| Publish checks the RPM signature | `plugins/publish_rpm/__init__.py` lines 246-252 |
| `qb cleanup distfiles` | `cli/cli_cleanup.py` lines 52-70; directories in `config.py` lines 363-411 |
| Windows SSH executor ignores the `scp` exit status | `executors/windows.py` lines 292-382; `executors/__init__.py` lines 178-199 |
| `qubesbuilder.TriggerBuild` name check | `SR/qubes-builderv2-github/rpc-services/qubesbuilder.TriggerBuild` lines 27-54 |
| CI: `publish:repo` archives `repo`, generated key; caches from `main` of the builder; job token and branch allow-list | `SR/qubes-continuous-integration/devel/gitlab-base.yml` lines 164-180; `scripts/gitlab-chrootv2` line 13; `scripts/start-openqa-repo`; `gitlab_api.py` lines 186-221 |
| The GitLab templates and the scripts they call name no secret apart from the job token; `scripts/gitlab-deploy` is a Travis script that reads `GITHUB_API_TOKEN`, and no file calls it | `git -C SR/qubes-continuous-integration grep -nE '[$][{]?[A-Za-z_]*(TOKEN\|KEY\|SECRET\|PASS\|CRED\|PRIVATE)' 47b178b8` lists only `scripts/gitlab-deploy` lines 14 and 23, `scripts/start-openqa-iso` line 22 and `scripts/start-openqa-repo` line 45; `git grep gitlab-deploy 47b178b8` finds no caller; the two job-token endpoints are routes of `gitlab_api.py` (lines 299 and 626) |
| `openQArun` parameter checks: four values without a label; with a label only the label, then 14 allow-listed variables to a pipeline on `main`; the first check matches anything | `gitlab_api.py` lines 444-468, 491-527 |
| Prerequisites of the builder scripts: five Python packages, tested in a fresh virtual environment | re-run by the author on 14 Dec; imports in `SR/qubes-builderv2/qubesbuilder/component.py` lines 32-36 and `plugins/__init__.py` line 24 |
| The Debian parser passes `python3:any` on | `T/proofs/QubesOS__qubes-builderv2__list-deps-option-like-names/debian-qualifier.log` |
| Only `init-cache` plugins copy out into `cache/chroot/` | `grep -rn cache_dir SR/qubes-builderv2/qubesbuilder/plugins` |

## Decisions the pages make

See `/srv/lanes/FINDINGS-EXP-U46/PLAN.md`: folder `02` and number 75, the published proof folder linked instead of
copied, one folder for the earlier runs, one for the allow-list stand-in, lists instead of wide tables so that the
pages read on a phone. The path of the audit
page is fixed by the brief (`BRIEF-EXCERPT.md`).
