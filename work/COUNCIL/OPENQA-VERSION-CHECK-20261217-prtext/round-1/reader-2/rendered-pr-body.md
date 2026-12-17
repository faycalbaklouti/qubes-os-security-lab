The new job fails if Qubes component versions differ between dom0 and the templates. Currently only the GitHub reporting script compares versions. It warns, but the update job passes. Since the 19 Nov build, core-admin-client has been 4.3.36 in dom0 and fedora-44-xfce but 4.3.35 in the Debian and Whonix templates.

The job reads the parent's `sut_packages.txt` and uses the reporting script's component mapping in `utils/github_package_mapping.json`. With `CHECK_PACKAGES_VERSIONS=1`, main.pm skips the usual startup and tests. The suite needs `START_AFTER_TEST=system_tests_update`. A failed check doesn't cancel other tests. The check skips kernel and xen-libs outside dom0 because Fedora's own packages would fail every run.

[collapsed: Testing and verification]

[collapsed: Failing run, job 209510's list]

[collapsed: Passing run, job 204519's list]

Written with AI assistance: Claude Opus 5.5 wrote the check and this text and ran the tests, and GPT 6.3 Astra reviewed the plan, the patch and the text.
