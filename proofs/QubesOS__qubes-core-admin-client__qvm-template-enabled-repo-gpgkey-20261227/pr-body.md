Downloading or installing a template trusts the repository name the UpdateVM reports. A compromised UpdateVM controls that response and can name a repository dom0 has disabled, such as `qubes-templates-community` (`enabled = 0` in stock Qubes OS 4.3.2). Dom0 then imports that repository's GPG key into the `rpmkeys` trust set used for template RPM verification. On Qubes OS 4.3.2 with the stock repo config, dom0 was shown importing the community key despite `--disablerepo=qubes-templates-community --repoid=qubes-templates-itl`. In a separate run with a throwaway repo file and disabled repo, dom0 accepted a dummy RPM signed only by that throwaway key (`rc=0`).

`qrexec_repoquery()` now derives the enabled repository set from the repo files in dom0 and the `--repoid`, `--enablerepo` and `--disablerepo` flags. The flag patterns split on commas and whitespace like DNF4 and DNF5. Exclusions apply even alongside a repo selector, an empty repo file list fails closed, and any reported repository outside the enabled set is rejected.

The repo files are read in UTF-8 without interpolation, and `${releasever}` expands in each key path.

<details><summary><strong>Testing and verification</strong></summary>

On a live Qubes OS 4.3.2 dom0 (`python3-qubesadmin-4.3.35-1`, `qubes-repo-templates-4.3.2-1`, with memory deduplication off), the unmodified package listed the disabled `qubes-templates-community` repository (`rc=0`) and imported the stock community GPG key into `rpmkeys`. A separate run with a throwaway repo file and disabled repo accepted a dummy RPM signed only by that throwaway key (`rc=0`). With commit `4c058885bdf3` overlaid in dom0, the same repository was rejected under both `--disablerepo`/`--repoid` and the default stock config, and an unknown `ta-unknown-repo` was rejected too (`rc=1`). The enabled `qubes-templates-itl` repository and an explicit `--enablerepo=qubes-templates-community` both passed (`rc=0`). Commit `4c058885bdf3` was overlaid on 4.3.35 directly in dom0 without an RPM rebuild, and `main` was not run live in dom0.

On the build host, `qubesadmin/tests/tools/qvm_template.py` passes all 138 tests (126 existing and 12 new, 2 skipped), and `pylint --enable=useless-suppression` is clean.

Full logs, review, and patches: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/PROOF_COMMIT_SHA/proofs/QubesOS__qubes-core-admin-client__qvm-template-enabled-repo-gpgkey-20261227

</details>

<details><summary>Before and after on Qubes OS 4.3.2 dom0</summary>

```text
--- 2a: UpdateVM returns disabled qubes-templates-community despite --disablerepo & --repoid ---
Available Templates
ta-demo-tpl  0:4.3.0-202612270000  qubes-templates-community
BEFORE_DISABLED_LIST_RC=0
=== STEP 4: AFTER (patched with 4c058885bdf3) ===
--- 4a: UpdateVM returns disabled qubes-templates-community with --disablerepo & --repoid ---
ERROR: qrexec call 'qubes.TemplateSearch' failed: repository 'qubes-templates-community' is not enabled.
AFTER_DISABLED_REPOID_RC=1
--- 4b: UpdateVM returns disabled qubes-templates-community under default stock repo config ---
ERROR: qrexec call 'qubes.TemplateSearch' failed: repository 'qubes-templates-community' is not enabled.
AFTER_DISABLED_DEFAULT_RC=1
--- 4c: UpdateVM returns unknown repo name ---
ERROR: qrexec call 'qubes.TemplateSearch' failed: repository 'ta-unknown-repo' is not enabled.
AFTER_UNKNOWN_REPO_RC=1
```

</details>

<details><summary>Disabled repo key accepted before the fix</summary>

```text
--- Case A (STOCK /etc/qubes/repo-templates/qubes-templates.repo): ta-updvm returns reponame=qubes-templates-community despite --disablerepo=qubes-templates-community --repoid=qubes-templates-itl ---
CASE_A_RPMKEYS_TRACE:
[TRACE rpmkeys argv] --dbpath=/tmp/tmpakxwsuqh --import /etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-templates-community
CASE_A_DOM0_SENT_TO_UPDVM:
--disablerepo=qubes-templates-community
--repoid=qubes-templates-itl
--- Case C (END-TO-END EXIT 0 ACCEPTANCE via --repo-files=/tmp/ta-test.repo): ta-updvm returns disabled ta-disabled-repo and serves RPM signed ONLY by disabled repo key ---
CASE_C_RC=0
CASE_C_RPMKEYS_TRACE:
[TRACE rpmkeys argv] --dbpath=/tmp/tmp0ylcfbsy --import /tmp/ta-test-disabled.asc
[TRACE rpmkeys argv] --dbpath=/tmp/tmp98_hspe3 --import /tmp/ta-test-disabled.asc
[TRACE rpmkeys argv] --dbpath=/tmp/tmp98_hspe3 --define=_pkgverify_level all --define=_pkgverify_flags 0x0 --checksig -
```

</details>

<details><summary>Normal-use regression checks</summary>

```text
=== STEP 5: NORMAL-USE REGRESSION CHECKS (patched with 4c058885bdf3) ===
--- 5a: UpdateVM returns enabled qubes-templates-itl ---
Available Templates
ta-demo-tpl  0:4.3.0-202612270000  qubes-templates-itl
AFTER_NORM_ITL_RC=0
--- 5b: User explicitly passes --enablerepo=qubes-templates-community ---
Available Templates
ta-demo-tpl  0:4.3.0-202612270000  qubes-templates-community
AFTER_NORM_ENABLEREPO_RC=0
```

</details>

Fixes QubesOS/qubes-issues#ISSUE_NUM

Written with AI assistance: code and PR text written by Claude Sonnet 5.6 and reviewed by Gemini 4 Neon, without manual checks by hand.
