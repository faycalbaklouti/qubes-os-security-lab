1. QubesOS/qubes-zfs#5 failed its first install job because the CI runner couldn't resolve the registry's download host. The author reproduced the install successfully outside CI and traced a separate reproducibility failure to a package that also fails on `main`.

2. The PR author and maintainers see a failed install job even though the install script never ran. The nonblocking reproducibility job also reports a difference in `python3-pyzfs` on both branches.

3. The tracker update adds the CI logs, build and install results, artifact hashes, and README edits to the existing proof folder. It leaves the upstream PR untouched.

4. Running the same install script outside CI with the PR's actual packages, a fresh PR build, and a `main` build distinguishes an infrastructure failure from an installation regression.

5. I'd check that the published logs substantiate all three install results, that the archived packages match the recorded hashes, and that the proof files contain no signed download URLs. Has a maintainer rerun the failed CI jobs?

6. I would have skimmed these sentences:
   - “Its digest is `sha256:5087f906fea8cdb51e6ea55d75aaeb50b55e2f12c77feec931305621b51d0597`, matching main's passing install job on 4 Dec.”
   - “It adds 12 files under `build/ci-2026-12-17/` and three README edits (see `README.diff`).”
   - “Commit subject: `proofs: add the CI check of QubesOS/qubes-zfs#5`”

7. There is no “Testing and verification” section to open. The visible log and comparison table already answer my main question about the install failure. I'd consult the full proof files before merging the tracker update.
