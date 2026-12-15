# QubesOS/qubes-core-admin-linux#254: decision

Decision: rewrite, in the code that owns the state. New commit c902ed3499f2 (tree
fe2f62f391806d25e3fa3bd2e9dc93df0a5b7f48) replaces 07d3c73 (tree 50ac86da) on the same base f2120f69f8fa. Written by
Claude Opus 5.5 on 15 Dec 2026: the writer gate fell back from Fable 5.2 and 5.1, which answered with provider
errors (`family.note`), as the 15 Dec amendment allows.

## Why not keep the code

Council round 2 (Gemini 4 Neon) found that qubes-receive-updates called `rpmcanon` without `--dbpath`, so rpmcanon
checked signatures against dom0's full RPM database. That database holds keys of disabled repositories (devel,
unstable, community templates). A package signed by one of them passed rpmcanon, was written to
`/var/lib/qubes/updates/rpm` and reached librpm in `rpmkeys -K` before it was refused; and a package signed by a key
that is only in the run's keyring was refused. rpmcanon was put in front of rpmkeys so that librpm doesn't parse such
packages (899bd59, "So that next RPM vuln will not make us issue a QSB"), and qvm-template passes the temporary
database to both tools (core-admin-client `qvm_template.py`). The commit message's "checks them against these keys
only" was not true for the first check. The lab run shows both effects on the PR head and their absence on the
revision (PR-254/proof/RESULTS.md: S2, S4, J1b, J5).

## What changes (all in qubes-receive-updates, the owner of the check, plus one test line)

1. `rpmcanon --dbpath=<the temporary database>`, as qvm-template does.
2. The keys are imported from the descriptor that was opened, locked and checked (`stdin=keyring_fd`,
   `/dev/stdin`), so the keys always come from the locked file.
3. `test_dnf_error` also checks that dnf's error names the missing repository, so it fails on the base (it passed
   there only because the helper was missing, exit 127).
4. Three comments say why (a killed run's leftover; what the final `flock` waits for; what dnf would do with a
   command), and the commit message was written again from the final diff.

## What stays, and why

- The design is the one marmarek asked for on this PR
  (https://github.com/QubesOS/qubes-core-admin-linux/pull/254#issuecomment-7656897383): export the enabled
  repositories' keys, verify with them only, refuse without the file, lock it, remove it after receiving. He has not
  commented since our revision of 14 Dec, so nothing else was asked (C6.3).
- Owner of the state: qubes-dom0-update knows which repositories this run uses and when packages are expected;
  qubes-receive-updates is where packages from the UpdateVM enter dom0. One place picks the keys (the helper), one
  verifies (the receiver), one lock.
- The helper `qubes-export-repo-keys` has one caller (C3.2): it stays because it is the only part CI can test (14
  cases with dnf5), and the option selection is where an earlier draft broke qubes-dist-upgrade's `--releasever`
  call. marmarek merged the same helper-plus-test pattern in
  https://github.com/QubesOS/qubes-core-admin-linux/pull/235.
- Size (C3.1): 94 changed non-test lines (88 before; the extra 6 are the comment and import lines above). The three
  parts of the design need the export, the receiver check and the removal; no part can go.
- Three removals of the keyring in qubes-dom0-update (C3.7): a killed run's leftover at the start, the EXIT trap,
  and under the lock after the download. Each covers a different exit; a lock in the trap would hold Ctrl-C until a
  transfer ends.
- Parent f2120f6 stays: main 2532b67 touches only vmupdate/*.py, which this PR doesn't; the merge with 2532b67 is
  clean and passes CI (59 passed). marmarek merges PR branches with merge commits (guide section 5).

## Not done, with reasons

- The keyring outlives a run killed by SIGKILL or a power loss until the next run removes it; marmarek's design
  ties the lifetime to the file. Named as a limit in FACTS.md.
- The progress download path ignores repository options on main too: tracker note
  (PR-254/TRACKER-NOTE-progress-path.md), not part of this PR.
- No reply to marmarek: nobody asked for this revision, and our 14 Dec comment answers his design request. Whether
  the push needs a one-line note is the judge's call (the new rpmcanon check changes what a reviewer would test).

## Diff against the base f2120f6

Before (07d3c73 / 4400a1d, tree 50ac86da): 5 files changed, 267 insertions(+), 2 deletions(-).
After (c902ed3, tree fe2f62f3): 5 files changed, 272 insertions(+), 4 deletions(-). No reviewer asked about size;
the growth is the rpmcanon option, the descriptor import, one test assertion and comment lines.

## Evidence

- CI-equivalent checks (aws3, the GitLab CI image, core-admin-client e0746d6): `work/logs/ci-run-r3.log`: black,
  pylint 10.00/10, mypy clean; `run-tests.sh` 59 passed on the revision and on its merge with main 2532b67 (main:
  45); the base f2120f6 with the new test file: 14 failed, 45 passed (test_dnf_error included).
- Lab run on the built package, five arms: `PR-254/proof/RESULTS.md` and `PR-254/proof/logs/`.
- openQA build 202612141655 tested the PR head (TC_00_Dom0Upgrade 9 of 9 on fedora-44 and debian-13 UpdateVMs; the
  whonix-gateway-18 failures also happen in baseline job 208734, `work/openqa-whonix-baseline.txt`). The revision
  changes only the receiver's signature check; openQA has not run it.
