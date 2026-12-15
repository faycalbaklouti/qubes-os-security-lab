# QubesOS/openqa-tests-qubesos: push plan for the new PR

One new PR with one commit on upstream `main`. The commit is unsigned. Author and committer are
`faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, and it has no trailer. Claude Fable 5.2
wrote the code and the commit message.

| | commit | tree |
|---|---|---|
| parent: upstream `main` | `75ca7bdbab520b1d09b50c30da3a412c19de3ac1` | `f48d7398d458ccd67a53e98d7215455adafd244b` |
| `api: refuse unexpected symlinks in a repo artifact` | `6fd1e920db7099126d614827b8234868733b5283` | `e407fbde02ddf49a6655b1862e340c435581597d` |

The tree `e407fbde...` is the one the shape round reviewed (`COUNCIL/EXP-U46-FABLE-PR/round-4/TREE`, three
critics, all `ship`) and the one the proof ran on (`tree of the fix` in `openqa-stack/environment.log` of the
proof folder). The commit `6fd1e920...` is the one in the logs. Push only this tree.

Files in this lane directory:

| file | what | sha256 |
|---|---|---|
| `bundle/openqa-tests-qubesos-repo-artifact-symlinks.bundle` | ref `refs/heads/fix/repo-artifact-symlinks`, needs `75ca7bdb` | `624a0001bc5b7351e341821ee95eca8a843fe6d1c66dae8a02ec5f14321efe80` |
| `patch/0001-api-refuse-unexpected-symlinks-in-a-repo-artifact.patch` | the same commit as a patch | `a5352c770ad2406a1557a76909310596a6d7f0af2a998ba04099cfb4e718a30f` |
| `pr/pr-title.txt` | the PR title | |
| `pr/pr-body.md` | the PR body, four folds, `<PROOF_URL>` still to fill in | |
| `proof-for-publish/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks/` | the proof folder to publish | |

Applying the patch file to the tree of `75ca7bdb` gives the tree `e407fbde...` (checked with `git apply --cached`
and `git write-tree`). Fetching the bundle gives the commit, parent and tree of the table (checked with a
temporary ref in the lane's checkout).

Steps:

1. Look for a duplicate first. Search QubesOS/openqa-tests-qubesos for an open or merged PR or an issue about the
   repo artifact (`unzip`, `symlink`, `zipfile`, `gitlab_api`, `artifact`), by us or anyone, and read
   `tracker/docs/submissions.md`. On 14 Dec at 19:22 UTC there was none: no item by `faycalbaklouti`, the only
   keyword hit was the closed #25 (a SecureDrop test), and the open PRs #53, #56, #64, #66 and #69 are about
   other things. If one exists now, hold this item and say which.
2. Check upstream: `git ls-remote https://github.com/QubesOS/openqa-tests-qubesos refs/heads/main`. On 14 Dec at
   19:22 UTC it was `75ca7bdb`. If `main` moved, run `git log 75ca7bdb..origin/main -- api/gitlab_api.py`. Empty:
   go on without a rebase, the PR may start from the older commit. Not empty: hold the item, the lane has to
   rebase, test and run a shape round again.
3. Use the fork `faycalbaklouti/openqa-tests-qubesos`; create it if it doesn't exist. In a clone of it:
   `git fetch <bundle> fix/repo-artifact-symlinks:fix/repo-artifact-symlinks`. Check that
   `git rev-parse fix/repo-artifact-symlinks` prints `6fd1e920...`, `fix/repo-artifact-symlinks~1` prints
   `75ca7bdb...` and `'fix/repo-artifact-symlinks^{tree}'` prints `e407fbde...`.
4. Sign the commit without changing its tree, with committer `faycalbaklouti` and the noreply address:
   `git checkout fix/repo-artifact-symlinks && git commit --amend --no-edit -n -S` (key `C639016166787AC6`).
   Then check `git rev-parse 'HEAD^{tree}'` against the table,
   `git log -1 --format='%an <%ae> | %cn <%ce> | %G?'`, and that `git log -1 --format=%B` has no trailer.
5. Run the mechanical checks on the signed branch and paste their output into the judge note:
   `style-check --kind commit-msg --repo QubesOS/openqa-tests-qubesos` and
   `style-check --kind shape --git <clone> --base 75ca7bdbab520b1d09b50c30da3a412c19de3ac1`. In this lane both
   gave 0 FAIL and one WARN each (`prefix` and `size`); the sentence for each is in `NOTES.md`.
6. `git push <fork remote> fix/repo-artifact-symlinks`. It is a new branch, so no force.
7. Publish the proof folder under the name `QubesOS__openqa-tests-qubesos__repo-artifact-symlinks`. Replace
   `<PROOF_URL>` in `pr/pr-body.md` with the permalink of its `README.md`. Change nothing else in the body: it is
   the text of the last prose round of the council.
8. Open the PR: base `QubesOS/openqa-tests-qubesos` `main`, head `faycalbaklouti:fix/repo-artifact-symlinks`,
   title from `pr/pr-title.txt`, body from `pr/pr-body.md`, not a draft. Read the rendered page afterwards: four
   folds, the table, under 65,536 characters (the body has about 43,200).
9. Log the action.

The folds need no edit after signing. The "After" fold says that its commit hash is the one before signing and
that the tree hash is the same as in the PR.

If a log changes before posting, `pr/build_body.py pr/pr-template.md <run output> <harness dir> pr/pr-body.md`
builds the body again from the template and the logs. A body built again is a new text and needs a prose round.

For the priority judge: the tag is `[sec:low]`, as the independent review judged it. One fact is newer than that
review: openqa.qubes-os.org answers as nginx and returns the Arch database symlink of an existing build with the
size of its target (`openqa.qubes-os.org-public-head.log` in the proof folder), so its web server follows a
symlink inside a build. The PR text states that observation and marks the conclusion as an inference; it claims
nothing else about that host. In the test, nginx served a file that only the openQA user can read (`database.ini`, mode 0640) when it
passed `/assets` to the web UI. `/etc/openqa/client.conf` has the same owner and mode in the package; it was not
requested in any run, and the text makes no claim about it.
