An untrusted pull request author without write access can reach files of the openQA server across the published build directory's boundary, if they control the repo archive. I expect they do, because in the three projects I checked, GitLab runs the pipeline on a merge of the pull request, using its CI configuration. After an allow-listed user's `openQArun` comment, the API takes the current head commit. So it can unpack a commit pushed after the requester's review.

On a test openQA instance, I showed that an archive holding only a symlink `repo` to a server directory moves that directory's content into the published build. Other symlinks, to `/etc` and to openQA's configuration files, were published as they were.

`unzip` restores the symlinks stored in the archive, and the loop that flattens `repo/` follows one named `repo`.

The API now unpacks with `zipfile` and renames only `repo/` into place. It re-creates only a symlink to a regular file beside it, as `repo-add` makes for Arch. For any other symlink the API answers 500 and publishes nothing.

This code used `zipfile` until 500709b, which switched to `unzip` because `zipfile` creates no symlinks. I didn't keep `unzip`, because a walk over the unpacked tree misses a symlink below a directory that the archive stores with mode 0311.

Modes now come from the service umask and stored times are lost, because `zipfile` restores neither. With umask 0022 the real archives keep their modes, but a stored 0755 file becomes 0644.

<details><summary><strong>Testing and verification</strong></summary>

I ran it on a test openQA instance in openSUSE's openQA container image, with Apache, two nginx configurations and local stand-ins for GitHub and GitLab. On `main`, five crafted archives moved server files into the build, published symlinks to files outside it, or left a partial build behind. With the fix, the API refused all five with HTTP 500 and left nothing behind, and with the fix reverted every case gave the result of `main` again. Three real archives came out with the same contents, modes and symlinks as on `main`, and both unpack versions gave the expected result on 59 archives. I opened no pull request, ran no GitLab pipeline or openQA worker and sent nothing to openqa.qubes-os.org, and the full logs are at PROOF_URL.

</details>

<details><summary>Before: <code>main</code></summary>

`comment N` sends the signed webhook of an `openQArun` comment on pull request N. `http` prints the status code that Apache and the two nginx configurations return for a path. Just before the first archive, `comment 2` was sent while the build of pull request 2 still ran, so the API had stored that command in `/var/lib/openqa/db`.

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

The `git revert` of the fix has the tree of `main`. The first crafted archive gives the result of `main` again, and the build name differs by one minute:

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

The first line of `function-check/result.md`, which the table follows:

```text
Function-level check: 59 archives, 0 not as expected with the patched code
```

</details>

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on a test openQA instance, with nothing checked by hand.
