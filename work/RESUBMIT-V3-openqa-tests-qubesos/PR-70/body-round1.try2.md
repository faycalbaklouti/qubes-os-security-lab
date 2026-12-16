The author of a pull request, who needs no write access, probably controls the repo archive that the openQA trigger API unpacks, and can use it to publish other files of the openQA server in the build directory that the web server serves. I expect they control it because in the three projects I checked, GitLab starts a pipeline for a merge of the pull request within seconds and takes the CI configuration from that merge commit. The attack needs an `openQArun` comment from an allow-listed user on that pull request. The API takes the pull request's head commit when it handles the comment, so a commit pushed after the review can be the one whose archive it unpacks. I read this from the code on `main`, and no run tested it.

On a test openQA instance, an archive whose only entry is a symlink `repo` to a server directory made the API move that directory's content into the published build, and the web server served it. In one run that was the queued `openQArun` command of another pull request, and in another it was the API's own script. Other symlinks in an archive, to `/etc` and to openQA's configuration files, were published as they were.

The API unpacks the archive with `unzip`, which restores the symlinks stored in it. The loop that moves the content of `repo/` into the build then follows a symlink named `repo`. Every other symlink stays in the published build.

Both entry points, the CI job's call and the `openQArun` comment, now call one helper. It unpacks with `zipfile` into a temporary directory next to the builds and publishes only `repo/`, by renaming it into place. It re-creates only a symlink whose target is the bare name of a regular file beside it, which is what `repo-add` makes in an Arch repository. Any other symlink makes the API answer 500 and publish nothing.

This code used `zipfile` until 500709b, which switched to `unzip` because an Arch repository needs its two symlinks. Keeping `unzip` and checking afterwards would mean finding every symlink that `unzip` made. A walk over the unpacked tree misses one below a directory that the archive stores with mode 0311.

`zipfile` restores neither modes nor times, so modes now come from the service umask and stored times are lost. With the default umask 0022 the real archives come out with their own modes, 0755 for directories and 0644 for files. An executable file stored as 0755 comes out as 0644.

<details><summary><strong>Testing and verification</strong></summary>

I ran the API under uwsgi on a test openQA instance with Apache and two nginx configurations. Local stand-ins played GitHub and GitLab, and requests came as signed `openQArun` webhooks and as the CI job's call. On `main`, three crafted archives got HTTP 200 and moved server files into the build or published symlinks to files outside it, and two more failed but left a partial build behind. With the fix the API refused all five with HTTP 500 and left nothing behind, and with the fix reverted every case gave the result of `main` again. Three real archives, one of them qubes-core-qrexec with its two Arch symlinks, were published with the same content and metadata hashes as on `main` and scheduled one job each, and a function-level check on 59 archives gave the expected result for all of them. I opened no pull request, ran no GitLab pipeline, sent nothing to openqa.qubes-os.org and ran no scheduled job on a worker. Full logs are at PROOF_URL.

</details>

<details><summary>Before: main</summary>

`comment N` sends the signed webhook of an `openQArun` comment on pull request N. `http` prints the status that Apache and the two nginx configurations return for a path. Before the first archive, `comment 2` was sent while the build of pull request 2 still ran, so the API had queued that command in `/var/lib/openqa/db`.

An archive whose only entry is the symlink `repo -> /var/lib/openqa/db`:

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

An archive with `repo/key.pub` and symlinks to `/etc/openqa/database.ini`, `/etc/openqa/openqa.ini` and `/etc`:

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

</details>

<details><summary>After: the fix</summary>

The same two archives:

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

</details>

<details><summary>Regression check: a real archive</summary>

qubes-core-qrexec job 18935130851. `main` and the fix print the same lines:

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

</details>

<details><summary>Reverted: the fix reverted</summary>

This run used `git revert` of the fix on top of it. Its tree is the tree of `main`, and the first crafted archive gives the result of `main` again. The build name differs by one minute.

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

</details>

<details><summary>Function-level check</summary>

These commands come from the proof page's "Run it again" section:

```sh
runuser -u nobody -- python3 -W ignore function-check/unpack_check.py \
    api/gitlab_api.py archives/*.zip > result.jsonl
python3 function-check/table.py result.jsonl
```

The first line of `function-check/result.md`, above the table:

```text
Function-level check: 59 archives, 0 not as expected with the patched code
```

</details>

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on a test openQA instance, with nothing checked by hand.
