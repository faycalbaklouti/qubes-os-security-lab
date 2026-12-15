# Push procedure for the QubesOS/qubes-core-admin-linux#254 revision (lane R1)

Not before 2026-12-13T17:53:53Z (rule 7e: one day after marmarek's review comment of 2026-12-12T17:53:53Z).

- PR: https://github.com/QubesOS/qubes-core-admin-linux/pull/254
- Head read by R1 at 2026-12-12T23:17Z and 2026-12-13T00:00Z: faycalbaklouti:fix/receive-updates-one-transfer =
  fd8c3383d481e929df22a7cad468f0b66472938a (one commit on main f2120f6). Thread then: codecov bot, then marmarek only.
- Revision: one commit that replaces fd8c338. The lock-only approach is superseded by the design marmarek asked for,
  so this is the "single commit that must be replaced" case of REVIEW-RULES.md (force-push with lease).
  - bundle: /srv/qubes-lab/runs/completion-20261212/R1/254/qubes-core-admin-linux-254-keyring.bundle
    (refs/heads/r1-keyring = bd41250882bd7213b620cf16d86a16117a1db14e; prerequisite f2120f69f8fa = upstream main)
  - patch: /srv/qubes-lab/runs/completion-20261212/R1/254/0001-dom0-update-verify-packages-with-the-enabled-repos-k.patch
  - tree: b2de4baf1f10913600a16fe18cf1beac89fe2a8d (must be unchanged after signing)
  - author and committer: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/64a5a151e906cba389b9a8b83fc2c156ae0b9aef/proofs/QubesOS__qubes-core-admin-linux__254-keyring/README.md

Commands, in a clone of faycalbaklouti/qubes-core-admin-linux with upstream main fetched:

    git fetch /srv/qubes-lab/runs/completion-20261212/R1/254/qubes-core-admin-linux-254-keyring.bundle r1-keyring:r1-keyring-254
    git checkout r1-keyring-254
    git commit --amend --no-edit -S'C639016166787AC6'
    test "$(git rev-parse 'HEAD^{tree}')" = b2de4baf1f10913600a16fe18cf1beac89fe2a8d
    git log -1 --format='%an <%ae> | %cn <%ce> | %G?'
    git push --force-with-lease=fix/receive-updates-one-transfer:fd8c3383d481e929df22a7cad468f0b66472938a \
        origin HEAD:fix/receive-updates-one-transfer

Then, in this order: re-read the PR (head, comments, reviews); edit the title to pr-title.txt (the priority judge
sets the suffix) and the body to pr-body.md in place; post reply-254.md as one comment on the PR; log each action
with log_action.sh. If anyone commented after 2026-12-12T17:53:53Z, re-judge the texts against that first.
