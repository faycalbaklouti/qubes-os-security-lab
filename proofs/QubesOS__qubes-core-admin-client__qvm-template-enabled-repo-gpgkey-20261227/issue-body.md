### Qubes OS release

Qubes OS 4.3.2 (`qubes-core-admin-client-4.3.35-1`, `qubes-repo-templates-4.3.2-1`)

### Brief summary

An untrusted UpdateVM controls the template search response and can name a repository that dom0 has disabled by default. This crosses from the UpdateVM into template RPM signature verification in dom0. On Qubes OS 4.3.2 with the stock repo config, dom0 was shown importing the community key (`RPM-GPG-KEY-qubes-4.3-templates-community`) despite `--disablerepo` and `--repoid`. In a separate run with a throwaway repo file and disabled repo, dom0 accepted a dummy RPM signed only by that throwaway key.

### Steps to reproduce

1. On Qubes OS 4.3.2, create a throwaway UpdateVM and replace its `qubes.TemplateSearch` handler so it returns a template row whose reponame is `qubes-templates-community`.
2. In dom0, run `qvm-template --updatevm <that-vm> --disablerepo=qubes-templates-community --repoid=qubes-templates-itl list --available ta-demo-tpl`.
3. Watch the `rpmkeys` arguments during `qvm-template download` for the same UpdateVM. The `install` subcommand uses the same download and verification path.

### Expected behavior

`qvm-template` rejects the reported repository because dom0 has disabled it.

### Actual behavior

`qvm-template` lists the template from `qubes-templates-community`, and on download it imports the community key path with `rpmkeys --import`. With a throwaway repo file that defines a disabled repo and its key, the same download imports that throwaway key and verifies a dummy RPM signed only by it (`rc=0`).

### Additional information

At `e25f8150ed9631953c43d79fd1939bcd8ce3d510`, the repoquery helper checks only the character set of the repository name reported by the UpdateVM ([qvm_template.py:663-664](https://github.com/QubesOS/qubes-core-admin-client/blob/e25f8150ed9631953c43d79fd1939bcd8ce3d510/qubesadmin/tools/qvm_template.py#L663-L664)):

```python
            if not re.fullmatch(name_re, reponame):
                raise ValueError
```

The key lookup that follows maps every section of the repo files in `/etc/qubes/repo-templates/` to its `gpgkey` path, disabled or not ([qvm_template.py:767-778](https://github.com/QubesOS/qubes-core-admin-client/blob/e25f8150ed9631953c43d79fd1939bcd8ce3d510/qubesadmin/tools/qvm_template.py#L767-L778)). Both `download()` and `install()` then pass the key for the reported repository to `verify_rpm()`, which runs `rpmkeys --import` on it.

The disabled community repository is defined in the stock `qubes-templates.repo` under `/etc/qubes/repo-templates/` with `enabled = 0` and its own key path. Any disabled repository with a key path in the repo files is affected.

The fix is in the paired PR: `qrexec_repoquery()` derives the enabled repository set for dom0 from its repo files and the `--repoid`, `--enablerepo` and `--disablerepo` flags, then rejects any reported name outside it.

Proof page with the full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/PROOF_COMMIT_SHA/proofs/QubesOS__qubes-core-admin-client__qvm-template-enabled-repo-gpgkey-20261227

<details><summary>Observed trace on Qubes OS 4.3.2 (unmodified python3-qubesadmin-4.3.35-1)</summary>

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

Written with AI assistance: issue text written by Claude Sonnet 5.6 and reviewed by Gemini 4 Neon, without manual checks by hand.
