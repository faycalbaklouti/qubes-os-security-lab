# openqa-tests-qubesos: earlier runs of the audit and two fixes that were not sent

The openQA trigger API has a symlink bug, and two fixes for it were dropped before anything was sent. The first
fix refused a real archive and could still leave a symlink published. The second passed the recorded cases and
was then replaced by a smaller patch. This folder holds the runs that show both, and the first two observations
of the bug.

To check the bug or the patch in pull request [#70][pr70], read
[the main proof folder](../QubesOS__openqa-tests-qubesos__repo-artifact-symlinks/README.md) instead. It has the
newest run and complete scripts. [Advisory 75][adv] describes the bug.

[adv]: ../../advisories/02-outside-threat-model-worth-fixing/75-LOW-openqa-trigger-api-repo-artifact-symlinks.md
[pr70]: https://github.com/QubesOS/openqa-tests-qubesos/pull/70

## What the runs show

All runs use openqa-tests-qubesos at `75ca7bdbab520b1d09b50c30da3a412c19de3ac1`, which was upstream `main`.

### 1. Harness: the first observation

There are two kinds of harness, and neither uses an openQA instance.

`harness/harness.py` copies the unpack lines out of the API and runs them alone, with the real Info-ZIP
`unzip`. Its output is `harness/stock-run.log`:

- A symlink to a file ends up in the published directory, and the file can be read through it (`CASE A`).
  The file is a test file with a made-up key.
- An archive whose `repo` entry is a symlink to a directory empties that directory into the published
  directory (`CASE B`).

The other two scripts load the real API file and call one of its entry points. GitHub, GitLab and the openQA
client are stand-ins.

- `harness/stock-patch-reverted-run.log` has three passes through the pull request entry point: unchanged code,
  the first fix, and the fix reverted. On the unchanged code both crafted archives are published. With the
  first fix both get HTTP 400, and the benign archive is still published. With the fix reverted, the results of
  the unchanged code come back.
- `harness/run_test-run.log` has two passes through the CI entry point: unchanged code and the first fix. The
  benign archive and the symlinked `repo` give the same results as above. This log has no reverted pass.

### 2. A real openQA instance behind Apache

`openqa-apache/openqa-e2e.log` is one run in an openSUSE Leap 15.6 container with openQA and Apache. A script
imports the API file and calls its two entry points. openQA, its client, `unzip` and Apache are real.

On `main` (log lines 10 to 57):

- With a symlinked `repo`, the API moved the files of three directories of the openQA user into a build (lines
  50 to 52). These were the state directory, the client configuration directory and the directory of the API.
  Each directory was empty afterwards, and Apache served the moved files with HTTP 200.
- Two symlinks to files in `/etc/openqa` were published (line 47). The log records requests for one of them,
  the database settings: Apache answered 403, and the web UI daemon on port 9526 served the file.

The test had put the files into those three directories. One of them is a `client.conf` with a made-up key,
which Apache served after the move. The setup notes of the repository put that file in `/etc/openqa`, so this
run says nothing about keys on a real server.

### 3. The first fix, `b7290b44`

The first fix keeps `unzip` and refuses an archive if `find` sees any symlink afterwards. Lines 58 to 88 of the
log, the section `COMPARISON`, show two problems:

- The fix refuses a real archive: the `publish:repo` archive of qubes-core-qrexec from GitLab job 18935130851.
  It holds the two symlinks that `repo-add` creates for an Arch repository. The API answered 400 and scheduled
  no job (line 77).
- The check can be skipped. If the archive has a symlink and then an entry that `unzip` cannot write, `unzip`
  exits with status 2 before the check runs. The symlink stays in the published directory (line 86).

So this fix was withdrawn before anything was sent.

### 4. The second fix, `f6e79b1d`

The second fix checks every entry first, unpacks with the `zipfile` module of Python into a private directory
and renames the result into place. In the same run it published both real archives and refused all 11 crafted
archives with HTTP 400. Nothing outside the build changed (lines 89 to 119). With the fix reverted, the results
of `main` came back (lines 120 to 167). The CI entry point gave the same picture in three passes (lines 168 to
216).

An independent review found this fix correct. It was not sent either. The patch in pull request #70 was
written from scratch: it adds 47 lines instead of 97, and it accepts only the kind of symlink that real
archives contain.

## Setup

- Harness: container image `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest` with Flask 3.1.3 and
  Info-ZIP UnZip 6.00.
- openQA run: openSUSE Leap 15.6 with openQA 5.1770752472, Apache 2.4.58, UnZip 6.00 and Python 3.12.13. The
  first lines of the log give the full package versions.
- Real archives in the openQA run: qubes-core-admin job 18945262303 and qubes-core-qrexec job 18935130851.
- No result here depends on timing or memory. The logs don't record whether kernel samepage merging was on.

## Run the harness again

The scripts need `unzip` and Python 3.12 with Flask, PyJWT, python-dateutil and requests:

```sh
git clone https://github.com/QubesOS/openqa-tests-qubesos
git -C openqa-tests-qubesos checkout 75ca7bdbab520b1d09b50c30da3a412c19de3ac1
python3 harness/run_test_pr_harness.py openqa-tests-qubesos/api/gitlab_api.py dir-symlink
```

On `main` the script prints one JSON line. These are three of its fields, with `<tmp>` for a temporary
directory:

```text
"http_status": 200
"published": ["api-command-x", "repo -> <tmp>/db"]
"internal_db_after": []
```

The other cases are `benign` and `file-symlink`. I ran all three again on 14 December 2026 on Ubuntu 24.04 with
Python 3.12.3, Flask 3.0.2 and UnZip 6.00, on `main` and with the first fix applied. The output matched the
logs here.

Nobody kept the commands that set up the openQA container, so that run can't be repeated from this folder.
The main proof folder has a complete set of scripts for the same kind of instance.

## Not tested

- No real GitHub or GitLab took part, and these runs sent nothing to openqa.qubes-os.org.
- The openQA log doesn't record which user ran the script. The notes of the run say it was the openQA user
  `geekotest` with group `www`.
- The scheduled openQA jobs did not run.

## Files

- `harness/harness.py`, `harness/stock-run.log`: the copied unpack code alone, and its output.
- `harness/run_test_pr_harness.py`, `harness/stock-patch-reverted-run.log`: the pull request entry point in
  three passes.
- `harness/run_test_harness.py`, `harness/run_test-run.log`: the CI entry point in two passes, and a Pyflakes
  summary.
- `harness/0001-api-refuse-symlinks-in-repo-artifact.patch`: the first fix. Don't use it.
- `openqa-apache/openqa_full_e2e.py`, `openqa-apache/openqa-e2e.log`: the openQA run.
- `openqa-apache/pyflakes-check.log`: Pyflakes on `main` and on the second fix, with the same single warning.
- `openqa-apache/0001-api-unpack-repo-artifacts-safely-in-a-staging-direct.patch`: the second fix. Use the patch
  in the main proof folder instead.

Some names in the raw files were replaced, and three logs were renamed: two of the harness and the one of the
openQA run. No other byte changed.

- A lab host name became `lab host`.
- The host name of the test container became `container`.
- A label for the first fix became `first patch` in one line and `first-patch-b7290b44` in others.
- The name of one test case became `unzip-error-leftover`.

Models used: finding and first fix by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification and second fix by Gemini 4 Neon, independent review by Claude Opus 5.5, re-run of the harness and text by Claude Fable 5.2, text revised by Claude Fable 5.1 and Claude Opus 5.5, review of the text by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon. The record of the finding step doesn't say which of its three models wrote the first fix. Claude Fable 5.2 declined the verification step after reading the files.

Written with AI assistance.
