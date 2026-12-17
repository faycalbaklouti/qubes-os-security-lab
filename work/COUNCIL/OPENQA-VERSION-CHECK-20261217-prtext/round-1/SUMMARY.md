# Council OPENQA-VERSION-CHECK-20261217-prtext, round 1 (prose, QubesOS/openqa-tests-qubesos), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut pr-title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 19 s |
| reader pr-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |
| cut pr-body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 38 s |
| reader pr-body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## pr-title.txt

Cut text: `/srv/lanes/council/OPENQA-VERSION-CHECK-20261217-prtext/round-1/cut-pr-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This adds an openQA job to check component versions across multiple qubes. The title doesn't say which components it checks or what versions it expects.

2. Not stated.

3. It adds a job that checks component versions across qubes.

4. Not stated.

5. Which qubes and components does the job cover? What determines the expected version, and how does it handle legitimate version differences between qubes? What makes the job fail?

6. None.

7. Yes, if available. I'd want to see the job detect an unexpected version and pass on a correctly configured system. The supplied text has no “Testing and verification” section.

## pr-body.md

Cut text: `/srv/lanes/council/OPENQA-VERSION-CHECK-20261217-prtext/round-1/cut-pr-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Add a job that fails when dom0 and the templates got different versions of the same Qubes component." WITH "The new job fails if Qubes component versions differ between dom0 and the templates."
- REPLACE "Until now only the GitHub reporting script compares them, and it only prints a warning while the update job passes." WITH "Currently only the GitHub reporting script compares versions. It warns, but the update job passes."
- REPLACE "The job reads the parent job's `sut_packages.txt` and takes the components from `utils/github_package_mapping.json`, like the reporting script." WITH "The job reads the parent's `sut_packages.txt` and uses the reporting script's component mapping in `utils/github_package_mapping.json`."
- REPLACE "The test suite needs `START_AFTER_TEST=system_tests_update`, and a failure there doesn't cancel the other tests of the run." WITH "The suite needs `START_AFTER_TEST=system_tests_update`. A failed check doesn't cancel other tests."
- REPLACE "Fedora templates have Fedora's own kernel and xen-libs packages, so the check skips those names outside dom0. Otherwise it would fail on every run." WITH "The check skips kernel and xen-libs outside dom0 because Fedora's own packages would fail every run."
- REPLACE "A scratch parent job wrote the `sut_packages.txt` of a real update job from openqa.qubes-os.org, and the new job ran chained after it." WITH "The new job ran after a scratch parent that wrote a real update job's `sut_packages.txt` from openqa.qubes-os.org."
- REPLACE "Both lists gave the same results with the qemu backend and with `BACKEND=null`." WITH "Both lists gave the same results with qemu and `BACKEND=null`."
- REPLACE "Replayed over the 35 update jobs whose lists openqa.qubes-os.org still keeps, the check passes the 24 runs up to 12 Nov and fails the 11 runs since 19 Nov, each time on core-admin-client only." WITH "Of the 35 update lists still on openqa.qubes-os.org, all 24 through 12 Nov passed. All 11 since 19 Nov failed on core-admin-client alone."
- REPLACE "Not tested: the job on openqa.qubes-os.org itself, with its job group and workers." WITH "Not tested: the job group and workers on openqa.qubes-os.org."

### Reader

1. This adds a separate openQA job that fails when Qubes component versions differ between dom0 and the templates. It uses the package list from the update job and leaves other tests running.

2. Maintainers can get a passing update job despite a version mismatch. Since the 19 Nov build, Debian and Whonix templates have had an older core-admin-client than dom0 and Fedora. Only the GitHub reporting script warns about it.

3. The new job reads the parent’s `sut_packages.txt`, maps packages to components using the existing GitHub reporting data, and compares versions. It skips the usual startup and tests and excludes kernel and xen-libs outside dom0.

4. Reusing the reporting script’s mapping keeps the two checks consistent. A separate job makes mismatches visible as failures without cancelling other tests. The exclusions avoid failures caused by Fedora’s own packages.

5. I’d check whether the suite is actually scheduled after `system_tests_update`, what happens if the parent’s package list is missing or incomplete, and whether any other components legitimately differ across distributions.

6. I’d skim the following sentences on a first pass:
   - “With `CHECK_PACKAGES_VERSIONS=1`, main.pm skips the usual startup and tests.”
   - “The suite needs `START_AFTER_TEST=system_tests_update`.”
   - “Written with AI assistance: Claude Opus 5.5 wrote the check and this text and ran the tests, and GPT 6.3 Astra reviewed the plan, the patch and the text.”

7. Yes. The trace headings suggest tests against existing package lists. I’d want to know whether the job also ran under openQA with the actual parent dependency and artifact retrieval.
