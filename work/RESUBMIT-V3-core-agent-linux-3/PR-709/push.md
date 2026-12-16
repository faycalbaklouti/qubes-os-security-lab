# Push instructions: QubesOS/qubes-core-agent-linux#709 (pr-revision)

| | |
|---|---|
| Bundle | `PR-709/qubes-core-agent-linux-709.bundle`, ref `refs/heads/mount-dirs-no-daemon-reload`, sha256 `bc504549ba00aaf2c12b23dd82832b4984cc91c3785c911d15315a157adf32d2`, requires `573c5c05` (main) |
| Commits (unsigned) | `43222acd` mount-dirs: do not reload systemd configuration; `975371f6` mount-dirs: add a test for the custom-persist path |
| Tree, as shape-reviewed (round 2) | `2ef9fb6adc65f0f519e533ba7a97f137c43d933f` |
| Replaces PR head | `594b7e6f0f964319c77fb28802acf3287ff936c4` |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>; no trailers |
| Diff against main | before: 3 files, +87 -1; after: 3 files, +66 -1 |
| Title | unchanged: `mount-dirs: do not reload systemd configuration [perf:low]` |
| Body | `PR-709/body.md` (the cut text of prose round 3) |

## Steps

1. Re-read the PR: expected open, head `594b7e6f`, no review or comment by a person (snapshot 04:07 UTC 16 Dec: only
   Codecov). If a person wrote since, stop and return the item to this lane.
2. Fetch the bundle ref, check the tree and identities against the table.
3. Sign both commits (`git rebase --exec 'git commit --amend --no-edit -S' 573c5c05`); the tree must stay `2ef9fb6a`.
4. `git push --force-with-lease=mount-dirs-no-daemon-reload:594b7e6f0f964319c77fb28802acf3287ff936c4 <fork> HEAD:mount-dirs-no-daemon-reload`
5. Publish `proof-for-publish/QubesOS__qubes-core-agent-linux__709-mount-dirs-v3/`, replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/77cb1e6b4ec7a474ca8999dfd239dd5a3193353a/proofs/QubesOS__qubes-core-agent-linux__709-mount-dirs-v3/README.md in the body with
   its permalink, then edit the body once. No comment on the PR.
