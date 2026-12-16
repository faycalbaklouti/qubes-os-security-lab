The author of a pull request on a repository that the openQA trigger API accepts needs no write access to it. I expect they control the repo archive that the API unpacks, and through it they can make the web server publish files of the openQA server from outside the build directory. In the three projects I checked, GitLab starts a pipeline for a merge of the pull request and takes the CI configuration from that merge commit. It also needs an `openQArun` comment from an allow-listed user. The API takes the pull request's head commit when it handles that comment, so a commit pushed after the review can be the one whose archive it unpacks. I read this from the code and did not test it.

On a test openQA instance, I used an archive whose only entry is a symlink `repo` to a server directory. The API moved that directory's content into the published build, and the web server served it. In one run that content was the queued `openQArun` command of another pull request. Other symlinks in an archive, to `/etc` and to openQA's configuration files, were published as they were.

The API unpacks the archive with `unzip`, which restores the symlinks stored in it. The loop that moves the content of `repo/` into the build then follows a symlink named `repo`. Every other symlink stays in the published build.

Both entry points, the CI job's call and the `openQArun` comment, now call one helper. It unpacks with `zipfile` into a temporary directory next to the builds and publishes only `repo/` by renaming it into place. It re-creates a symlink only if its target is the bare name of a regular file beside it, which is what `repo-add` makes in an Arch repository. Any other symlink makes it refuse the archive, so the API answers 500 and publishes nothing.

This code used `zipfile` until 500709b. That commit switched to `unzip` because `zipfile` creates no symlinks, and an Arch repository needs its two. Keeping `unzip` and checking afterwards would mean finding every symlink it made. A walk over the unpacked tree misses one below a directory that the archive stores with mode 0311.

One thing changes for normal builds. `zipfile` restores neither modes nor times, so the service umask now sets the modes and the stored times are lost. With the default umask 0022 the real archives come out with their own modes (0755 for directories, 0644 for files). An executable file stored as 0755 comes out as 0644.

<details><summary><strong>Testing and verification</strong></summary>

I ran the API under uwsgi on a test openQA instance (openSUSE's openQA container image, Leap 15.6) with Apache, two nginx configurations and local stand-ins for GitHub and GitLab. On `main`, three crafted archives got HTTP 200 and either moved server files into the build or published symlinks to files outside it. Two more got HTTP 500 but left a partial build behind. With the fix all five got HTTP 500, nothing was moved, published or left behind, and no job was scheduled; with the fix reverted, every case gave the result of `main` again. Three real archives, including qubes-core-qrexec with its two Arch symlinks, were published with the same contents, modes and symlinks as on `main` and scheduled one job each, and a function-level check of the old and new unpack code gave the expected result on all 59 test archives. I did not open a pull request, run a GitLab pipeline, send anything to openqa.qubes-os.org or run the scheduled jobs; full logs are at PROOF_URL.

</details>

<details><summary>Before: <code>main</code></summary>

`comment 1` sends the signed webhook of an `openQArun` comment, and `http` prints the status code from Apache and the two nginx configurations. Before each case, the run had queued the `openQArun` command of another pull request in `/var/lib/openqa/db`.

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

This run has `git revert` of the fix on top of it, so its tree is the tree of `main`. The first crafted archive gives the result of `main` again, and the build name differs by one minute:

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
