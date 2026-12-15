A PR author can make the openQA trigger API move server files into a published build, or publish symlinks to them, if they control the repo archive. An allow-listed user must first request a test run with an `openQArun` comment. The requester can review the changes in the PR. The API uses the current PR head when it handles the request, which can differ from the revision the requester reviewed.

Security grounds: the attacker is the author of a PR on a repository the API accepts, and needs no write access to it. In the three projects I checked, GitLab starts a pipeline for a merge of the PR within seconds and takes the CI configuration from that merge commit. So I expect the author can change what the repo archive contains. Symlinks in a crafted archive can reach across the boundary of the published build directory, to other files of the openQA server. Only files of the openQA server are affected. I reproduced both effects in the openQA container image from openSUSE, with the builds served by Apache and by two nginx configurations:

| Archive | `main` | Patched |
|---|---|---|
| a symlink `repo` to `/var/lib/openqa/db` | HTTP 200. The queued `openQArun` command of another PR moves into the build, where Apache and nginx serve it. | HTTP 500. Nothing is moved or published. |
| symlinks in `repo/` to two openQA configuration files and to `/etc` | HTTP 200. The symlinks are published. Both nginx configurations serve `openqa.ini` and `etc/passwd`. The one that passes `/assets` to the web UI also serves `database.ini` (mode 0640). Apache answers 403. | HTTP 500 at the `database.ini` symlink. Nothing is published. |
| the real qubes-core-qrexec archive with its two Arch symlinks | HTTP 200. The build is published and one job is scheduled. | HTTP 200. The same files, modes and symlinks are published, without the empty `repo` directory that `main` leaves. One job is scheduled. |

`unzip` restores the symlinks stored in the archive. The rename loop then follows a symlink named `repo` and moves the content of its target directory into the build. Other symlinks stay in the published build. In the archive of an existing build, the Arch database is a symlink to a file beside it. On openqa.qubes-os.org, HEAD requests for both return the same length and ETag, so I think the web server there follows symlinks to files in the same directory.

The API now unpacks with `zipfile` again, into a temporary directory next to the builds, and publishes only `repo/`. It re-creates only symlinks whose target is the bare name of a regular file beside them, as `repo-add` makes them for Arch. The API refuses an archive with any other symlink. Commit 500709b switched to `unzip` because `zipfile` creates no symlinks. Checking after `unzip` with `os.walk()` misses symlinks below a directory stored with mode 0311.

`zipfile` doesn't restore stored modes and times, so the service umask now decides the modes. With the default umask 0022 the real archives kept their modes. An executable file stored as 0755 came out as 0644.

GitHub and GitLab were local stand-ins: I opened no PR and sent nothing to the trigger API on openqa.qubes-os.org. No worker ran the scheduled jobs. Logs and scripts: <PROOF_URL>

<details><summary>Before: main 75ca7bdb in the container (three real archives, then five crafted ones)</summary>

Each `http` line gives the status from Apache and from the two nginx configurations. `Apache` is set up by `configure-web-proxy -p apache`. `nginx` is set up by `configure-web-proxy -p nginx` and passes `/assets` to the openQA web UI. `nginx with the /assets location` adds `location /assets { include vhosts.d/openqa-assets.inc; }`, so nginx reads the files itself. The API runs under uwsgi as its unit file starts it. No worker is attached, so scheduled jobs don't run.

```text
{{environment.log}}
```

```text
{{before-main.log}}
```

</details>

<details><summary>After: the patched code in the same container</summary>

The commit hash is the one before signing. The tree hash in the next line is the same as in the PR.

```text
{{after-fix.log}}
```

</details>

<details><summary>Reverted: the results of main come back</summary>

```text
{{reverted.log}}
```

</details>

<details><summary>Regression: function-level check on 59 archives (six real), then compile and pyflakes on both trees</summary>

`unpack_check.py` runs the unzip and rename code of `main` and the new helper on the same archive in fresh directories, as an unprivileged user, and compares what each publishes. The first six rows are real archives, and three of them are the ones used in the container. A count of 0 differences leaves out the empty `repo` directory that `main` keeps in every build. The trigger API has no unit tests and no CI job.

```text
$ runuser -u nobody -- python3 -W ignore unpack_check.py api/gitlab_api.py archives/*.zip > result.jsonl
{{function-check.err}}
$ python3 table.py result.jsonl
```

{{function-check.md}}

```text
{{checks.log}}
```

</details>

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Gemini 4 Neon and Claude Fable 5.2, patch by Claude Fable 5.2, review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
