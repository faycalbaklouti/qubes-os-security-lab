# Push procedure for the QubesOS/qubes-core-admin-linux#254 revision v2 (lane R1-254-REWORK)

Replaces the held item R1-254-keyring-revision (JUDGE-QUEUE/held/R1-254-keyring-revision.md, commit bd41250, never
pushed). No waiting time is left under rule 7e: marmarek's review comment is from 2026-12-12T17:53:53Z.

- PR: https://github.com/QubesOS/qubes-core-admin-linux/pull/254
- Head read on 2026-12-14 (~04:50Z, git fetch of the fork): faycalbaklouti:fix/receive-updates-one-transfer =
  fd8c3383d481e929df22a7cad468f0b66472938a, one commit on main f2120f69f8fa (the lock-only change marmarek reviewed).
  Upstream main was still f2120f69f8fa906698d994c68880c48a2ee87ddd.
- Revision: one commit, on the same base, that replaces fd8c3383. The lock-only change is superseded by the keyring
  design marmarek asked for, so this is the "single commit that must be replaced" case of REVIEW-RULES.md
  (force-push with lease). Stacking it on fd8c3383 would make the PR add the directory lock and then remove it.
  - bundle: /srv/qubes-lab/runs/completion-20261212/R1-254-REWORK/254/qubes-core-admin-linux-254-keyring-v2.bundle
    (refs/heads/r1-keyring-v2 = cda98ad40936f585141cd37eddcd58ad72deab1c; prerequisite f2120f69f8fa = upstream main)
  - patch: /srv/qubes-lab/runs/completion-20261212/R1-254-REWORK/254/0001-dom0-update-verify-packages-with-the-enabled-repos-k.patch
    (git am on main gives the same tree)
  - tree: 50ac86da3f338e0751bb4390529821f17635e397 (must be unchanged after signing)
  - author and committer: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c3e94171e5e251094a6d3a5c1e85a69cb6c4921a/proofs/QubesOS__qubes-core-admin-linux__254-keyring/README.md

Commands, in a clone of faycalbaklouti/qubes-core-admin-linux with upstream main fetched:

    git fetch /srv/qubes-lab/runs/completion-20261212/R1-254-REWORK/254/qubes-core-admin-linux-254-keyring-v2.bundle r1-keyring-v2:r1-keyring-v2-254
    git checkout r1-keyring-v2-254
    git commit --amend --no-edit -S'C639016166787AC6'
    test "$(git rev-parse 'HEAD^{tree}')" = 50ac86da3f338e0751bb4390529821f17635e397
    git log -1 --format='%an <%ae> | %cn <%ce> | %G?'
    git push --force-with-lease=fix/receive-updates-one-transfer:fd8c3383d481e929df22a7cad468f0b66472938a \
        origin HEAD:fix/receive-updates-one-transfer

Then, in this order: re-read the PR (head, comments, reviews); edit the title to pr-title.txt and the body to
pr-body.md in place; post reply-254.md as one comment; log each action with log_action.sh. If anyone commented after
2026-12-12T17:53:53Z, re-judge the texts against that first. Release4.3: no backport PR; the reply offers one (the
commit conflicts there in qubes-dom0-update and in the spec, so it needs a manual merge).
