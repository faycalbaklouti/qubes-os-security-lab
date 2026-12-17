The new job fails if Qubes component versions differ between dom0 and the templates. Currently only the GitHub reporting script compares versions. It warns, but the update job passes. Since the 19 Nov build, core-admin-client has been 4.3.36 in dom0 and fedora-44-xfce but 4.3.35 in the Debian and Whonix templates.

The job reads the parent's `sut_packages.txt` and uses the reporting script's component mapping in `utils/github_package_mapping.json`. With `CHECK_PACKAGES_VERSIONS=1`, main.pm skips the usual startup and tests. The suite needs `START_AFTER_TEST=system_tests_update`. A failed check doesn't cancel other tests. The check skips kernel and xen-libs outside dom0 because Fedora's own packages would fail every run.

<details><summary><strong>Testing and verification</strong></summary>

I ran the job on a private openQA instance (openQA 5.1797311333, os-autoinst 5.1797266970). The new job ran after a scratch parent that wrote a real update job's `sut_packages.txt` from openqa.qubes-os.org.

| Code | Parent's list | Result |
|---|---|---|
| this branch | [job 209510](https://openqa.qubes-os.org/tests/209510) (17 Dec) | job failed, listing core-admin-client |
| this branch | [job 204519](https://openqa.qubes-os.org/tests/204519) (12 Nov) | job passed |
| main, and this branch with the commit reverted | job 209510 | no comparison scheduled, main.pm runs startup instead |

Both lists gave the same results with qemu and `BACKEND=null`. With `BACKEND=null`, a failing check shows as a canceled module in a failed job, because os-autoinst then reads a serial log that this backend doesn't write.

Of the 35 update lists still on openqa.qubes-os.org, all 24 through 12 Nov passed. All 11 since 19 Nov failed on core-admin-client alone. A list with only qubes-split-ssh-dom0 changed fails on app-linux-split-ssh, so dom0 and template packages with different names are compared too. A failed or empty list of one qube, a list without templates, an empty list and a missing list all fail the job with a message. With the variable unset, all 73 test suites in templates.json schedule the same modules as on main.

Not tested: the job group and workers on openqa.qubes-os.org.

Proof and full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ac832cfb61d6c248f96c77f0da9c8a8c4a0ed43f/proofs/QubesOS__openqa-tests-qubesos__package-versions-check/README.md

</details>

<details><summary>Failing run, job 209510's list</summary>

Job 70 (qemu backend), job result `failed`; from its autoinst-log.txt:

```
[2026-12-17T15:35:17.470983Z] [debug] [pid:3393] ||| starting check_packages_versions tests/check_packages_versions.pm
[2026-12-17T15:35:17.484546Z] [debug] [pid:3393] <<< testapi::record_info(title="versions", output="core-admin-client (python3-qubesadmin, qubes-core-admin-client):\n  4.3.35: debian-13-xfce, whonix-gateway-18, whonix-workstation-18\n  4.3.36: Dom0, fedora-44-xfce\n", result="fail")
[2026-12-17T15:35:17.485076Z] [info] [pid:3393] ::: basetest::_handle_test_exception: # Test died: some components have different versions in different qubes at /var/lib/openqa/share/tests/qubesos-branch/tests/check_packages_versions.pm line 60.
```

</details>

<details><summary>Passing run, job 204519's list</summary>

Job 71 (qemu backend), job result `passed`; from its autoinst-log.txt:

```
[2026-12-17T15:35:17.460349Z] [debug] [pid:3377] ||| starting check_packages_versions tests/check_packages_versions.pm
[2026-12-17T15:35:17.473822Z] [debug] [pid:3377] ||| finished check_packages_versions tests (runtime: 0 s)
```

</details>

Written with AI assistance: Claude Opus 5.5 wrote the check and this text and ran the tests, and GPT 6.3 Astra reviewed the plan, the patch and the text.
