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
