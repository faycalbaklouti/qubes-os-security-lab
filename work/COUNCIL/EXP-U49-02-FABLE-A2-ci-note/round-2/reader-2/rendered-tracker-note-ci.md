# Tracker note: CI of QubesOS/qubes-zfs#5, 17 December 2026

The change didn't cause the install failure in the PR's first pipeline. The runner couldn't resolve the registry's download host while pulling `host-fc41`, so the install script never ran. No PR changes or comments. A maintainer can rerun the failed jobs.

End of the public [job 19099541445 log](https://gitlab.com/QubesOS/qubes-zfs/-/jobs/19099541445):

```
$ docker pull registry.gitlab.com/qubesos/docker-images/${DIST-${CI_JOB_NAME#r4.3:install:}}:latest
latest: Pulling from qubesos/docker-images/host-fc41
failed to copy: httpReadSeeker: failed open: failed to do request: Get "https://cdn.registry.gitlab-static.net/gitlab/docker/registry/v2/blobs/sha256/d6/d6d5204c6d1c4e74d905abac35c9d553b885ce8f4a2088355ab8710036450e0e/data?<signed query shortened>": dial tcp: lookup cdn.registry.gitlab-static.net: no such host
ERROR: Job failed: exit status 1
```

On 17 Dec I pulled the image again and ran CI's install script in it outside CI. Its digest is `sha256:5087f906fea8cdb51e6ea55d75aaeb50b55e2f12c77feec931305621b51d0597`, matching main's passing install job on 4 Dec.

| Packages | Build | Install |
|---|---|---|
| From pipeline 3215604896 (the PR) | CI job 19099541444 passed | 228 packages, `Complete!`, exit 0 |
| PR head f84a0cfc, built outside CI | passed | 228 packages, `Complete!`, exit 0 |
| `main` b6b27b0, built outside CI | passed | 228 packages, `Complete!`, exit 0 |

The nonblocking repro job also failed on main's last pipeline ([3151904848](https://gitlab.com/QubesOS/qubes-zfs/-/pipelines/3151904848), 4 Dec), with the same line: "At least one package ... is not reproducible." In both runs, only `python3-pyzfs` differed.

Tracker edit: `proof-for-publish/` next to this note holds the updated `QubesOS__qubes-zfs__zpool-import-qube-volumes/` proof folder. It adds 12 files under `build/ci-2026-12-17/` and three README edits (see `README.diff`). Commit subject: `proofs: add the CI check of QubesOS/qubes-zfs#5`

GitLab expires the CI build artifacts after one day. I kept the archive (74 MB, not for publishing) in `ci-2026-12-17/` next to this note. `ci-artifacts-sha256.txt` in the new folder lists its hashes.
