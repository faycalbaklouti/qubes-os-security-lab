# openqa-tests-qubesos: symlinks in a repo artifact reach files of the openQA server

Security grounds: the attacker is the author of a pull request on a repository that the openQA trigger API
accepts, and needs no rights there. In the three projects checked, GitLab starts a pipeline within seconds after a
pull request is opened and takes the CI configuration from the commit it builds. So the author controls what the
repo archive contains. The boundary is the build directory that the web server publishes. Symlinks in the archive
point outside it, to other files of the openQA server. The API then moves server files into the published build,
or publishes symlinks to them. The precondition is an `openQArun` comment from an allow-listed user. Both effects
were reproduced in a container with a real openQA instance, with a local stand-in for GitHub and GitLab. Only the
openQA server is affected, and no file that holds a key or a password was requested.

On `main` the API uses `unzip`, which restores the symlinks stored in the archive. With the fix the API refuses
such an archive and publishes nothing. It publishes real archives as before.

| | Commit | Tree |
|---|---|---|
| `main` | `75ca7bdbab520b1d09b50c30da3a412c19de3ac1` | `f48d7398d458ccd67a53e98d7215455adafd244b` |
| fix, as tested | `6fd1e920db7099126d614827b8234868733b5283` | `e407fbde02ddf49a6655b1862e340c435581597d` |
| fix reverted (`git revert` on top of the fix) | made in the test | `f48d7398d458ccd67a53e98d7215455adafd244b` |

The commit in the pull request has the tree `e407fbde02ddf49a6655b1862e340c435581597d` too. Its hash differs from
the tested one, because the commit was signed after the runs. The patch file here is the tested commit.

## Results on the openQA instance

Each row is one request as the API gets it in production. It is either the signed GitHub webhook of an
`openQArun` comment or the call that the CI job makes. The three logs in `openqa-stack/` hold every command and
its output.

| Archive | `main` | Fix | Fix reverted |
|---|---|---|---|
| only entry: the symlink `repo -> /var/lib/openqa/db`, while the `openQArun` command of another pull request is queued there | HTTP 200. The queued command is gone from `/var/lib/openqa/db` and lies in the build. Apache and nginx serve it (200). One job scheduled. | HTTP 500, `ValueError: unexpected symlink in repo artifact: 'repo' -> '/var/lib/openqa/db'`. Nothing published, the command stays queued, no job. | as `main` |
| only entry: the symlink `repo ->` the directory of the API itself | HTTP 200. `gitlab_api.py`, `gitlab-api.ini` and `gitlab-api.service` are gone from the checkout and lie in the build. Apache and nginx serve `gitlab_api.py` (200). | HTTP 500, the same error. The checkout is unchanged. | as `main` |
| `repo/key.pub` and symlinks to `/etc/openqa/database.ini`, `/etc/openqa/openqa.ini` and `/etc` | HTTP 200, the three symlinks are published. Apache answers 403 for each. nginx serves `openqa.ini` and `etc/passwd` (200). `database.ini` (mode 0640) is served when nginx passes `/assets` to the web UI and refused (403) when nginx reads the directory itself. | HTTP 500 at the first symlink, `database.ini`. Nothing published, no job. | as `main` |
| the symlink `leak -> /etc/openqa/openqa.ini`, then the entry `leak/x`, which makes `unzip` fail | HTTP 500 from `unzip`, but the build directory with the symlink stays. nginx serves the target (200), Apache answers 403. | HTTP 500, nothing left behind. | as `main` |
| no `repo` directory in the archive | HTTP 500, the build directory with the unpacked entry stays. | HTTP 500, nothing left behind. | as `main` |
| real archives: qubes-core-admin job 18945262303, qubes-core-qrexec job 18935130851, qubes-continuous-integration job 18933142895 | HTTP 200, published, one job each. | HTTP 200, one job each. The same hash over all file contents and the same hash over type, mode, path and symlink target of every entry as on `main`. | as `main` |

The reverted run differs from the run on `main` only in the build name (the minute of the run), the commit lines
and the names of temporary files.

## What has to keep working

Checked on `main` and with the fix, in the same logs:

- Both entry points publish a real archive and schedule a job. One is the `openQArun` webhook, the other the
  call of the CI job.
- The API queues an `openQArun` that arrives while the build still runs, and runs it when the pipeline finishes.
- The API keeps the two symlinks that `repo-add` creates in an Arch repository, the database and the file list.
  nginx serves the database symlink with the content of its target. Apache answers 403 for that symlink on
  `main` and with the fix.
- Published files are readable through the web server. The build directory is `drwxr-xr-x geekotest:www`, and
  the repository key and metadata answer 200 from all three web server set-ups.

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
creates no symlinks. The fix goes back to `zipfile` and creates the symlinks of an Arch repository itself. The alternative is to keep
`unzip` and look for symlinks afterwards. That search has to find every symlink that `unzip` made.
`function-check/check-after-unzip.log` shows one way it fails: a walk over the unpacked tree finds no symlink
below a directory that the archive stores with mode 0311 or 0444, although the symlink is there.

## Other behaviour that changes

- File and directory modes come from the umask of the service, because `zipfile` does not restore stored modes
  and times. The unit sets no umask, so systemd gives the service 0022. With it the real archives get the same
  modes as before, 0755 and 0644. A file stored as 0755 comes out as 0644.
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
- Three web server set-ups answer for `/assets`. Apache and the first nginx are set up by
  `configure-web-proxy`, and that nginx passes `/assets` to the web UI. The second nginx has the `/assets`
  location from the nginx files of openQA turned on, so it reads the files itself.
- A small stand-in answers for `api.github.com` and `gitlab.com` on the instance. The API code is unmodified:
  the hosts file points both names at the stand-in, and the service trusts a test certificate.
- The results do not depend on timing or memory. Kernel samepage merging was enabled on the container host.

## Who controls the archive

`who-controls-the-archive.log` is the output of the script next to it, which sends only anonymous read requests.
It covers three of the twelve repositories that the API accepts by default: qubes-core-admin, qubes-core-qrexec
and qubes-linux-kernel. For each of them it shows four facts. The GitLab project has no custom CI configuration
path. A bot mirrors a pull request to a branch that merges its head commit into the base. That branch is not
protected. Its first pipeline starts 10 to 16 seconds after the pull request is opened, in two cases for an
account with no association with the repository.

`real-archives.log` lists the entries of six real archives: GitLab keeps symlinks, and the only symlinks are the
two that `repo-add` creates.

`openqa.qubes-os.org-public-head.log` shows that openqa.qubes-os.org answers the Arch database symlink of an
existing build with the size of the symlink's target. So its web server follows a symlink inside a build. Nothing
else was requested from that host.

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

    curl -L -o archives/qubes-core-admin-18945262303.zip \
        https://gitlab.com/QubesOS/qubes-core-admin/-/jobs/18945262303/artifacts/download
    bash host-run.sh 75ca7bdbab520b1d09b50c30da3a412c19de3ac1 <commit of the fix>

GitLab removes job artifacts after some time. `real-archives.log` has the SHA-256 of the six archives used here.

The function-level check needs Python 3.12 and `unzip`:

    runuser -u nobody -- python3 -W ignore function-check/unpack_check.py api/gitlab_api.py archives/*.zip > result.jsonl
    python3 function-check/table.py result.jsonl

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
- `real-archives.py` and its log: entries and SHA-256 of six real archives.
- `openqa.qubes-os.org-public-head.log`: public response headers of openqa.qubes-os.org.

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Gemini 4 Neon and Claude Fable 5.2, patch by Claude Fable 5.2, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Fable 5.2.

Written with AI assistance.
