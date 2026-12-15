# openQA trigger API: symlinks in the repo archive of a pull request reach files of the openQA server

Security grounds: the author of a pull request can make the openQA trigger API move files of the openQA server
into a public directory, or publish symlinks to them, if they control the repo archive. The API does this when
someone requests a test run for that pull request. The attacker needs no rights in the repository. They can probably
control the repo archive that the CI pipeline of the pull request produces. In the three repositories checked,
GitLab builds a pull request with the CI configuration that the pull request itself brings. No run tested that
step. The boundary is the directory that the openQA server publishes for one build. Symlinks in the archive
point outside it, at other files of the server. The precondition is an `openQArun` comment on the pull request
without the `PR_LABEL` parameter. With that parameter the API unpacks no archive. It refuses a malformed label,
and it asks GitLab for a pipeline on `main` only if a GitLab trigger is configured. A deployment can limit whose
comment the API acts on, and by default the code accepts it from any GitHub user.
Both effects were shown on a private openQA instance: the API moved its own program files and a queued test
command into a published build, and it published symlinks to files under `/etc`.

Only people who run this trigger API need to act. They should run the checks under "Am I affected?" and use the
workaround until the fix is in. Users of Qubes OS don't need to do anything. Nothing was shown that reaches an
installed Qubes OS, so the finding is in folder `02`, outside the Qubes OS threat model.

| | |
|---|---|
| **Classification** | Folder `02`, LOW (`sec:low`). Only test infrastructure is affected, no real secret was read, and a deployment can limit who requests a run. Whether openqa.qubes-os.org sets the allow-list is not known. |
| **Affected version** | Every revision of the trigger API in openqa-tests-qubesos since `500709b` (June 2024). Tested at `75ca7bdbab52`, upstream `main` on 14 December 2026. The older revisions were not tested. |
| **How it was proven** | A real openQA instance in a container, with the API started as its unit file starts it, behind Apache and nginx. The same requests ran on `main`, with the fix, and with the fix reverted. GitHub and GitLab were local stand-ins. |
| **Verified fix** | [One patch][patch], tested. The commit in the pull request has the same tree. |
| **Upstream** | Pull request [QubesOS/openqa-tests-qubesos#70][pr70], opened on 14 December 2026 and without an answer on 15 December. Its text gives the precondition as a comment from an allow-listed user, the case where the deployment sets the list. |

The runs, scripts and logs are in the [proof folder][proof].

[patch]: ../../proofs/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks/0001-api-refuse-unexpected-symlinks-in-a-repo-artifact.patch
[proof]: ../../proofs/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks/README.md
[pr70]: https://github.com/QubesOS/openqa-tests-qubesos/pull/70
[check]: ../../proofs/QubesOS__openqa-tests-qubesos__user-allowlist-check/README.md
[notes]: ../../docs/audits/exp-u46-2026-12-14.md

## Impact

The trigger API is the file `api/gitlab_api.py` of openqa-tests-qubesos, checked at commit
`75ca7bdbab520b1d09b50c30da3a412c19de3ac1`. The API downloads the archive of a build and unpacks it with `unzip`
into a new directory under `/var/lib/openqa/factory/repo/`. It does so in two places: when a CI job requests a
run, and when an `openQArun` comment on a pull request does. Then the API moves everything in the `repo` folder
of the archive one level up. `unzip` restores the symlinks that an archive stores. A commit of June 2024
(`500709b`) brought `unzip` in, because the Python module that the API used before restores no symlinks. No
later commit changed the two calls.

On `main` this had three effects in the test:

1. Server files move into a published build. If `repo` itself is a symlink to a directory, the API moves every
   file of that directory into the build. This emptied the directory where the API keeps queued `openQArun`
   commands, and the directory of the API itself. Apache and nginx then served the moved files. The API can
   only move files out of a directory that its user can write and that is on the same file system as the
   builds, because it uses `os.rename`.
2. Server files become readable through symlinks. The API publishes any other symlink as it is. The test
   archive held symlinks to two files in `/etc/openqa` and to `/etc` itself. nginx served `openqa.ini` and
   `/etc/passwd` in both nginx setups of openQA. The file `database.ini` belongs to the openQA user and has
   mode 0640. nginx served it only in the setup that passes `/assets` on to the web UI, and answered 403 in
   the setup where nginx reads the files itself. Apache answered 403 for every symlink.
3. A broken archive leaves a symlink behind. If `unzip` stops with an error after it restored a symlink, the
   build directory stays. In the test nginx served the target of such a symlink.

What limits it:

- Only the openQA server is affected. The runs in the proof folder requested no file that holds a private key
  or a password. Two earlier runs read test files with made-up credentials. No real credential was read.
- Nobody opened a pull request to test the first step. Only public facts about three of the twelve repositories
  back the claim that the author controls the archive. GitLab has no custom CI path for them, and a bot mirrors
  each pull request to an unprotected branch.
- The only requests to openqa.qubes-os.org were public reads: its job list, and the response headers of four
  files in each of two builds. No request went to its trigger API. That server runs nginx and returns the Arch
  database symlink of one build with the size of the target of that symlink, so it probably follows symlinks
  inside a build. Which directories there share a file system with the builds is not known.

## Am I affected?

Only if you run the trigger API from openqa-tests-qubesos, the `gitlab-api` service. Run these checks as root
on the openQA server.

First, see who may request a run. This command prints the allow-list from the environment of the running
service:

```sh
tr '\0' '\n' < /proc/$(systemctl show -p MainPID --value gitlab-api)/environ | grep '^USER_ALLOWLIST='
```

If the command prints nothing, or nothing after the `=`, the service accepts an `openQArun` comment from any
GitHub user, the author of the pull request included. The code checks who wrote the comment only when that list
has a value. An error about `/proc/0/environ` means that no unit named `gitlab-api` is running.

The statement about the code comes from reading it. I tried the command on a stand-in unit under systemd 255
that loads an environment file the way the unit of the API does, and not on an openQA server. There the command
printed nothing when the line was commented out or the file was missing, and a changed file showed only after a
restart. The script and its output are in a [proof folder of their own][check].

Second, look at the code that runs:

```sh
grep -c "'unzip'" /var/lib/openqa/tests/qubesos/api/gitlab_api.py
```

At the checked commit this prints `2`: the file calls `unzip` at the two places described above, and the
deployment has the bug. With the patch it prints `0`. A `0` alone doesn't prove that the fix is in, because
versions from before June 2024 don't call `unzip` either. The function check under "Verify the fix" tests the
unpack code in the file. It doesn't test the running service, which loads the file when it starts.

Third, look for traces of an earlier use. The second command runs git as the owner of the checkout, `geekotest`
in the setup notes of the repository, because git refuses to work in a repository that another user owns:

```sh
find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
runuser -u geekotest -- git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
```

The six real archives that were checked hold no symlink other than these two, which `repo-add` creates in
builds that carry Arch packages. The build name comes from the test instance, so it differs on a server:

```text
202612141904-devel/vm/archlinux/pkgs/qubes-test.db -> qubes-test.db.tar.gz
202612141904-devel/vm/archlinux/pkgs/qubes-test.files -> qubes-test.files.tar.gz
```

Look into any other line of the first command, above all a link named `repo`, or a target that is absolute or
climbs out with `..`. The second command lists files that are gone from the checkout of the API. In the test it
printed this after the API had moved its own files:

```text
 D api/gitlab-api.ini
 D api/gitlab-api.service
 D api/gitlab_api.py
```

## Workaround

No setting turns the unpacking off. Until the fix is deployed, do this:

1. Limit who may request a run. Put a line such as `USER_ALLOWLIST=login-one login-two` into
   `/etc/default/gitlab-api`, with the GitHub logins that may request a run, separated by spaces. Then restart
   the service and run the first check again.
2. Then don't request a run for a pull request whose author you don't trust. Reading the pull request first is
   not enough. The API takes the archive of the newest commit when the command runs, and it reads the pull
   request again for a command that waited for the build. So a push after the review changes what the API
   unpacks. This follows from the code and was not run.

Or apply the patch now. Save the [patch file][patch] on the server, for example as
`/tmp/repo-artifact-symlinks.patch`. Apply it as the user that owns the checkout, which is `geekotest` in the
setup notes of the repository. Then restart the service as root, because uwsgi loads the file when it starts:

```sh
runuser -u geekotest -- git -C /var/lib/openqa/tests/qubesos apply /tmp/repo-artifact-symlinks.patch
systemctl restart gitlab-api
```

The patch stops new cases. It doesn't put moved files back, and it doesn't remove symlinks that are already
published.

Don't rely on a web server that doesn't follow symlinks. Apache didn't follow them in the test, so it kept the
targets unreadable. But such a server doesn't stop the move of files, and it also refuses the Arch database
symlink, which the Arch update test downloads.

## Verify the fix

The function check of the proof folder tells whether the deployed file has the fix. Copy the folder
`function-check/` of the [proof folder][proof] to the server, for example to `/tmp/function-check/`. Start the
check as root. `runuser` then runs it as the user `nobody`. It needs `unzip` and the Python that runs the API,
because the API file needs Python 3.12:

```sh
runuser -u nobody -- python3.12 -W ignore /tmp/function-check/unpack_check.py \
    /var/lib/openqa/tests/qubesos/api/gitlab_api.py > /tmp/unpack-check.jsonl
```

The check loads the unpack function from the file you name and runs it on 53 test archives in temporary
directories. It replaces only the download. So it exercises that function and not the running service, and it
doesn't touch the builds. One JSON line per archive goes to the output file, and the summary goes to the
terminal. With the fix the summary is `53 archives, 0 not as expected with the patched code`. On a file without
the fix the check stops with `AssertionError: unpack_repo_artifact() not found in` and the name of the file.
The table in the proof folder has 59 archives, because that run also got six real archives.

On 14 December 2026 I ran the search for `unzip`, the patch command and the function check as written here,
against a copy of the checkout at `75ca7bdb` with another owner and path. That was on Ubuntu 24.04 with Python
3.12.3 and UnZip 6.00. The symlink listing and the `git status` call come from the logs of the test instance,
where git ran as root with an exception for checkouts of other users. On 15 December I ran the `git status` call
as written here on a test checkout that another user owns, with git 2.43. It listed the deleted file, and as root
git stopped with `detected dubious ownership`. I ran nothing on an openQA server, and I did not run the restart.

## Fix state

The patch unpacks with the `zipfile` module of Python, which creates no symlinks, into a temporary directory
next to the builds. Then it re-creates a symlink only if the symlink points to a regular file in the same
directory, the kind that `repo-add` makes. It refuses an archive with any other symlink. The patch adds 47 lines
and removes 26 in `api/gitlab_api.py`.

On the test instance the patched API answered HTTP 500 to each crafted archive. It moved and published nothing,
left no build directory behind and scheduled no job. It published three real archives as on `main`, with the
same content hashes, and scheduled one job for each. With the fix reverted, every request gave the
result of `main` again. The fix changes a few other things, for example published files now get their modes
from the umask of the service. The [proof folder][proof] lists them. Like `main`, the patched code sets no
limit on the size of what an archive unpacks to.

Two earlier fixes were dropped before the pull request, and the [audit notes][notes] describe them.

## What was not tested

- No pull request was opened and no GitLab pipeline was started. The archives came from a local stand-in.
- No request went to the trigger API on openqa.qubes-os.org.
- No worker was attached to the test instance, so the scheduled jobs did not run.
- Kernel samepage merging was on where the test instance ran. No result depends on timing or memory.

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Gemini 4 Neon, independent review by Claude Opus 5.5, patch and its verification runs by Claude Fable 5.2, review of the patch by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon, review of this text by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Fable 5.2 and Claude Fable 5.1, corrections by Claude Opus 5.5. Claude Fable 5.2 declined the verification of the finding after reading the files.

Written with AI assistance.
