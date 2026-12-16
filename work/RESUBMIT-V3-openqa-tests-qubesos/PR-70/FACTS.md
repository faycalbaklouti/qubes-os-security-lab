# Facts for QubesOS/openqa-tests-qubesos#70

Input for the prose step, not a text to post. Written 16 Dec 2026 by Claude Opus 5.5 from the final branch (one commit `077adcd`, tree `e407fbde02ddf49a6655b1862e340c435581597d`, on `main` `75ca7bdb`), the shape round on that tree (`ship`) and the published proof of that tree. Marks: V visible, T in the "Testing and verification" fold, F a plain fold below it (decisive lines only), P proof page only, X leave out.

## What the text is

The PR description, written from scratch. It replaces the whole current body. The title stays `api: refuse unexpected symlinks in a repo artifact [sec:low]` (the commit subject plus the tag), so write no title. There is no issue, so there is no `Fixes` line. Write no AI-disclosure line: that sentence is added after the text is written. Where the proof link goes, write the literal placeholder PROOF_URL.

The reader is marmarek, who wrote this API and runs the openQA server. Don't explain openQA, GitLab pipelines or `openQArun` to him. Keep each sentence to one idea, under 30 words, with no semicolons. Keep the visible text, outside the folds, under about 220 words.

## How the text opens (required)

The first sentence gives the security grounds: the attacker (the author of a pull request, who needs no write access), what they control (the repo archive that the API unpacks) and the boundary (the published build directory against the other files of the openQA server). Name the attacker with one of the words "untrusted", "malicious" or "attacker" (for example "An untrusted pull request author, who needs no write access, ..."), and the boundary with the word "boundary" or "across" (for example "... reach files of the openQA server across the boundary of the published build directory"). The next sentences give the precondition and what was shown. Say what was shown with the word "showed" or "shown" (for example "On a test openQA instance I showed ..."), in the first or second paragraph. Don't open with a code name. Don't make the PR or the change the subject of a sentence ("This PR", "The change ensures").

## Required wording (keep these qualifiers; each one is where the evidence stops)

1. That the author controls the archive is inferred. So the sentence that says what the author can do carries the condition or the hedge itself: "if they control the repo archive" or "probably". Don't state the capability first and hedge only in the next sentence.
2. The GitLab reason keeps its scope: "in the three projects I checked".
3. 500709b: say only the commit's own reason, that it switched to `unzip` because `zipfile` creates no symlinks. Don't say what those symlinks were for: the commit doesn't say.
4. Why not keep `unzip` and check afterwards: say it as the proof shows it, "a walk over the unpacked tree misses a symlink below a directory that the archive stores with mode 0311". Don't write "a check" or "any check": the proof shows only the walk.
5. Two people are in the precondition sentence, so write "a commit pushed after the requester's review", not "their review".
6. At most two code identifiers in one sentence, counting repeats. Two places need care. The cause takes two sentences: first that `unzip` restores the symlinks stored in the archive, then that the loop moving the content of `repo/` follows a symlink named `repo`. The reason for `unzip` takes two sentences too: first that this code used `zipfile` until 500709b, then that this commit switched to `unzip` because `zipfile` creates no symlinks.

## Security grounds (V, first)

- Attacker: the author of a pull request on one of the repositories that the openQA trigger API accepts. They need no write access to it.
- What they control: the repo archive of their pull request's pipeline, which the API downloads and unpacks. This is an inference, so say it with "I expect" or "probably". In the three projects I checked, GitLab starts a pipeline for a merge of the pull request within seconds and takes the CI configuration from that merge commit. No pull request was opened to try it.
- Boundary: the build directory that the web server publishes, against the other files of the openQA server. Only files of the openQA server are affected.
- Precondition: an `openQArun` comment on that pull request from an allow-listed user. The API takes the pull request's head commit when it handles the comment, so a commit pushed after the requester's review can be the one whose archive it unpacks. This comes from the code on `main`; no run tested it.
- Shown, on a test openQA instance (not on openqa.qubes-os.org): an archive whose only entry is a symlink `repo` to a server directory made the API move that directory's content into the published build, and the web server served it. In one run that was the queued `openQArun` command of another pull request, in another the API's own script. Other symlinks in an archive, to `/etc` and to openQA's configuration files, were published as they were.

## The problem and the change

- [V] Cause: the API unpacks the archive with `unzip`, which restores the symlinks stored in it. The loop that moves the content of `repo/` into the build then follows a symlink named `repo`, and every other symlink stays in the published build.
- [V] Change: both entry points (the CI job's call and the `openQArun` comment) now call one helper. It unpacks with `zipfile` into a temporary directory next to the builds and publishes only `repo/`, by renaming it into place. It re-creates only a symlink whose target is the bare name of a regular file beside it, which is what `repo-add` makes in an Arch repository. It refuses an archive with any other symlink, so the API answers 500 and publishes nothing.
- [V, one clause] Why `zipfile` and the Arch links: this code used `zipfile` until 500709b, which switched to `unzip` because `zipfile` creates no symlinks, and an Arch repository needs its two (the database and the file list).
- [V, one sentence] Why not keep `unzip` and check afterwards: the check would have to find every symlink that `unzip` made, and a walk over the unpacked tree misses one below a directory that the archive stores with mode 0311.
- [V, the behaviour change] Files and directories get their modes from the service umask and no longer keep the stored times, because `zipfile` doesn't restore either. With the default umask 0022 the real archives come out with their own modes (0755 for directories, 0644 for files). An executable file stored as 0755 comes out as 0644.
- [P] Also different from `main`: a build no longer has an empty `repo` directory; a refused or broken archive leaves nothing behind, where `main` leaves a partial build; an empty build directory of the same name is replaced, where `main` fails; entries outside `repo/` never reach the build; a symlink to another symlink is refused.
- [X] How the bug was found, the earlier fixes of it, the review history.

## Testing and verification (T: three to five plain sentences in all)

- Where: a test openQA instance in openSUSE's openQA container image (Leap 15.6) with PostgreSQL, Apache and two nginx configurations, and the API under uwsgi as its unit file starts it. GitHub and GitLab were local stand-ins. Requests came as signed `openQArun` webhooks and as the CI job's call.
- Before: on `main`, three crafted archives got HTTP 200 and moved server files into the build or published symlinks to files outside it. Apache and both nginx configurations served the moved files. Both nginx configurations also served `openqa.ini` and `etc/passwd` through the published symlinks, and Apache answered 403 for them. Two more crafted archives make the unpack fail. They got HTTP 500 on `main` too, but left a partial build behind, in one case with a symlink to `openqa.ini` that nginx served.
- After: with the fix the API refused all five crafted archives with HTTP 500, and nothing was moved, published or left behind. No job was scheduled.
- Normal use: three real archives (qubes-core-admin, qubes-core-qrexec and qubes-continuous-integration; the last two carry the two Arch symlinks) were published with the fix with the same hash over file contents, and the same hash over type, mode, path and symlink target of every entry, as on `main`, and one job was scheduled for each. An `openQArun` that arrives while the build still runs was queued and ran when the pipeline finished, on both.
- Reverted [T in one clause, the lines in its fold]: with the fix reverted, every case gave the result of `main` again.
- Function-level check [T in one clause, the line in its fold]: the check ran the unpack code of `main` and the new helper on the same 59 archives (six real, 53 built for one property each). The new helper gave the expected result for all 59 ("0 not as expected with the patched code"). Don't write that both versions, or `main`'s code, gave the expected result: on `main` the crafted archives were published.
- Not covered: no pull request was opened and no GitLab pipeline ran; nothing was sent to the API on openqa.qubes-os.org; no worker ran the scheduled jobs.
- Proof link: PROOF_URL (full logs, scripts, the function-check table and the environment).
- [P] The repository has no CI and no tests. `py_compile` passes, and pyflakes prints the same single warning as on `main`.

## Decisive lines (F: one plain fold per run, lines copied exactly, nothing added)

In these logs, `comment N` is the run script's function that sends the signed webhook of an `openQArun` comment on pull request N, and `http` prints the status code that Apache and the two nginx configurations return for a path. Only the first crafted archive below ran with a queued command: just before it, `comment 2` was sent while the build of pull request 2 still ran, so the API had stored that command in `/var/lib/openqa/db`. The second crafted archive ran without one.

Fold "Before: `main`", two crafted archives. First, an archive whose only entry is the symlink `repo -> /var/lib/openqa/db`:

```text
$ ls -A /var/lib/openqa/db
api-command-bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
db.lock
$ comment 1
HTTP 200
service log: 200 done
openQA jobs scheduled: 1
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
202612141904-devel/repo -> /var/lib/openqa/db
$ ls -A /var/lib/openqa/db
$ http /assets/repo/202612141904-devel/api-command-bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
Apache: 200 | nginx: 200 | nginx with the /assets location: 200
```

Then an archive with `repo/key.pub` and symlinks to `/etc/openqa/database.ini`, `/etc/openqa/openqa.ini` and `/etc`:

```text
$ comment 1
HTTP 200
service log: 200 done
openQA jobs scheduled: 1
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
202612141904-devel/database.ini -> /etc/openqa/database.ini
202612141904-devel/etc -> /etc
202612141904-devel/openqa.ini -> /etc/openqa/openqa.ini
$ http /assets/repo/202612141904-devel/etc/passwd
Apache: 403 | nginx: 200 | nginx with the /assets location: 200
```

Fold "After: the fix", the same two archives:

```text
$ comment 1
HTTP 500
service log: ValueError: unexpected symlink in repo artifact: 'repo' -> '/var/lib/openqa/db'
openQA jobs scheduled: 0
$ ls -A /var/lib/openqa/db
api-command-bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
db.lock
```

```text
$ comment 1
HTTP 500
service log: ValueError: unexpected symlink in repo artifact: 'repo/database.ini' -> '/etc/openqa/database.ini'
openQA jobs scheduled: 0
```

Fold "Regression check: a real archive", qubes-core-qrexec job 18935130851; `main` and the fix print the same lines:

```text
$ comment 1
HTTP 200
service log: 200 done
openQA jobs scheduled: 1
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
202612141904-devel/vm/archlinux/pkgs/qubes-test.db -> qubes-test.db.tar.gz
202612141904-devel/vm/archlinux/pkgs/qubes-test.files -> qubes-test.files.tar.gz
$ cd /var/lib/openqa/factory/repo/202612141904-devel && find . -type f | sort | xargs sha256sum | sha256sum && find . -mindepth 1 ! -path ./repo -printf '%y %m %P %l\n' | sort | sha256sum
c7dabf1c519e7f52f9f8709d7ae82f3091889eb700d832dfd86b5cb5f2b6015a  -
b898469e79f77bc5fe84d6c6a1ef9cc72fda56e29634047ec971113e471bf3d0  -
```

Fold "Reverted: the fix reverted", the run with `git revert` of the fix on top of it. Its tree is the tree of `main`, and the first crafted archive gives the result of `main` again (the build name differs by one minute):

```text
$ git -C /var/lib/openqa/tests/qubesos log -1 --format='commit %H%ntree %T%n%s'
commit e38031a00918866ca5fb92d3361386db2d738366
tree f48d7398d458ccd67a53e98d7215455adafd244b
Revert "api: refuse unexpected symlinks in a repo artifact"
```

```text
$ comment 1
HTTP 200
service log: 200 done
openQA jobs scheduled: 1
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
202612141905-devel/repo -> /var/lib/openqa/db
```

Fold "Function-level check": the commands, from the proof page's "Run it again" section, and the first line of `function-check/result.md`, which the table follows. Present that line as the first line of `result.md`, not as output of the commands, because `table.py` prints only the table:

```sh
runuser -u nobody -- python3 -W ignore function-check/unpack_check.py \
    api/gitlab_api.py archives/*.zip > result.jsonl
python3 function-check/table.py result.jsonl
```

```text
Function-level check: 59 archives, 0 not as expected with the patched code
```

## Leave out (X), or proof page only (P)

- [P] Package versions, the nginx and uwsgi set-up, owners and modes of the configuration files, `database.ini` (mode 0640) being served by one nginx configuration.
- [P] The HEAD requests to openqa.qubes-os.org and their ETags.
- [P] How many pull requests have an `openQArun` comment.
- [P] The table of the 59 archives, and the other three crafted cases in detail.
- [X] Lab or host names, "nested", KSM, model names, lane or audit IDs.

## References

- 500709b, the commit that switched to `unzip`. Name it by its short hash, as the commit message does.
- Proof: PROOF_URL.
