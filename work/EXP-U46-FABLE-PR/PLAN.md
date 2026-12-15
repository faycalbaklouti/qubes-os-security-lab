# Plan: openqa-tests-qubesos, unpack a repo artifact without restoring its links blindly

Target: QubesOS/openqa-tests-qubesos `main` at `75ca7bdbab520b1d09b50c30da3a412c19de3ac1`, file `api/gitlab_api.py`. One commit, one PR, title suffix `[sec:low]` (kind and priority as judged by the independent review).

## Problem

`run_test_pr()` and `run_test()` unzip a GitLab `publish:repo` archive straight into `/var/lib/openqa/factory/repo/<buildid>/` and then move the children of `<buildid>/repo` one level up. For `run_test_pr()` the archive is whatever the pull request's own pipeline produced, and `unzip` restores its symlinks: a top-level `repo` link to a directory makes the move loop empty that directory into the public asset directory, and every other link is published as it is.

## What the code and the data say (logs in `plan-evidence/`)

- Owner of the state: the two identical 13-line download/unzip/move blocks (lines 337-349 and 564-576) are the only code that unpacks an archive or writes below `TARGET_REPO_DIR`; `run_test_iso()` streams an ISO. No helper exists for this.
- The file already needs Python 3.12 (nested quotes in f-strings, lines 402 and 621). There `zipfile` extracts a symlink entry as a regular file holding the target, drops `..` and a leading `/` from names, and ignores stored modes (`zipfile-facts.log`, Python 3.12.3; same code on 3.13, 3.14 and main, `cpython-zipfile-extract-member.txt`).
- Six real `publish:repo` archives from six repositories (r4.3 and devel, PR and main pipelines, `real-archives-links.log`, `real-archives-names.log`): all 460 members are clean names under `repo/`, modes are 0755 and 0644, and the only links are the two that Arch `repo-add` makes, `qubes-test.db -> qubes-test.db.tar.gz` and `qubes-test.files -> qubes-test.files.tar.gz`, each to a file in its own directory. pacman fetches `qubes-test.db` (`extra-files/update/atestrepo.py`), so these two must keep working.
- openqa.qubes-os.org answers as nginx and returns `qubes-test.db` of a current build with the size of its target (public HEAD requests, `production-public-head.log`).
- Unmodified `main` on a real openQA stack (`openqa-stack-main-75ca7bdb.log`): the `repo` link moves the files of `/var/lib/openqa/db` and of the API's own directory into the build, and Apache and nginx serve the moved API files (200); links to `/etc/openqa/openqa.ini`, `/etc/openqa/database.ini` and `/etc` are published, Apache refuses them (403) and nginx in both of openQA's set-ups serves them (200), except `database.ini` when nginx reads the asset directory itself.
- Earlier attempts in our lanes: `b7290b44` (refuse every link `find` sees after `unzip`) broke the Arch links and left links behind when `unzip` failed. `f6e79b1d` (written by a Gemini model, reviewed by Claude Opus 5.5) is correct but +97/-26, or +82/-26 with the review's trim.

## Options

A. Keep `f6e79b1d` plus the trim. `zipfile`; every entry is checked before anything is written (under `repo/`, no `..`, only regular files, directories and links); a 12-line lexical resolver accepts any relative link that stays inside `repo/` and ends at a regular file; staging directory; one rename; the helper returns False and both callers answer 400. Cost: +82/-26, five new imports, a resolver for links no real archive contains, a new return protocol at both call sites.

B. Keep `unzip`. Extract into a private directory under `TARGET_REPO_DIR`, walk the result, refuse any link that is not to a regular file in its own directory, rename into place. Normal archives keep their modes and mtimes. Cost: the check runs after the links exist, so it has to see everything `unzip` made. A link below a directory whose stored mode is 0311 or 0444 is not seen by `os.walk` with `os.path.islink` (`unzip-walk-trap.log`); the first patch failed in this way.

C. `zipfile` into a `tempfile.TemporaryDirectory(dir=TARGET_REPO_DIR)` (mode 0700, same filesystem, removed on any error), re-create only the links that `repo-add` makes, rename `repo` to `<buildid>`. One helper called from both places, about +40/-26, new imports `stat` and `zipfile`.

D. Keep everything and only refuse a top-level `repo` that is a link (about 4 lines in each block). It stops the move. It leaves every other link published, and the run above shows nginx serving them, so it fixes half of the report.

## Trade-offs

- A or C: A also accepts links such as `../key.pub`; C refuses them. None of the six sampled archives contains a link to another directory, and reviewers ask for an allow-list as narrow as the need (omeg: "an explicit extension blocklist seems like a wrong approach", https://github.com/QubesOS/qubes-core-agent-windows/pull/21). A answers 400; C raises, as every failure after the parameter checks does in this file (400 only at lines 493-527 and 636).
- B or C: B changes nothing for normal archives. C publishes with the service's umask instead of the stored modes (the same 0755/0644 for the six real archives) and without stored mtimes, and no longer leaves the empty `<buildid>/repo` directory, which no test reads. C needs no search after extraction, and the server stops running `unzip` on pull request input.
- None of the options limits the decompressed size.

## Decision (after council round 1; all three critics chose C)

C, written by Claude Fable 5.2. The helper, in this order:
1. Download to a temporary file as today; open it with `zipfile` inside a `TemporaryDirectory` under `TARGET_REPO_DIR`.
2. Extract every member that is not a link with `ZipFile.extract()`. Their names and types are left to `zipfile`: it keeps them inside the staging directory and writes regular files and directories only. Only `repo/` is published.
3. Then, for each link member: its name must start with `repo/` and equal its `os.path.normpath()`; its target must contain no `/`; the target next to it must be a regular file and not a link. Otherwise raise `ValueError` naming the entry. Create it with `os.symlink()`, which fails if the destination exists.
4. Rename the staging `repo` to `<buildid>`. A missing `repo` or a non-empty existing build directory makes the rename fail.

Refused archives raise (HTTP 500, the entry in the service log). Not added: a check on names of members that are not links, a refusal of special-type entries, a size cap for link targets (`unzip-large-link-entry.log`: `unzip` on `main` holds a 512 MiB link target in memory too), a prefix for the staging directory, a guard for an existing empty build directory. Reasons are in `COUNCIL/EXP-U46-FABLE-PR/round-1/RESPONSES.md`.

Evidence for the maintainers' preference: marmarta rejected a larger change because "this literally has a one-line fix" (https://github.com/QubesOS/qubes-desktop-linux-manager/pull/362); Marek asked for one function that does the job instead of further passes (https://github.com/QubesOS/qubes-core-admin/pull/999) and removes redundant code in this repository (https://github.com/QubesOS/openqa-tests-qubesos/pull/3); the file itself gates input with allow-lists (`repo_allowlist`, `user_allowlist`, `allowlist_params`).

## Commit, title, text

- Commit: subject `api: refuse unexpected links in a repo artifact`, body of at most eight lines wrapped at 72 (what was wrong, why a `repo`-only check is not enough, what the change does, the mode change). Author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned in this lane (the judge signs the tested tree), no trailer.
- PR title: `api: stop a PR's repo artifact from moving or exposing server files [sec:low]`.
- PR text, visible: one paragraph of security grounds that is also the lead (attacker: the author of a pull request on an allow-listed repository, who controls the archive; boundary: directories the service user can write on the asset filesystem, and server files a published link points to; precondition: a maintainer's routine `openQArun`; shown on a private test stack; Qubes OS users and signed packages are not affected). Then cause and fix from the commit body, one table of three rows (before, after), one limitation (the production host was not tested). Folded: before; after with the reverted run; regression with the function-level check, `py_compile` and `pyflakes`. One link to the proof folder. Last lines: `Models used: ...` from the transcripts and council records, then `Written with AI assistance.`
- The shape review of the final tree is done by another model family than the one that wrote the code.

## Left out

Archive size limits, the PR-head re-read in `run_test_pr()` (a tracker note of its own), changes to CI or to the web server configuration.

## Proof on the final tree

Function-level check (the review's harness reworked for this helper: 52 archives with an expectation each, among them the six real ones), stock against patched, run as an unprivileged user. Then the real stack on a lab host: openSUSE Leap 15.6 with openQA, PostgreSQL, Apache and nginx as openQA configures them, the API started as its unit file does (uwsgi, `geekotest:www`), requests sent as signed `openQArun` webhooks and as the CI job's call to `/api/run_test`; stock, fixed and reverted. Crafted archives must be refused with nothing moved, published or scheduled; real archives must publish the same file contents, modes and link targets (without the empty `repo/` directory and timestamps), be served and schedule a job. The repository has no CI and no tests, so `py_compile` and `pyflakes` before and after.

## Decision on the title and the text (after council round 5, prose)

The PR title is the commit subject with the tag: `api: refuse unexpected symlinks in a repo artifact [sec:low]`. The title planned above (`api: stop a PR's repo artifact from moving or exposing server files`) is dropped. Both valid critics of round 5 chose the commit subject: the subject is what lands in this repository (marmarek merges with `Merge remote-tracking branch 'origin/pr/N'`, guide section 5), D2.1 of `qubes-description-quality` makes a one-commit PR title the commit subject, and the longer title repeated the first sentence of the text. The first sentence now names the PR author and the `openQArun` comment, and the grounds paragraph follows it, so the description says where the attacker comes from.

The text has four folds, not three: the reverted run has its own, as a critic asked. The visible text names one limitation (local stand-ins for GitHub and GitLab, no PR opened, nothing sent to the production trigger API) and one untested item (no worker ran the scheduled jobs), which is what check 5 of D6 allows. It also states one public observation of openqa.qubes-os.org, taken from a critic's proposal: its web server follows the Arch database symlink of an existing build.
