# Council EXP-U49-02-FABLE-A2-ci-note, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut proof-readme-ci-lines.md: openai/gpt-6.3-astra | 3 cuts applied, 0 not found | - | - | 28 s |
| reader proof-readme-ci-lines.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 49 s |
| cut tracker-note-ci.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 37 s |
| reader tracker-note-ci.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## proof-readme-ci-lines.md

Cut text: `/srv/lanes/council/EXP-U49-02-FABLE-A2-ci-note/round-2/cut-proof-readme-ci-lines.md` (3 cuts applied, 0 not found in the text).

### Cuts

- DELETE " successfully"
- REPLACE "The script headers explain how these runs differ from CI." WITH "The script headers explain the differences from CI."
- REPLACE "the CI build logs of the branch and `main`" WITH "CI build logs for the branch and `main`"

### Reader

1. The note explains why the qubes-zfs PR's first CI pipeline failed and what was checked outside CI. The install job failed before running the script, and the separate reproducibility failure also occurred on `main`.

2. The CI runner couldn't resolve the registry's download host, so maintainers didn't get an install result from that pipeline. The reproducibility check also found a difference in `python3-pyzfs` on both branches. User impact is not stated.

3. What the PR changes is not stated.

4. Running the same install script with the pipeline's packages and image checks the step CI never reached. Testing `main` alongside the branch helps distinguish an existing failure from a regression.

5. I'd check the script headers for differences from CI, confirm the image and packages match the failed job, and compare the `python3-pyzfs` differences on both branches. Has the install job since passed in CI?

6. I skimmed these sentences:
   - “The script headers explain the differences from CI.”
   - “`build/`: CI build logs for the branch and `main`, the build script, and the compile check without libudev.”
   - “`build/ci-2026-12-17/` holds the CI check scripts, excerpts from four CI job logs, and build and install logs.”

7. Yes, if available. I'd want to see what the PR fixes and whether the installed packages work as intended. There's no “Testing and verification” section in this excerpt.

## tracker-note-ci.md

Cut text: `/srv/lanes/council/EXP-U49-02-FABLE-A2-ci-note/round-2/cut-tracker-note-ci.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The PR's first pipeline failed in the install job for reasons unrelated to the change." WITH "The change didn't cause the install failure in the PR's first pipeline."
- REPLACE "The public log of [job 19099541445](https://gitlab.com/QubesOS/qubes-zfs/-/jobs/19099541445) ends like this:" WITH "End of the public [job 19099541445 log](https://gitlab.com/QubesOS/qubes-zfs/-/jobs/19099541445):"
- REPLACE "I reran the image pull on 17 Dec and ran CI's install script outside CI in that image." WITH "On 17 Dec I pulled the image again and ran CI's install script in it outside CI."
- REPLACE "the same one main's passing install job pulled on 4 Dec." WITH "matching main's passing install job on 4 Dec."
- REPLACE "The repro job can fail without blocking CI. It also failed on main's last pipeline" WITH "The nonblocking repro job also failed on main's last pipeline"
- REPLACE "The update adds 12 files under `build/ci-2026-12-17/` and three README edits, which `README.diff` shows." WITH "It adds 12 files under `build/ci-2026-12-17/` and three README edits (see `README.diff`)."

### Reader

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
