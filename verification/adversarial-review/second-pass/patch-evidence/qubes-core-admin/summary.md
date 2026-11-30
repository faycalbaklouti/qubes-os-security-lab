# qubes-core-admin: rebase, paranoid-restore fix, network-feature fix, lint clean-up

Repository `/srv/qubes-lab/repos/qubes-core-admin`, branch `fix/security-hardening`.
It now sits on upstream `origin/main` afb1946 (before: 525f223). New tip: **2c6e671**.

Old tips:
- 8a21666: before the rebase
- af756f0: rebased, before the restore and network fixes
- ed305ab: before the pylint/black clean-up

| Change | Test | Before | After | Log file |
|---|---|---|---|---|
| Rebased the series onto origin/main afb1946 (5 new upstream commits: ece22f4, e2a9e44, 15566c8, 8bc3f0e, afb1946). No conflicts. | The series' 10 hardening tests (`qubes/tests/test_security_hardening.py`, `qubes/tests/test_cross_software_hardening.py`) | PASS: 10 passed at 8a21666 (old base) | PASS: 10 passed at af756f0 (rebased) | `logs/00-rebase.log`, `logs/01-hardening-tests-pre-rebase-8a21666.log`, `logs/02-hardening-tests-post-rebase-af756f0.log` |
| The paranoid-restore helper qube can no longer set or remove `backup-restore-*` tags: `backup-restore-` is added to `PROTECTED_TAG_PREFIXES` in `qubes/ext/admin.py`, so only dom0 can change these tags (qubesd check). | `qubes/tests/ext_admin.py` `TC_50_Admin::test_002_backup_restore_tags_permission`; `qubes/tests/api_admin.py` `TC_00_VMs::test_563_tag_set_backup_restore_by_helper` | FAIL (exit 1): 8 subtests fail with "PermissionDenied not raised" (a non-dom0 caller sets/removes each of the 3 tags; the helper sets backup-restore-mgmt and backup-restore-storage on a qube it created) | PASS (exit 0) at 2c6e671: 2 passed. Also shows that dom0 can still set and remove the tags, and that a qube created by the helper still gets backup-restore-in-progress through `tag-created-vm-with` | `logs/10-backup-restore-tags-BEFORE.log`, `logs/11-backup-restore-tags-AFTER.log` |
| `qubes-rpc-policy/85-admin-backup-restore.policy` is back to upstream: the 15 deny rules are dropped and the file is identical to origin/main. | Scratch qrexec policy evaluation (not committed; `logs/12-policy_eval.py`) of calls the restore helper makes on a qube it just created | FAIL: the deny-list policy refuses 9 calls that legitimate restores need (property.Set virt_mode, kernel, provides_network, autostart; feature.Set whonix-gw, whonix-ws, internal, net.fake-ip; tag.Set anon-gateway) | PASS at 2c6e671: all are allowed again; the `backup-restore-*` tags are refused by qubesd instead (row above) | `logs/12-restore-policy-eval-before-after.log` |
| Removing the `net.fake-ip` or `ipv6` feature now announces the change (property-reset of visible_ip and visible_gateway, or visible_ip6 and visible_gateway6), the same as setting it does | `qubes/tests/vm/mix/net.py` `TC_00_NetVMMixin::test_153_fake_ip_feature_reset`, `::test_162_ip6_feature_reset` | FAIL (exit 1): "Expected 'mock' to have been called once. Called 0 times." after `del features[...]` | PASS (exit 0) at 2c6e671 | `logs/20-net-feature-handlers-BEFORE.log`, `logs/21-net-feature-handlers-AFTER.log` |
| A numeric `net.fake-netmask` is limited to upstream's 0-24 again (the series had silently widened the limit to 32) | `qubes/tests/vm/mix/net.py` `::test_152_fake_ip_features` (it also carries the old XSW-02 validation checks) | FAIL: "QubesValueError not raised" for the value `25` | PASS at 2c6e671 | `logs/20-net-feature-handlers-BEFORE.log`, `logs/21-net-feature-handlers-AFTER.log` |
| Fixed the 24 pylint findings in the commits that introduced them (22 in the first commit, now edf402d; 2 in the preload commit, now 07eea15), with no pylint disable comments. Long lines are wrapped; `import qubes.vm.remotevm` moved above `_TAG_ALLOWED` in `qubes/ext/relay.py`; `BlockDevice._resolve_device_id` is renamed to the public `resolve_device_id` (same body), so the parent device is reached through a public method; `DispVM.is_preload_outdated` goes from 8 to 6 return statements (the firewall and tags checks share one return, and the last two returns are merged). | pylint 4.1.5 with the repo's `.pylintrc` (as in upstream's checks:pylint job) on the 18 Python files the series touches: origin/main vs the tip, and each commit of the series | FAIL: 24 new findings at ed305ab (pylint exit code 28) | PASS: 0 findings at 2c6e671 and at each of the 4 commits (origin/main: also 0), so 0 new findings | `logs/41-pylint-branch-ed305ab.log` (before), `logs/40-pylint-origin-main-afb1946.log`, `logs/41-pylint-branch-2c6e671.log`, `logs/42-pylint-new-findings-on-branch.txt`, `logs/61-lint-per-commit.log` |
| Formatted the series' hunks with black, because upstream CI checks black: its lint job runs `black -l80 -v --diff --color --check --extend-exclude artifacts/ qubes` with Fedora's python3-black 26.5.1, the version used here. | That black command on the whole `qubes` directory | FAIL: black exit 1 at ed305ab, 10 of the series' files would be reformatted | PASS: black exit 0 at 2c6e671 (135 files unchanged) and at each commit; origin/main also passes | `logs/43a-black-ci-check-ed305ab-before.log`, `logs/43-black-ci-check.log`, `logs/61-lint-per-commit.log` |
| No behaviour change from the two rows above | Scratch check (not committed; `logs/60-equiv.py`): AST comparison of the old (ed305ab) and new files, and a differential test of the old and new `is_preload_outdated` | n/a | PASS. The 7 formatting-only files have identical ASTs. `relay.py` only moves the assignment, which does not use the moved import. `block.py` is identical apart from the rename and its docstring. `get_preload_max` is identical. `is_preload_outdated` gives identical results and identical call sequences in all 4,608 input combinations, which reach every possible outcome. | `logs/60-behaviour-equivalence.log` |

For rows 2, 4 and 5, "Before" is af756f0 (the rebased series before these fixes) with the new test files copied in, and "After" is the final tip 2c6e671.

## Tests failing only on the branch

None.

The 14 existing test modules for the touched files (ext_admin, api_admin, api_misc, vm/mix/net, vm/dispvm, vm/mix/dvmtemplate, vm/qubesvm, init, devices_block, qmemman, backup, ext_audio, ext_gui, app) were run on origin/main afb1946 and on 2c6e671, each module in its own process. The branch run also included the series' own two test files.

- origin/main: 624 passed, 41 failed, 17 skipped.
- Branch: 637 passed, 41 failed, 17 skipped. The 13 extra tests are the series' new tests, and all 13 pass (`logs/35-new-tests-tip.log`).
- The same 41 tests fail on both trees, for environment reasons:
  - 33 api_admin device tests (the `testclass` test device class is missing in this environment)
  - `test_notes_set` (`libqubes-pure.so.0` is not installed)
  - 7 `app.py TC_90_Qubes::test_2xx_remove_*` tests

See `logs/34-per-module-isolated-compare.txt` and `logs/33-per-module-isolated/`. A single-process run of the same modules also shows 0 tests failing only on the branch (`logs/32-failing-only-on-branch.txt`; 608 passed and 57 failed on origin/main, 621 passed and 57 failed on the branch).

## git am proof

`GIT_MASTER=1 git -C scratch/am-check am qubes-core-admin.patch`, run on a fresh worktree at origin/main afb1946, applied all 4 patches with **git am exit code: 0**. The resulting tree (d705093e5d30) is identical to the tree of `fix/security-hardening`. The secret scan of the patch is clean (`logs/50-git-am-proof.log`). Patch: `qubes-core-admin.patch` (sha256 d3223fc6cd3d...).

## Final commit list (`git log --oneline origin/main..fix/security-hardening`)

```
2c6e671 ext/admin: let only dom0 change backup-restore-* tags
3c56641 net: make the net.fake-* and ipv6 feature handlers run
07eea15 dispvm: discard preloaded disposables with outdated firewall or tags
edf402d security: harden qmemman, vm tags, property sanitize, block parent, backup PTY, ConnectTCP (M1-M4, L1-L3)
```

## Notes

- **Where each change lives.** The old commit 8a21666 bundled three behaviours. It is now three commits: 07eea15 (preload), 3c56641 (net) and 2c6e671 (tags). edf402d is the rebased 5995681 with only the lint and black fixes; it still bundles seven hardening changes and could be split as a follow-up. Commit messages are unchanged.
- **Tests moved or removed.** The branch's XSW-01 test only searched the policy file text for the deny rules, which are gone, so it was removed; the behaviour is now tested at the qubesd level (row 2). The XSW-02 checks moved into `qubes/tests/vm/mix/net.py`, which upstream's test runner loads. `qubes/tests/test_cross_software_hardening.py` now holds only the XSW-06 test. The series' two test files are not listed in `qubes/tests/__init__.py` `load_tests`, so upstream's `./run-tests` does not run them (follow-up).
- **Why default paranoid restores keep working.** Every `backup-restore-*` tag change by `qvm-backup-restore --paranoid-mode` comes from dom0: the helper tag, `register_backup_source`, `clear_old_tags` and `finalize_tags`. qubesd adds backup-restore-in-progress to new qubes itself (`tag-created-vm-with`), not through the Admin API. The helper has no tag.Remove rule in the policy. When the in-DispVM restore is refused a tag, it logs the error and continues (`qubesadmin/backup/restore.py`, client origin/main 5b0fa85).
- **Limitation.** A paranoid restore started from a non-dom0 admin qube (not a default setup) can no longer tag its helper.
- **Not covered here.** `net.fake-*` values that are already in `qubes.xml` are not re-validated when it is loaded.
- **Lab note.** The api_admin tests use fixed `/tmp/qubes-test-dir` and `/tmp/qubes-test.xml` paths, so two runs at the same time corrupt each other. All test runs here are sequential.

IMPROVE_COMPLETE
