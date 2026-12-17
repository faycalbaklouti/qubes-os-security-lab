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
