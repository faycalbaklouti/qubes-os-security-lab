# openqa-tests-qubesos: symlinks in a repo artifact reach files of the openQA server

Security grounds: the attacker is the author of a pull request on a repository that the openQA trigger API
accepts, and needs no write access to it. In the three projects checked, GitLab starts a pipeline for a merge of
the pull request within seconds and takes the CI configuration from that merge commit. So the author can be expected to control
what the repo archive contains. No pull request was opened to try it. The boundary is the build directory that the
web server publishes. Symlinks in a crafted archive can point outside it, to other files of the openQA server.
The API then moves server files into the published build, or publishes symlinks to them. The precondition is an
`openQArun` comment from an allow-listed user. GitHub search finds `openQArun` in comments on 84 pull requests of
the QubesOS organisation opened in 2026. Both effects were reproduced in a container with a real openQA instance, with a local
stand-in for GitHub and GitLab. Only files of the openQA server are affected.

On `main` the API uses `unzip`, which restores the symlinks stored in the archive. With the fix the API refuses
such an archive and publishes nothing. It publishes real archives as before.

The runs used these commits:

- `main`: commit `75ca7bdbab520b1d09b50c30da3a412c19de3ac1`, tree `f48d7398d458ccd67a53e98d7215455adafd244b`
- the fix: commit `6fd1e920db7099126d614827b8234868733b5283`, tree `e407fbde02ddf49a6655b1862e340c435581597d`
- the fix reverted, made in the test with `git revert` on top of the fix: tree
  `f48d7398d458ccd67a53e98d7215455adafd244b`, the tree of `main`

The commit in the pull request has the tree `e407fbde02ddf49a6655b1862e340c435581597d` too. Its hash differs from
the tested one, because the commit was signed after the runs. The patch file here is the tested commit.

## Results on the openQA instance

Each case is one request as the API gets it in production. It is either the signed GitHub webhook of an
`openQArun` comment or the call that the CI job makes. The three logs in `openqa-stack/` hold every command and
its output.

1. The only entry is the symlink `repo -> /var/lib/openqa/db`, and the `openQArun` command of another pull
   request is queued there.
   - `main`: HTTP 200. The queued command is gone from `/var/lib/openqa/db` and lies in the build. Apache and
     both nginx configurations serve it (200). One job is scheduled.
   - Fix: HTTP 500, `ValueError: unexpected symlink in repo artifact: 'repo' -> '/var/lib/openqa/db'`. Nothing
     is published, the command stays queued, and no job is scheduled.
2. The only entry is the symlink `repo` to the directory of the API itself.
   - `main`: HTTP 200. The script, the ini file and the unit file of the API are gone from the checkout and lie
     in the build. Apache and both nginx configurations serve `gitlab_api.py` (200). One job is scheduled.
   - Fix: HTTP 500, the same error. The checkout is unchanged.
3. The archive has `repo/key.pub` and symlinks to `/etc/openqa/database.ini`, `/etc/openqa/openqa.ini` and
   `/etc`.
   - `main`: HTTP 200, and the three symlinks are published. Apache answers 403 for each. Both nginx
     configurations serve `openqa.ini` and `etc/passwd` (200). `database.ini` has mode 0640. It is served when
     nginx passes `/assets` to the web UI, and refused with 403 when nginx reads the directory itself. One job
     is scheduled.
   - Fix: HTTP 500 at the first symlink, `database.ini`. Nothing is published, and no job is scheduled.
4. The archive has the symlink `leak -> /etc/openqa/openqa.ini` and then the entry `leak/x`, which makes `unzip`
   fail.
   - `main`: HTTP 500 from `unzip`, but the build directory with the symlink stays. Both nginx configurations
     serve the target (200), and Apache answers 403.
   - Fix: HTTP 500, and nothing is left behind.
5. The archive has no `repo` directory.
   - `main`: HTTP 500, and the build directory with the unpacked entry stays.
   - Fix: HTTP 500, and nothing is left behind.
6. Three real archives: qubes-core-admin job 18945262303, qubes-core-qrexec job 18935130851 and
   qubes-continuous-integration job 18933142895.
   - `main`: HTTP 200, published, one job each.
   - Fix: HTTP 200, one job each. The hash over all file contents is the same as on `main`, and so is the hash
     over type, mode, path and symlink target of every entry.

With the fix reverted, every case gives the result of `main`. That run differs from the run on `main` only in
the build name (the minute of the run), the commit lines and the names of temporary files.

## What has to keep working

Checked on `main` and with the fix, in the same logs:

- Both entry points publish a real archive and schedule a job. One is the `openQArun` webhook, the other the
  call of the CI job.
- The API queues an `openQArun` that arrives while the build still runs, and runs it when the pipeline finishes.
- The API keeps the two symlinks that `repo-add` creates in an Arch repository, the database and the file list.
  nginx serves the database symlink with the content of its target. Apache answers 403 for that symlink on
  `main` and with the fix.
- Published files are readable through the web server. The build directory is `drwxr-xr-x geekotest:www`, and
  the repository key and metadata answer 200 from Apache and from both nginx configurations.

No worker was attached to the instance, so the scheduled jobs did not run.

## Function-level check

The check takes the unzip and rename code of `main` and the new helper from the patched file. It runs both on
the same archive in fresh directories, as an unprivileged user. Only the download is replaced. For each archive
it records what each of them published, whether a file outside the build directory moved, and which symlinks
point out of their own directory. Of the 59 archives, six are real and 53 are built for one property each. All
59 gave the expected result. The table is `function-check/result.md`.

The six real archives come out the same from both, entry by entry, apart from the empty `repo` directory that
`main` leaves in every build.

## Why `zipfile` again

This code used `zipfile` until commit 500709b (June 2024). That commit moved it to `unzip`, because the module
creates no symlinks. The fix goes back to `zipfile` and creates the symlinks of an Arch repository itself. The
helper unpacks into a temporary directory next to the builds and renames `repo` into place. It accepts one kind
of symlink: its target is a bare file name, and the file with that name beside it is a regular file. Both entry
points call the helper.

The alternative is to keep `unzip` and look for symlinks afterwards. That search has to find every symlink that
`unzip` made. `function-check/check-after-unzip.log` shows one way it fails: a walk over the unpacked tree finds
no symlink below a directory that the archive stores with mode 0311 or 0444, although the symlink is there.

## Other behaviour that changes

- File and directory modes come from the umask of the service, because `zipfile` does not restore stored modes
  and times. The unit sets no umask, so systemd gives the service 0022. With it directories come out as 0755
  and files as 0644, which are the modes in the real archives. An executable file stored as 0755 comes out as
  0644.
- A build no longer contains an empty `repo` directory.
- A refused or broken archive leaves nothing in the repo directory. `main` leaves a partial build.
- If an empty directory with the name of the build already exists, the build replaces it. `main` fails there.
  The fix does not replace a directory with content.
- The API drops entries outside `repo/`, so they never reach the build.
- The API refuses a symlink to another symlink, also when both are in the same directory. No real archive has
  one.

## The test instance

- The container image is `registry.opensuse.org/devel/openqa/containers15.6/openqa_webui`. It has openSUSE Leap
  15.6, openQA 5.1770752472, PostgreSQL 16, Apache 2.4.58, nginx 1.21.5, unzip 6.00 and Python 3.12.13.
- Package versions, the nginx configuration, owners and modes are in `openqa-stack/environment.log`.
- The API runs the way its unit file starts it: uwsgi with the shipped ini file, user `geekotest`, group `www`,
  umask 0022. uwsgi comes from pip in a Python 3.12 environment, because the file needs Python 3.12 and the
  uwsgi plugin of Leap 15.6 is built for Python 3.6.
- Apache and two nginx configurations answer for `/assets`. `configure-web-proxy` sets up Apache and the first
  nginx, and that nginx passes `/assets` to the web UI. The second nginx has the `/assets` location from the
  nginx files of openQA turned on, so it reads the files itself.
- `database.ini` on the instance holds `dsn = DBI:Pg:dbname=openqa` and no password. `client.conf` holds the
  API key of the instance and has the same owner and mode, 0640 for the openQA user. No run requested it.
- A small stand-in answers for `api.github.com` and `gitlab.com` on the instance. The API code is unmodified:
  the hosts file points both names at the stand-in, and the service trusts a test certificate.
- The results do not depend on timing or memory. Kernel samepage merging was enabled on the container host.

## Who controls the archive

`who-controls-the-archive.log` is the output of the script next to it, which sends only anonymous read requests.
It covers three of the twelve repositories that the API accepts by default: qubes-core-admin, qubes-core-qrexec
and qubes-linux-kernel. For each of them it shows four facts. The GitLab project has no custom CI configuration
path. A bot mirrors a pull request to a branch that merges its head commit into the base. That branch is not
protected. Its first pipeline starts 10 to 16 seconds after the pull request is opened, in two cases for an
account with no association with the repository. The log does not show a pull request that changes the archive,
because none was opened.

The code of the API at `main` shows which commit the API takes after an `openQArun` comment. No run tested this
part. When the comment arrives, `run_test_pr()` reads the pull request and takes its head commit at that time
(line 509 of `api/gitlab_api.py`). It then looks for the `publish:repo` job in the statuses of that commit
(lines 267 to 297). If that job has succeeded, the API unpacks its archive right away. If the lookup finds the
job still running, the API stores the comment (lines 530 to 557). For `devel` it looks for two job versions in
turn and stores the comment when the last lookup finds a running job. `github_event()` handles it again on the next pipeline status that GitHub
reports for that commit, whatever the status is (lines 422 to 435). That second call reads the pull request again
and takes its head commit at that time. This matters when the comment comes before the `publish:repo` job has
succeeded. Then a commit pushed in the meantime takes the place of the one the requester reviewed.

`openqarun-count.log` is the output of the script next to it. GitHub search finds `openQArun` in comments on
193 pull requests of the QubesOS organisation. 84 of them were opened in 2026, and 6 in the 30 days before
14 December 2026. The search does not tell a command from a mention, and it does not check who wrote the
comment or whether the API accepts the repository. A command that sets `PR_LABEL=` schedules a combined build
instead and unpacks no archive.

`real-archives.log` lists the entries of six real archives: GitLab keeps symlinks, and the only symlinks are the
two that `repo-add` creates.

`openqa.qubes-os.org-public-head.log` holds what was requested from openqa.qubes-os.org: the public job list,
and HEAD requests for a few files of two builds. In the archive of one of these builds, the Arch database is a
symlink to a file beside it, and the requests for both return the same length and ETag. So the web server there
probably follows a symlink to a file in the same directory. The log says nothing about a symlink that points out of a build.
Nothing else was requested from that host.

## Not covered

- No pull request was opened and no GitLab pipeline was started. The archives came from the stand-in.
- Nothing was sent to the API on openqa.qubes-os.org. Which directories there share a file system with the
  builds, and which user its web server runs as, is not known.
- The scheduled jobs did not run.
- Nothing limits the size of what an archive unpacks to, on `main` or with the fix.

## Run it again

`host-run.sh` starts the container, sets it up, runs the three passes and removes the container. It expects two
things next to it: a clone of the repository with the fix commit as `repo`, and the three real archives in
`archives/`. The archives are public job artifacts:

```sh
curl -L -o archives/qubes-core-admin-18945262303.zip \
    https://gitlab.com/QubesOS/qubes-core-admin/-/jobs/18945262303/artifacts/download
bash host-run.sh 75ca7bdbab520b1d09b50c30da3a412c19de3ac1 <commit of the fix>
```

GitLab removes job artifacts after some time. `real-archives.log` has the SHA-256 of the six archives used here.

The function-level check needs Python 3.12 and `unzip`:

```sh
runuser -u nobody -- python3 -W ignore function-check/unpack_check.py \
    api/gitlab_api.py archives/*.zip > result.jsonl
python3 function-check/table.py result.jsonl
```

## Files

- `0001-api-refuse-unexpected-symlinks-in-a-repo-artifact.patch`: the fix.
- `openqa-stack/before-main.log`: the run on `main`.
- `openqa-stack/after-fix.log`: the run with the fix.
- `openqa-stack/reverted.log`: the run with the fix reverted.
- `openqa-stack/environment.log`: versions, configuration, owners and the three tree hashes.
- `openqa-stack/checks.log`: compile and pyflakes on both trees, with the same single warning that `main` has.
- `openqa-stack/setup.log`: output of the set-up.
- `openqa-stack/server-logs-tail.log`: the last lines of the web server logs.
- `openqa-stack/image.txt`: id and date of the container image.
- `openqa-stack/scripts/`: the scripts that set up the instance and run the cases.
- `function-check/`: the check, the script that prints the table, the table and the raw data.
- `function-check/check-after-unzip.py` and its log: the search for symlinks after `unzip`.
- `who-controls-the-archive.py` and its log: public facts about the pipelines of pull requests.
- `openqarun-count.py` and its log: how many pull requests have an `openQArun` comment.
- `real-archives.py` and its log: entries and SHA-256 of six real archives.
- `openqa.qubes-os.org-public-head.log`: public response headers of openqa.qubes-os.org.

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Gemini 4 Neon and Claude Fable 5.2, patch by Claude Fable 5.2, review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.

<!-- models: QubesOS/openqa-tests-qubesos#70 -->
## Models used for each step of QubesOS/openqa-tests-qubesos#70

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Neon (24 messages with text or tool calls), Gemini 4 Carbon (3) and Claude Opus 5.5 (18) in lane EXP-U46, 14 Dec (transcript /srv/lanes/EXP-U46/out.jsonl on aws2). RESUBMIT-ATTRIB/attribution.json has no entry for this PR: it was opened at 22:02 UTC on 14 Dec, after RESUBMIT-ATTRIB and DEEP-ATTRIB ran (14:51 and 15:40 UTC). |
| verification | Gemini 4 Neon (59 messages) and Claude Fable 5.2 (6 messages, then declined) in lane EXP-U46-ver, 14 Dec; proof of the shipped tree e407fbde by Claude Fable 5.2 in lane EXP-U46-FABLE-PR, 14 Dec (function check of 59 archives, the three passes on the openQA instance, compile and pyflakes); compile and pyflakes on base and head again by Claude Opus 5.5 in this lane, 16 Dec |
| code | Claude Fable 5.2 in lane EXP-U46-FABLE-PR, 14 Dec: all four edits of api/gitlab_api.py and the commit are anthropic/claude-fable-5-2 messages in /srv/lanes/EXP-U46-FABLE-PR/out.jsonl; reused unchanged (commit 077adcd, tree e407fbde). The earlier patch f6e79b1d by Gemini 4 Neon (lane EXP-U46-ver) is not used. |
| review | Claude Opus 5.5: independent review, lane EXP-U46-PR-REVIEW, 14 Dec (47 messages, all claude-opus-5-5; an earlier attempt of that lane on GPT 6.3 Astra and Gemini 4 Neon is not the review of record), GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, Gemini 4 Carbon and Claude Fable 5.2: council rounds 1 to 12 of lane EXP-U46-FABLE-PR, 14 Dec, with shape round 4 on tree e407fbde (three times ship), Claude Opus 5.5: judge of the first post, 14 Dec, GPT 6.3 Astra: shape round on tree e407fbde (ship) and plan rounds 1 and 2, this lane, 16 Dec, GPT 6.3 Astra: cut-only prose rounds 1 and 2 with the fresh-reader test, this lane, 16 Dec (both clean) |
| text | Claude Opus 5.5 through prose_writer.py in a clean context (5 runs, all claude-opus-5-5; run 5 taken, then cut-only rounds); fact sheet, decision, plan, council answers, disclosure sentence, push notes and queue item by Claude Opus 5.5 in this lane (transcript all anthropic/claude-opus-5-5). It replaces the body of 14 Dec by Claude Fable 5.2 and Claude Opus 5.5.; hold fix 1 (16 Dec): PROOF_URL replaced with the proof README permalink by Claude Opus 5.5 in this lane, no other change; hold fix 2 (16 Dec): body.md replaced with prose round 2's cut text byte for byte (cut 4 taken, as the pre-judge and ORCHESTRATOR-DECISIONS.md 09:42Z ask), PROOF_URL filled with the proof README permalink, by Claude Opus 5.5 in this lane; no sentence written by the lane |
| kind judgement | Claude Opus 5.5: [sec:low] in the independent review (lane EXP-U46-PR-REVIEW, 14 Dec), agreed by the judge (Claude Opus 5.5, 14 Dec) and kept by this lane (Claude Opus 5.5, 16 Dec) |
<!-- /models: QubesOS/openqa-tests-qubesos#70 -->
