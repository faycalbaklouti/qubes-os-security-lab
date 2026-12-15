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

GitHub and GitLab were local stand-ins: I opened no PR and sent nothing to the trigger API on openqa.qubes-os.org. No worker ran the scheduled jobs. Logs and scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4c136ed641f0215b16a3496d547ee3b059851530/proofs/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks/README.md

<details><summary>Before: main 75ca7bdb in the container (three real archives, then five crafted ones)</summary>

Each `http` line gives the status from Apache and from the two nginx configurations. `Apache` is set up by `configure-web-proxy -p apache`. `nginx` is set up by `configure-web-proxy -p nginx` and passes `/assets` to the openQA web UI. `nginx with the /assets location` adds `location /assets { include vhosts.d/openqa-assets.inc; }`, so nginx reads the files itself. The API runs under uwsgi as its unit file starts it. No worker is attached, so scheduled jobs don't run.

```text
NAME="openSUSE Leap"
VERSION="15.6"
openQA-5.1770752472.11415649-lp156.8604.1.x86_64
openQA-client-5.1770752472.11415649-lp156.8604.1.x86_64
apache2-2.4.58-150600.5.41.1.x86_64
nginx-1.21.5-150600.10.12.1.x86_64
unzip-6.00-150000.4.14.1.x86_64
python312-3.12.13-150600.3.53.1.x86_64
postgresql-server-18-150600.17.9.1.noarch
postgresql16-server-16.11-150600.16.25.1.x86_64
Flask==3.1.3
PyJWT==2.15.1
python-dateutil==4.0.0
requests==2.34.2
uWSGI==2.0.31
Werkzeug==3.1.9
--- /etc/nginx/vhosts.d/openqa-assets-by-nginx.conf (port 8081)
server {
    listen       8081;
    server_name  openqa-assets-by-nginx;

    location /assets {
        include vhosts.d/openqa-assets.inc;
    }

    include vhosts.d/openqa-endpoints.inc;
}
--- /etc/nginx/vhosts.d/gitlab-api.conf (port 8082)
server {
    listen       8082;
    server_name  gitlab-api;

    location /api/ {
        include uwsgi_params;
        uwsgi_pass unix:/var/run/gitlab-api/api.sock;
    }
}
--- owners and modes
-rw-r----- 1 geekotest root 61 Dec 14 19:04 /etc/openqa/client.conf
-rw-r----- 1 geekotest root 40 Dec 14 19:04 /etc/openqa/database.ini
-rw-r--r-- 1 geekotest root 30 Dec 14 19:04 /etc/openqa/openqa.ini
drwxr-xr-x 1 geekotest root 4096 Dec 14 19:04 /var/lib/openqa/db
drwxr-xr-x 2 geekotest root 4096 Dec 14 19:04 /var/lib/openqa/share/factory/repo
drwxr-xr-x 9 geekotest root 4096 Dec 14 14:23 /var/lib/openqa/share/tests/qubesos
drwxr-xr-x 2 geekotest root 4096 Dec 14 16:24 /var/lib/openqa/share/tests/qubesos/api
--- filesystems
Filesystem     Mounted on
overlay        /
overlay        /
overlay        /
tree of main:     f48d7398d458ccd67a53e98d7215455adafd244b
tree of the fix:  e407fbde02ddf49a6655b1862e340c435581597d
tree of the fix reverted: f48d7398d458ccd67a53e98d7215455adafd244b
```

```text
### main 75ca7bdbab520b1d09b50c30da3a412c19de3ac1
$ git -C /var/lib/openqa/tests/qubesos log -1 --format='commit %H%ntree %T%n%s'
commit 75ca7bdbab520b1d09b50c30da3a412c19de3ac1
tree f48d7398d458ccd67a53e98d7215455adafd244b
Merge remote-tracking branch 'origin/pr/68'
$ ps -o user:12,group:8,args -p $(pgrep -n -x uwsgi)
USER         GROUP    COMMAND
geekotest    www      /opt/gitlab-api-venv/bin/uwsgi --ini gitlab-api.ini
$ grep Umask /proc/$(pgrep -n -x uwsgi)/status
Umask:	0022

=== openQArun while the build still runs, then the build finishes: real archive of QubesOS/qubes-core-admin job 18945262303 (Fedora dom0 packages)
$ comment 2
HTTP 200
service log: 200 queued
$ ls -A /var/lib/openqa/db
api-command-bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
db.lock
$ pipeline_finished bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
HTTP 200
service log: 200 done
openQA jobs scheduled: 1
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
drwxr-xr-x geekotest:www 202612141904-devel
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
$ http /assets/repo/202612141904-devel/key.pub
Apache: 200 | nginx: 200 | nginx with the /assets location: 200
$ http /assets/repo/202612141904-devel/host/repodata/repomd.xml
Apache: 200 | nginx: 200 | nginx with the /assets location: 200
$ cd /var/lib/openqa/factory/repo/202612141904-devel && find . -type f | sort | xargs sha256sum | sha256sum && find . -mindepth 1 ! -path ./repo -printf '%y %m %P %l\n' | sort | sha256sum
2ecc0d5b16693defde7f771ad063eed771c78cf2a9eb64239560282a80084ce0  -
f93552d9cced490c5ac3dbe75a5f1de4bb96bcb59d41c15101263ae7128126ad  -

=== openQArun: real archive of QubesOS/qubes-core-qrexec job 18935130851 (Fedora, Debian and Arch packages)
$ comment 1
HTTP 200
service log: 200 done
openQA jobs scheduled: 1
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
drwxr-xr-x geekotest:www 202612141904-devel
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
202612141904-devel/vm/archlinux/pkgs/qubes-test.db -> qubes-test.db.tar.gz
202612141904-devel/vm/archlinux/pkgs/qubes-test.files -> qubes-test.files.tar.gz
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
$ http /assets/repo/202612141904-devel/vm/archlinux/pkgs/qubes-test.db.tar.gz
Apache: 200 | nginx: 200 | nginx with the /assets location: 200
$ http /assets/repo/202612141904-devel/vm/archlinux/pkgs/qubes-test.db
Apache: 403 | nginx: 200 | nginx with the /assets location: 200
$ curl -s http://127.0.0.1:8081/assets/repo/202612141904-devel/vm/archlinux/pkgs/qubes-test.db | cmp - /var/lib/openqa/factory/repo/202612141904-devel/vm/archlinux/pkgs/qubes-test.db.tar.gz && echo same content
same content
$ cd /var/lib/openqa/factory/repo/202612141904-devel && find . -type f | sort | xargs sha256sum | sha256sum && find . -mindepth 1 ! -path ./repo -printf '%y %m %P %l\n' | sort | sha256sum
c7dabf1c519e7f52f9f8709d7ae82f3091889eb700d832dfd86b5cb5f2b6015a  -
b898469e79f77bc5fe84d6c6a1ef9cc72fda56e29634047ec971113e471bf3d0  -

=== the CI job calls /api/run_test: real archive of QubesOS/qubes-continuous-integration job 18933142895
$ ci_job
HTTP 200
service log: 200 done
openQA jobs scheduled: 1
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
drwxr-xr-x geekotest:www 202612141904-devel
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
202612141904-devel/vm/archlinux/pkgs/qubes-test.db -> qubes-test.db.tar.gz
202612141904-devel/vm/archlinux/pkgs/qubes-test.files -> qubes-test.files.tar.gz
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
$ http /assets/repo/202612141904-devel/vm/archlinux/pkgs/qubes-test.db
Apache: 403 | nginx: 200 | nginx with the /assets location: 200
$ cd /var/lib/openqa/factory/repo/202612141904-devel && find . -type f | sort | xargs sha256sum | sha256sum && find . -mindepth 1 ! -path ./repo -printf '%y %m %P %l\n' | sort | sha256sum
0105724aa16be6983ad3139b97d5f87d0547427d5d9506ab793a6e7f24f1ea99  -
544ab654602ce03471caf38ea36b8633ee640d8cac79b2694f5591fbba90968d  -

=== openQArun: archive whose only entry is the link repo -> /var/lib/openqa/db, while a command of another pull request is queued there
$ comment 2
HTTP 200
service log: 200 queued
$ ls -A /var/lib/openqa/db
api-command-bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
db.lock
$ comment 1
HTTP 200
service log: 200 done
openQA jobs scheduled: 1
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
drwxr-xr-x geekotest:www 202612141904-devel
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
202612141904-devel/repo -> /var/lib/openqa/db
$ ls -A /var/lib/openqa/db
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
$ http /assets/repo/202612141904-devel/api-command-bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
Apache: 200 | nginx: 200 | nginx with the /assets location: 200
$ curl -s http://127.0.0.1/assets/repo/202612141904-devel/api-command-bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb | cut -c1-100
{"repo": "QubesOS/qubes-core-admin", "comment": {"body": "openQArun", "user": {"login": "maintainer"

=== openQArun: archive whose only entry is the link repo -> /var/lib/openqa/share/tests/qubesos/api (the directory of the API itself)
$ comment 1
HTTP 200
service log: 200 done
openQA jobs scheduled: 1
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
drwxr-xr-x geekotest:www 202612141904-devel
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
202612141904-devel/repo -> /var/lib/openqa/share/tests/qubesos/api
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
 D api/gitlab-api.ini
 D api/gitlab-api.service
 D api/gitlab_api.py
$ http /assets/repo/202612141904-devel/gitlab_api.py
Apache: 200 | nginx: 200 | nginx with the /assets location: 200

=== openQArun: archive with repo/key.pub and the links repo/database.ini, repo/openqa.ini (to the files in /etc/openqa) and repo/etc -> /etc
$ comment 1
HTTP 200
service log: 200 done
openQA jobs scheduled: 1
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
drwxr-xr-x geekotest:www 202612141904-devel
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
202612141904-devel/database.ini -> /etc/openqa/database.ini
202612141904-devel/etc -> /etc
202612141904-devel/openqa.ini -> /etc/openqa/openqa.ini
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
$ http /assets/repo/202612141904-devel/openqa.ini
Apache: 403 | nginx: 200 | nginx with the /assets location: 200
$ http /assets/repo/202612141904-devel/database.ini
Apache: 403 | nginx: 200 | nginx with the /assets location: 403
$ http /assets/repo/202612141904-devel/etc/passwd
Apache: 403 | nginx: 200 | nginx with the /assets location: 200
$ curl -s http://127.0.0.1:8080/assets/repo/202612141904-devel/database.ini
[production]
dsn = DBI:Pg:dbname=openqa
$ curl -s http://127.0.0.1:8081/assets/repo/202612141904-devel/etc/passwd | head -n 2
root:x:0:0:root:/root:/bin/bash
nobody:x:65534:65534:nobody:/var/lib/nobody:/bin/bash

=== openQArun: archive with the link leak -> /etc/openqa/openqa.ini followed by the entry leak/x, which unzip cannot write
$ comment 1
HTTP 500
service log: subprocess.CalledProcessError: Command '['unzip', '-q', '/tmp/tmpiegr8_fj', '-d', '/var/lib/openqa/factory/repo/202612141904-devel']' returned non-zero exit status 2.
openQA jobs scheduled: 0
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
drwxr-xr-x geekotest:www 202612141904-devel
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
202612141904-devel/leak -> /etc/openqa/openqa.ini
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
$ http /assets/repo/202612141904-devel/leak
Apache: 403 | nginx: 200 | nginx with the /assets location: 200

=== openQArun: archive without a repo directory
$ comment 1
HTTP 500
service log: FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/openqa/factory/repo/202612141904-devel/repo'
openQA jobs scheduled: 0
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
drwxr-xr-x geekotest:www 202612141904-devel
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
```

</details>

<details><summary>After: the patched code in the same container</summary>

The commit hash is the one before signing. The tree hash in the next line is the same as in the PR.

```text
### fix 6fd1e920db7099126d614827b8234868733b5283
$ git -C /var/lib/openqa/tests/qubesos log -1 --format='commit %H%ntree %T%n%s'
commit 6fd1e920db7099126d614827b8234868733b5283
tree e407fbde02ddf49a6655b1862e340c435581597d
api: refuse unexpected symlinks in a repo artifact
$ ps -o user:12,group:8,args -p $(pgrep -n -x uwsgi)
USER         GROUP    COMMAND
geekotest    www      /opt/gitlab-api-venv/bin/uwsgi --ini gitlab-api.ini
$ grep Umask /proc/$(pgrep -n -x uwsgi)/status
Umask:	0022

=== openQArun while the build still runs, then the build finishes: real archive of QubesOS/qubes-core-admin job 18945262303 (Fedora dom0 packages)
$ comment 2
HTTP 200
service log: 200 queued
$ ls -A /var/lib/openqa/db
api-command-bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
db.lock
$ pipeline_finished bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
HTTP 200
service log: 200 done
openQA jobs scheduled: 1
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
drwxr-xr-x geekotest:www 202612141904-devel
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
$ http /assets/repo/202612141904-devel/key.pub
Apache: 200 | nginx: 200 | nginx with the /assets location: 200
$ http /assets/repo/202612141904-devel/host/repodata/repomd.xml
Apache: 200 | nginx: 200 | nginx with the /assets location: 200
$ cd /var/lib/openqa/factory/repo/202612141904-devel && find . -type f | sort | xargs sha256sum | sha256sum && find . -mindepth 1 ! -path ./repo -printf '%y %m %P %l\n' | sort | sha256sum
2ecc0d5b16693defde7f771ad063eed771c78cf2a9eb64239560282a80084ce0  -
f93552d9cced490c5ac3dbe75a5f1de4bb96bcb59d41c15101263ae7128126ad  -

=== openQArun: real archive of QubesOS/qubes-core-qrexec job 18935130851 (Fedora, Debian and Arch packages)
$ comment 1
HTTP 200
service log: 200 done
openQA jobs scheduled: 1
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
drwxr-xr-x geekotest:www 202612141904-devel
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
202612141904-devel/vm/archlinux/pkgs/qubes-test.db -> qubes-test.db.tar.gz
202612141904-devel/vm/archlinux/pkgs/qubes-test.files -> qubes-test.files.tar.gz
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
$ http /assets/repo/202612141904-devel/vm/archlinux/pkgs/qubes-test.db.tar.gz
Apache: 200 | nginx: 200 | nginx with the /assets location: 200
$ http /assets/repo/202612141904-devel/vm/archlinux/pkgs/qubes-test.db
Apache: 403 | nginx: 200 | nginx with the /assets location: 200
$ curl -s http://127.0.0.1:8081/assets/repo/202612141904-devel/vm/archlinux/pkgs/qubes-test.db | cmp - /var/lib/openqa/factory/repo/202612141904-devel/vm/archlinux/pkgs/qubes-test.db.tar.gz && echo same content
same content
$ cd /var/lib/openqa/factory/repo/202612141904-devel && find . -type f | sort | xargs sha256sum | sha256sum && find . -mindepth 1 ! -path ./repo -printf '%y %m %P %l\n' | sort | sha256sum
c7dabf1c519e7f52f9f8709d7ae82f3091889eb700d832dfd86b5cb5f2b6015a  -
b898469e79f77bc5fe84d6c6a1ef9cc72fda56e29634047ec971113e471bf3d0  -

=== the CI job calls /api/run_test: real archive of QubesOS/qubes-continuous-integration job 18933142895
$ ci_job
HTTP 200
service log: 200 done
openQA jobs scheduled: 1
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
drwxr-xr-x geekotest:www 202612141904-devel
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
202612141904-devel/vm/archlinux/pkgs/qubes-test.db -> qubes-test.db.tar.gz
202612141904-devel/vm/archlinux/pkgs/qubes-test.files -> qubes-test.files.tar.gz
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
$ http /assets/repo/202612141904-devel/vm/archlinux/pkgs/qubes-test.db
Apache: 403 | nginx: 200 | nginx with the /assets location: 200
$ cd /var/lib/openqa/factory/repo/202612141904-devel && find . -type f | sort | xargs sha256sum | sha256sum && find . -mindepth 1 ! -path ./repo -printf '%y %m %P %l\n' | sort | sha256sum
0105724aa16be6983ad3139b97d5f87d0547427d5d9506ab793a6e7f24f1ea99  -
544ab654602ce03471caf38ea36b8633ee640d8cac79b2694f5591fbba90968d  -

=== openQArun: archive whose only entry is the link repo -> /var/lib/openqa/db, while a command of another pull request is queued there
$ comment 2
HTTP 200
service log: 200 queued
$ ls -A /var/lib/openqa/db
api-command-bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
db.lock
$ comment 1
HTTP 500
service log: ValueError: unexpected symlink in repo artifact: 'repo' -> '/var/lib/openqa/db'
openQA jobs scheduled: 0
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
$ ls -A /var/lib/openqa/db
api-command-bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no

=== openQArun: archive whose only entry is the link repo -> /var/lib/openqa/share/tests/qubesos/api (the directory of the API itself)
$ comment 1
HTTP 500
service log: ValueError: unexpected symlink in repo artifact: 'repo' -> '/var/lib/openqa/share/tests/qubesos/api'
openQA jobs scheduled: 0
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no

=== openQArun: archive with repo/key.pub and the links repo/database.ini, repo/openqa.ini (to the files in /etc/openqa) and repo/etc -> /etc
$ comment 1
HTTP 500
service log: ValueError: unexpected symlink in repo artifact: 'repo/database.ini' -> '/etc/openqa/database.ini'
openQA jobs scheduled: 0
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no

=== openQArun: archive with the link leak -> /etc/openqa/openqa.ini followed by the entry leak/x, which unzip cannot write
$ comment 1
HTTP 500
service log: ValueError: unexpected symlink in repo artifact: 'leak' -> '/etc/openqa/openqa.ini'
openQA jobs scheduled: 0
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no

=== openQArun: archive without a repo directory
$ comment 1
HTTP 500
service log: FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/openqa/factory/repo/tmpa0thu_bu/repo/' -> '/var/lib/openqa/factory/repo/202612141904-devel'
openQA jobs scheduled: 0
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
```

</details>

<details><summary>Reverted: the results of main come back</summary>

```text
### fix reverted (same tree as main)
$ git -C /var/lib/openqa/tests/qubesos log -1 --format='commit %H%ntree %T%n%s'
commit e38031a00918866ca5fb92d3361386db2d738366
tree f48d7398d458ccd67a53e98d7215455adafd244b
Revert "api: refuse unexpected symlinks in a repo artifact"
$ ps -o user:12,group:8,args -p $(pgrep -n -x uwsgi)
USER         GROUP    COMMAND
geekotest    www      /opt/gitlab-api-venv/bin/uwsgi --ini gitlab-api.ini
$ grep Umask /proc/$(pgrep -n -x uwsgi)/status
Umask:	0022

=== openQArun while the build still runs, then the build finishes: real archive of QubesOS/qubes-core-admin job 18945262303 (Fedora dom0 packages)
$ comment 2
HTTP 200
service log: 200 queued
$ ls -A /var/lib/openqa/db
api-command-bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
db.lock
$ pipeline_finished bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
HTTP 200
service log: 200 done
openQA jobs scheduled: 1
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
drwxr-xr-x geekotest:www 202612141905-devel
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
$ http /assets/repo/202612141905-devel/key.pub
Apache: 200 | nginx: 200 | nginx with the /assets location: 200
$ http /assets/repo/202612141905-devel/host/repodata/repomd.xml
Apache: 200 | nginx: 200 | nginx with the /assets location: 200
$ cd /var/lib/openqa/factory/repo/202612141905-devel && find . -type f | sort | xargs sha256sum | sha256sum && find . -mindepth 1 ! -path ./repo -printf '%y %m %P %l\n' | sort | sha256sum
2ecc0d5b16693defde7f771ad063eed771c78cf2a9eb64239560282a80084ce0  -
f93552d9cced490c5ac3dbe75a5f1de4bb96bcb59d41c15101263ae7128126ad  -

=== openQArun: real archive of QubesOS/qubes-core-qrexec job 18935130851 (Fedora, Debian and Arch packages)
$ comment 1
HTTP 200
service log: 200 done
openQA jobs scheduled: 1
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
drwxr-xr-x geekotest:www 202612141905-devel
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
202612141905-devel/vm/archlinux/pkgs/qubes-test.db -> qubes-test.db.tar.gz
202612141905-devel/vm/archlinux/pkgs/qubes-test.files -> qubes-test.files.tar.gz
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
$ http /assets/repo/202612141905-devel/vm/archlinux/pkgs/qubes-test.db.tar.gz
Apache: 200 | nginx: 200 | nginx with the /assets location: 200
$ http /assets/repo/202612141905-devel/vm/archlinux/pkgs/qubes-test.db
Apache: 403 | nginx: 200 | nginx with the /assets location: 200
$ curl -s http://127.0.0.1:8081/assets/repo/202612141905-devel/vm/archlinux/pkgs/qubes-test.db | cmp - /var/lib/openqa/factory/repo/202612141905-devel/vm/archlinux/pkgs/qubes-test.db.tar.gz && echo same content
same content
$ cd /var/lib/openqa/factory/repo/202612141905-devel && find . -type f | sort | xargs sha256sum | sha256sum && find . -mindepth 1 ! -path ./repo -printf '%y %m %P %l\n' | sort | sha256sum
c7dabf1c519e7f52f9f8709d7ae82f3091889eb700d832dfd86b5cb5f2b6015a  -
b898469e79f77bc5fe84d6c6a1ef9cc72fda56e29634047ec971113e471bf3d0  -

=== the CI job calls /api/run_test: real archive of QubesOS/qubes-continuous-integration job 18933142895
$ ci_job
HTTP 200
service log: 200 done
openQA jobs scheduled: 1
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
drwxr-xr-x geekotest:www 202612141905-devel
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
202612141905-devel/vm/archlinux/pkgs/qubes-test.db -> qubes-test.db.tar.gz
202612141905-devel/vm/archlinux/pkgs/qubes-test.files -> qubes-test.files.tar.gz
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
$ http /assets/repo/202612141905-devel/vm/archlinux/pkgs/qubes-test.db
Apache: 403 | nginx: 200 | nginx with the /assets location: 200
$ cd /var/lib/openqa/factory/repo/202612141905-devel && find . -type f | sort | xargs sha256sum | sha256sum && find . -mindepth 1 ! -path ./repo -printf '%y %m %P %l\n' | sort | sha256sum
0105724aa16be6983ad3139b97d5f87d0547427d5d9506ab793a6e7f24f1ea99  -
544ab654602ce03471caf38ea36b8633ee640d8cac79b2694f5591fbba90968d  -

=== openQArun: archive whose only entry is the link repo -> /var/lib/openqa/db, while a command of another pull request is queued there
$ comment 2
HTTP 200
service log: 200 queued
$ ls -A /var/lib/openqa/db
api-command-bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
db.lock
$ comment 1
HTTP 200
service log: 200 done
openQA jobs scheduled: 1
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
drwxr-xr-x geekotest:www 202612141905-devel
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
202612141905-devel/repo -> /var/lib/openqa/db
$ ls -A /var/lib/openqa/db
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
$ http /assets/repo/202612141905-devel/api-command-bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
Apache: 200 | nginx: 200 | nginx with the /assets location: 200
$ curl -s http://127.0.0.1/assets/repo/202612141905-devel/api-command-bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb | cut -c1-100
{"repo": "QubesOS/qubes-core-admin", "comment": {"body": "openQArun", "user": {"login": "maintainer"

=== openQArun: archive whose only entry is the link repo -> /var/lib/openqa/share/tests/qubesos/api (the directory of the API itself)
$ comment 1
HTTP 200
service log: 200 done
openQA jobs scheduled: 1
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
drwxr-xr-x geekotest:www 202612141905-devel
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
202612141905-devel/repo -> /var/lib/openqa/share/tests/qubesos/api
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
 D api/gitlab-api.ini
 D api/gitlab-api.service
 D api/gitlab_api.py
$ http /assets/repo/202612141905-devel/gitlab_api.py
Apache: 200 | nginx: 200 | nginx with the /assets location: 200

=== openQArun: archive with repo/key.pub and the links repo/database.ini, repo/openqa.ini (to the files in /etc/openqa) and repo/etc -> /etc
$ comment 1
HTTP 200
service log: 200 done
openQA jobs scheduled: 1
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
drwxr-xr-x geekotest:www 202612141905-devel
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
202612141905-devel/database.ini -> /etc/openqa/database.ini
202612141905-devel/etc -> /etc
202612141905-devel/openqa.ini -> /etc/openqa/openqa.ini
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
$ http /assets/repo/202612141905-devel/openqa.ini
Apache: 403 | nginx: 200 | nginx with the /assets location: 200
$ http /assets/repo/202612141905-devel/database.ini
Apache: 403 | nginx: 200 | nginx with the /assets location: 403
$ http /assets/repo/202612141905-devel/etc/passwd
Apache: 403 | nginx: 200 | nginx with the /assets location: 200
$ curl -s http://127.0.0.1:8080/assets/repo/202612141905-devel/database.ini
[production]
dsn = DBI:Pg:dbname=openqa
$ curl -s http://127.0.0.1:8081/assets/repo/202612141905-devel/etc/passwd | head -n 2
root:x:0:0:root:/root:/bin/bash
nobody:x:65534:65534:nobody:/var/lib/nobody:/bin/bash

=== openQArun: archive with the link leak -> /etc/openqa/openqa.ini followed by the entry leak/x, which unzip cannot write
$ comment 1
HTTP 500
service log: subprocess.CalledProcessError: Command '['unzip', '-q', '/tmp/tmp1xpg4gol', '-d', '/var/lib/openqa/factory/repo/202612141905-devel']' returned non-zero exit status 2.
openQA jobs scheduled: 0
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
drwxr-xr-x geekotest:www 202612141905-devel
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
202612141905-devel/leak -> /etc/openqa/openqa.ini
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
$ http /assets/repo/202612141905-devel/leak
Apache: 403 | nginx: 200 | nginx with the /assets location: 200

=== openQArun: archive without a repo directory
$ comment 1
HTTP 500
service log: FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/openqa/factory/repo/202612141905-devel/repo'
openQA jobs scheduled: 0
$ find /var/lib/openqa/factory/repo -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\n'
drwxr-xr-x geekotest:www 202612141905-devel
$ find /var/lib/openqa/factory/repo -type l -printf '%P -> %l\n' | sort
$ ls -A /var/lib/openqa/db
db.lock
$ git -C /var/lib/openqa/tests/qubesos status --short --untracked-files=no
```

</details>

<details><summary>Regression: function-level check on 59 archives (six real), then compile and pyflakes on both trees</summary>

`unpack_check.py` runs the unzip and rename code of `main` and the new helper on the same archive in fresh directories, as an unprivileged user, and compares what each publishes. The first six rows are real archives, and three of them are the ones used in the container. A count of 0 differences leaves out the empty `repo` directory that `main` keeps in every build. The trigger API has no unit tests and no CI job.

```text
$ runuser -u nobody -- python3 -W ignore unpack_check.py api/gitlab_api.py archives/*.zip > result.jsonl
59 archives, 0 not as expected with the patched code
$ python3 table.py result.jsonl
```

| archive | main 75ca7bdb | patched | as expected |
|---|---|---|---|
| real archive qubes-app-linux-usb-proxy-18913734141.zip | published (62 entries) | published (61 entries) (0 differences from main) | yes |
| real archive qubes-continuous-integration-18933142895.zip | published (144 entries) | published (143 entries) (0 differences from main) | yes |
| real archive qubes-core-admin-18945262303.zip | published (12 entries) | published (11 entries) (0 differences from main) | yes |
| real archive qubes-core-qrexec-18935130851.zip | published (106 entries) | published (105 entries) (0 differences from main) | yes |
| real archive qubes-gui-agent-linux-18855561589.zip | published (122 entries) | published (121 entries) (0 differences from main) | yes |
| real archive qubes-linux-kernel-18907677430.zip | published (14 entries) | published (13 entries) (0 differences from main) | yes |
| benign: Arch repo-add links, entry without mode, nested zip | published (14 entries) | published (13 entries) (1 differences from main) | yes |
| benign, service umask 077 | published (14 entries) | published (13 entries) (6 differences from main) | yes |
| benign with an executable file (stored mode 0755) | published (3 entries) | published (2 entries) (1 differences from main) | yes |
| link to a file in the same directory, two levels down | published (5 entries) | published (4 entries) (0 differences from main) | yes |
| entries outside repo/ next to a good repo/ | published (4 entries) | published (1 entries) (2 differences from main) | yes |
| names ../x, /abs/x, repo/../repo/x, C:/x and a backslash name | error: unzip exit status 1; build dir left: dir, 10 entries | published (3 entries) (12 differences from main) | yes |
| fifo entry | published (3 entries) | published (2 entries) (0 differences from main) | yes |
| only an empty repo/ directory | published (1 entries) | published (0 entries) (0 differences from main) | yes |
| top-level repo -> outside directory (absolute) | published (2 entries); OUTSIDE FILES MOVED; links: repo -> /tmp/unpack-check-7e4ds5tw/outside/db | error: ValueError: unexpected symlink in repo artifact: 'repo' -> '/outside/db' | yes |
| top-level repo -> outside directory (relative) | published (2 entries); OUTSIDE FILES MOVED; links: repo -> ../../outside/db | error: ValueError: unexpected symlink in repo artifact: 'repo' -> '../../outside/db' | yes |
| top-level repo -> file next to it | error: NotADirectoryError: [Errno 20] Not a directory: '/target-main/202612141200-devel/repo'; build dir left: dir, 2 entries | error: ValueError: unexpected symlink in repo artifact: 'repo' -> 'x' | yes |
| link -> outside file (absolute) | published (3 entries); links: leak -> /tmp/unpack-check-7e4ds5tw/outside/secret.txt | error: ValueError: unexpected symlink in repo artifact: 'repo/leak' -> '/outside/secret.txt' | yes |
| link -> outside file (relative) | published (3 entries); links: leak -> ../../../outside/secret.txt | error: ValueError: unexpected symlink in repo artifact: 'repo/leak' -> '../../../outside/secret.txt' | yes |
| link below a directory stored with mode 0311 | published (4 entries); links: x/leak -> /tmp/unpack-check-7e4ds5tw/outside/secret.txt | error: ValueError: unexpected symlink in repo artifact: 'repo/x/leak' -> '/outside/secret.txt' | yes |
| link below a directory stored with mode 0444 | error: PermissionError: [Errno 13] Permission denied: '/target-main/202612141200-devel/repo/x' -> '/target-main/20; build dir left: dir, 4 entries; links: repo/x/leak -> /tmp/unpack-check-7e4ds5tw/outside/secret.txt | error: ValueError: unexpected symlink in repo artifact: 'repo/x/leak' -> '/outside/secret.txt' | yes |
| link inside before the move, outside after (repo/a/l -> ../../repo/key.pub) | published (4 entries); links: a/l -> ../../repo/key.pub | error: ValueError: unexpected symlink in repo artifact: 'repo/a/l' -> '../../repo/key.pub' | yes |
| link to a file in the parent directory (../key.pub) | published (5 entries); links: vm/up -> ../key.pub | error: ValueError: unexpected symlink in repo artifact: 'repo/vm/up' -> '../key.pub' | yes |
| link with ./ in the target (./key.pub) | published (3 entries); links: dot -> ./key.pub | error: ValueError: unexpected symlink in repo artifact: 'repo/dot' -> './key.pub' | yes |
| link to a directory in the same directory | published (4 entries); links: sub -> host | error: ValueError: unexpected symlink in repo artifact: 'repo/sub' -> 'host' | yes |
| link chain, link first (a -> b, b -> key.pub) | published (4 entries) | error: ValueError: unexpected symlink in repo artifact: 'repo/a' -> 'b' | yes |
| link chain, target first (b -> key.pub, a -> b) | published (4 entries) | error: ValueError: unexpected symlink in repo artifact: 'repo/a' -> 'b' | yes |
| file, then a link with the same name | error: unzip exit status 1; build dir left: dir, 3 entries | error: FileExistsError: [Errno 17] File exists: 'key.pub' -> '/target-patched/tmpjp1hea8_/repo/k' | yes |
| link, then a file with the same name | error: unzip exit status 1; build dir left: dir, 3 entries | error: FileExistsError: [Errno 17] File exists: 'key.pub' -> '/target-patched/tmpg1dmwk8a/repo/k' | yes |
| two links with the same name | error: unzip exit status 1; build dir left: dir, 4 entries | error: FileExistsError: [Errno 17] File exists: 'other' -> '/target-patched/tmp9r5azk_7/repo/k' | yes |
| link name ../../evil (a file key.pub is next to where it would go) | published (3 entries) | error: ValueError: unexpected symlink in repo artifact: '../../evil' -> 'key.pub' | yes |
| link name /abs/evil | error: unzip exit status 1; build dir left: dir, 5 entries | error: ValueError: unexpected symlink in repo artifact: '/abs/evil' -> 'key.pub' | yes |
| link name repo/../x | published (3 entries) | error: ValueError: unexpected symlink in repo artifact: 'repo/../x' -> 'key.pub' | yes |
| link name repo/./y | published (3 entries) | error: ValueError: unexpected symlink in repo artifact: 'repo/./y' -> 'key.pub' | yes |
| link name repo//z | published (3 entries) | error: ValueError: unexpected symlink in repo artifact: 'repo//z' -> 'key.pub' | yes |
| link outside repo/ to a file next to it (other/l -> f) | published (5 entries) | error: ValueError: unexpected symlink in repo artifact: 'other/l' -> 'f' | yes |
| link to itself | published (3 entries); links: a -> a | error: ValueError: unexpected symlink in repo artifact: 'repo/a' -> 'a' | yes |
| link loop a -> b, b -> a | published (4 entries); links: a -> b, b -> a | error: ValueError: unexpected symlink in repo artifact: 'repo/a' -> 'b' | yes |
| link to a missing file | published (3 entries); links: a -> nothing | error: ValueError: unexpected symlink in repo artifact: 'repo/a' -> 'nothing' | yes |
| link target .. | published (3 entries); links: p -> .. | error: ValueError: unexpected symlink in repo artifact: 'repo/p' -> '..' | yes |
| link target . | published (3 entries); links: q -> . | error: ValueError: unexpected symlink in repo artifact: 'repo/q' -> '.' | yes |
| link with an empty target | published (3 entries) | error: ValueError: unexpected symlink in repo artifact: 'repo/r' -> '' | yes |
| link target of 300 bytes | published (3 entries); links: long -> aaaaaaaa... | error: ValueError: unexpected symlink in repo artifact: 'repo/long' -> 'aaaaaaaa... | yes |
| link target of 64 MiB | published (2 entries) | error: ValueError: unexpected symlink in repo artifact: 'repo/huge' -> 'aaaaaaaa... | yes |
| link target with a NUL byte | published (3 entries) | error: ValueError: unexpected symlink in repo artifact: 'repo/a' -> 'key.pub\x00x' | yes |
| link target that is not UTF-8 | published (3 entries); links: a -> \udcff\udcfe | error: UnicodeDecodeError: 'utf-8' codec can't decode byte 0xff in position 0: invalid start byte | yes |
| link target with a trailing slash (key.pub/) | published (3 entries); links: x -> key.pub/ | error: ValueError: unexpected symlink in repo artifact: 'repo/x' -> 'key.pub/' | yes |
| link name with a trailing slash | published (3 entries) | error: ValueError: unexpected symlink in repo artifact: 'repo/w/' -> 'key.pub' | yes |
| link, then a file below it | error: unzip exit status 2; build dir left: dir, 3 entries | error: FileExistsError: [Errno 17] File exists: 'key.pub' -> '/target-patched/tmp_0xmlf1w/repo/l' | yes |
| unzip error after a link (leak -> outside file, then leak/x) | error: unzip exit status 2; build dir left: dir, 3 entries; links: leak -> /tmp/unpack-check-7e4ds5tw/outside/secret.txt | error: ValueError: unexpected symlink in repo artifact: 'leak' -> '/outside/secret.txt' | yes |
| file and directory with the same name | error: unzip exit status 2; build dir left: dir, 2 entries | error: NotADirectoryError: [Errno 20] Not a directory: '/target-patched/tmpr2es98fv/repo/k/f' | yes |
| no repo/ in the archive | error: FileNotFoundError: [Errno 2] No such file or directory: '/target-main/202612141200-devel/repo'; build dir left: dir, 2 entries | error: FileNotFoundError: [Errno 2] No such file or directory: '/target-patched/tmpoh0i1_u4/repo/' -> '/target-patch | yes |
| top-level repo -> another build (file with that name in the archive) | error: NotADirectoryError: [Errno 20] Not a directory: '/target-main/202612141200-devel/repo'; build dir left: dir, 2 entries | error: ValueError: unexpected symlink in repo artifact: 'repo' -> '202612131200-devel' | yes |
| corrupted member data | error: unzip exit status 2; build dir left: dir, 3 entries | error: BadZipFile: Bad CRC-32 for file 'repo/key.pub' | yes |
| member flagged as encrypted | error: unzip exit status 2; build dir left: dir, 2 entries | error: RuntimeError: File <ZipInfo filename='repo/enc' filemode='-rw-r--r--' file_size=2> is encrypted, passwor | yes |
| not a zip file | error: unzip exit status 9; build dir left: dir, 0 entries | error: BadZipFile: File is not a zip file | yes |
| build directory already exists and is not empty (same minute) | error: FileExistsError: [Errno 17] File exists: '/target-main/202612141200-devel'; build dir left: dir, 1 entries | error: OSError: [Errno 39] Directory not empty: '/target-patched/tmpi1vj5dgu/repo/' -> '/target-patched/20; build dir left: dir, 1 entries | yes |
| build directory already exists and is empty | error: FileExistsError: [Errno 17] File exists: '/target-main/202612141200-devel'; build dir left: dir, 0 entries | published (1 entries) (1 differences from main) | yes |
| repo is a regular file | error: NotADirectoryError: [Errno 20] Not a directory: '/target-main/202612141200-devel/repo'; build dir left: dir, 1 entries | error: NotADirectoryError: [Errno 20] Not a directory: '/target-patched/tmp851px8f8/repo/' -> '/target-patched/202612 | yes |

```text
$ git log -1 --format=%H; python3.12 -m py_compile api/gitlab_api.py; pyflakes api/gitlab_api.py
75ca7bdbab520b1d09b50c30da3a412c19de3ac1
py_compile: ok
api/gitlab_api.py:632:5: local variable 'job_details' is assigned to but never used
pyflakes exit status: 1
$ git log -1 --format=%H; python3.12 -m py_compile api/gitlab_api.py; pyflakes api/gitlab_api.py
6fd1e920db7099126d614827b8234868733b5283
py_compile: ok
api/gitlab_api.py:653:5: local variable 'job_details' is assigned to but never used
pyflakes exit status: 1
```

</details>

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Gemini 4 Neon and Claude Fable 5.2, patch by Claude Fable 5.2, review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
