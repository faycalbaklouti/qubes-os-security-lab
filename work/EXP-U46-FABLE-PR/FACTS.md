# Fact list for the PR text (qubes-description-quality D1)

Written after the shape round said `ship`, from the final diff (commit `6fd1e920db7099126d614827b8234868733b5283`,
tree `e407fbde02ddf49a6655b1862e340c435581597d`) and the proof README. Placement: V visible, F fold, P proof
folder only, X dropped.

| # | Fact | Evidence | Place |
|---|---|---|---|
| 1 | Symptom: a PR's `publish:repo` archive can make the trigger API move server files into a published build, or publish symlinks to server files | `before-main.log`, cases 4 to 7 | V, sentence 1 |
| 2 | Who: the author of a PR on a repository in `repo_allowlist` (12 repositories by default); needs no write access (two of the PRs checked come from accounts with no association with the repository) | `api/gitlab_api.py` `verify_webhook_obj()`, `who-controls-the-archive.log` | V, grounds |
| 3 | What they control. Observed in three projects: GitLab has no custom CI path, a bot mirrors the PR as a merge commit to an unprotected `pr-N` branch, and a pipeline starts 10 to 16 seconds after the PR is opened. Inferred, not tried (no PR was opened): the author can change what the repo archive contains | `who-controls-the-archive.log` | V, grounds: the observation as one, the inference with "So I expect" |
| 4 | Boundary: the build directory that the API publishes against the other files of the openQA server | `before-main.log` | V, grounds |
| 5 | Precondition: an `openQArun` comment from a user in `user_allowlist`. How common: GitHub search finds such a comment on 193 PRs of the organisation, 84 of them opened in 2026, 6 in the last 30 days | `github_event()`, `openqarun-count.log` | V, second sentence of the text (the 2026 number); the other numbers P |
| 6 | Shown: a queued `openQArun` command of another PR and the API's own files moved into a build that Apache and nginx serve | `before-main.log`, cases 4 and 5 | V, table row 1; case 5 in F and P |
| 7 | Shown: symlinks to `/etc/openqa/openqa.ini`, `/etc/openqa/database.ini` and `/etc` published. Apache 403. Both nginx set-ups serve `openqa.ini` and `etc/passwd`. Only nginx that passes `/assets` to the web UI serves `database.ini` (mode 0640) | `before-main.log`, case 6 | V, table row 2 |
| 8 | Limit: only files of the openQA server are affected. No run requested a file with a private key or a password: `database.ini` on the instance has none, `client.conf` (same owner and mode) was not requested | `setup.sh`, logs | V, grounds (the limit only); the rest P, since what was not requested is no limit of the bug |
| 9 | In the archive of an existing build the Arch database is a symlink to a file beside it; on openqa.qubes-os.org HEAD requests for both return the same length and ETag. Inferred: the web server there follows symlinks in a build. Nothing is known about symlinks that point out of a build | `openqa.qubes-os.org-public-head.log`, `real-archives.log` | V, two sentences: the observation, then the inference with "I think"; details P |
| 10 | Cause: `unzip` restores symlinks; the rename loop follows a `repo` symlink; other symlinks stay in the build | `main` lines 337-349 and 564-576 | V |
| 11 | Fix: `zipfile` into a temporary directory next to the builds; only a symlink to a regular file beside it, by bare file name, is re-created; any other symlink refuses the archive; only `repo/` is published; one helper for both entry points | the diff | V, except the shared helper (the diff shows it; P) |
| 12 | Behaviour change: modes come from the service umask, stored times are lost; with umask 0022 the real archives kept their modes; an executable file stored as 0755 came out as 0644 | function check, `after-fix.log` hashes | V, its own paragraph |
| 13 | Other behaviour changes: no empty `repo` directory in a build, nothing left after a refused archive, an existing empty build directory is replaced, entries outside `repo/` dropped, a symlink to a symlink refused | function check | P (README "Other behaviour that changes") |
| 14 | With the fix: the crafted archives get HTTP 500, nothing published or moved, no job | `after-fix.log` | V, table; F |
| 15 | Real archives: same content hash and same type, mode, path and target hash on `main` and with the fix, through both entry points; one job each | `before-main.log`, `after-fix.log` | V, table row 3; F |
| 16 | The fix reverted gives the results of `main` | `reverted.log` | F (its own fold, the summary line says it); P |
| 17 | Function check: 59 archives, six real, all as expected | `function-check/result.md` | F; P |
| 18 | `py_compile` passes and `pyflakes` gives the same single warning on both trees; the trigger API has no unit tests or CI job | `checks.log` | F |
| 19 | Where it ran: openSUSE Leap 15.6, openQA, the API under uwsgi as in its unit file, Apache and two nginx configurations | `environment.log`, `setup.sh` | V, one sentence without versions and without uwsgi; versions and uwsgi F |
| 20 | Limitation: GitHub and GitLab were local stand-ins; no PR was opened; nothing was sent to the trigger API on openqa.qubes-os.org | `fake_forge.py` | V |
| 21 | No worker ran the scheduled jobs | `setup.sh` | V, last paragraph (the one untested item); P |
| 22 | The size of what an archive unpacks to is not limited, before or after | function check | P |
| 23 | How the bug was found, earlier patch attempts, the council rounds | lane records | X |
