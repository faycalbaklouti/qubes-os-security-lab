The openQA trigger API unzips a pull request's GitLab repository archive into the public asset directory, symlinks included. A symlinked top-level `repo` folder makes the API move every file of another server directory into the published one.

Security grounds: anyone who opens a pull request on a repository in `repo_allowlist` controls that archive, because the `pr-*` pipeline runs the branch's own `.gitlab-ci.yml` and GitLab keeps symlinks. After the routine `openQArun` comment, they can empty any directory the service can write on the asset filesystem into `/assets/repo/`. Shown on a stock openQA install: the API's state and code directories were emptied and served over HTTP.

The fix unpacks the archive with Python's `zipfile` into a private staging directory and publishes it with one rename, so nothing is visible before every entry is checked. It refuses entries outside `repo/` and every symlink except relative links to files inside `repo/`, which Arch Linux `repo-add` creates.

| Archive | Before, and reverted | With the fix |
|---|---|---|
| Real `qubes-core-qrexec` (Arch links) | published, job posted | published, job posted |
| `repo` -> `/var/lib/openqa/db` | emptied into `/assets/repo/` | HTTP 400, intact |
| `repo/leak_db.txt` -> `/etc/openqa/database.ini` | published (Apache 403, web UI 200) | HTTP 400 |

Tested on openSUSE Leap 15.6 with openQA, Apache and `openqa-cli`, the API running as `geekotest:www`, with real `qubes-core-admin` and `qubes-core-qrexec` archives and crafted ones. Not run on openqa.qubes-os.org, so which directories share its asset filesystem is unknown. Full logs: PROOF_URL
