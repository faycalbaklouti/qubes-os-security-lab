# qubes-core-admin-addon-whonix: fixes for the K3 review regressions

- Repository: `/srv/qubes-lab/repos/qubes-core-admin-addon-whonix`, branch `fix/security-hardening`, base upstream `origin/main` = cc2b368 (version 4.4.0).
- Review: `/srv/qubes-lab/runs/2026-11-30-hostile2/review/k3-fable.md` (XSW-04 / DOM0-BOM-01, Whonix patch). The three known defects map to the rows below: (1) pylint is row 1, (2) the VPN chain is row 2, (3) the untested template-switch hunk is rows 3-5. Row 4 also fixes the review's T5b finding: a 17 -> 18 upgrade silently moved the NetVM to sys-whonix.
- The old series 3bde673, 6bd9d87, b013353, 446c543 was rebuilt from `origin/main` as 4 commits (one per behaviour, same subjects, now with bodies). Each fix sits in the commit that introduced the defect, so every commit passes pylint and its own tests.

| Change | Test | Before | After | Log file |
|---|---|---|---|---|
| 1. The upstream pylint job passes again. `test-packages/qubes/exc.py` is a stub for the new `import qubes.exc`, and 8 long lines are wrapped (af9bb85, 003a0ae, c988068). | `PYTHONPATH=test-packages python3 -m pylint qubeswhonix` (the `.gitlab-ci.yml` job, pylint 4.1.5) | 446c543: exit 18, 8.38/10 (E0401, E0611, E1101, 8 x C0301) | c988068: exit 0, 10.00/10. Each of the 4 commits scores 10.00/10, the same as origin/main. | `logs/02-pylint-before-446c543.log`, `logs/03-pylint-after-c988068.log`, `logs/04-pylint-each-new-commit.log`, `logs/01-pylint-origin-main-cc2b368.log` |
| 2. A Whonix-Workstation behind a VPN qube that uses sys-whonix can start and can be given that NetVM. `on_ws_netvm_check` follows the NetVM chain and accepts it when any hop is a Whonix-Gateway. A chain with no Gateway is still refused (af9bb85). | `test_w2_allows_netvm_chain_through_whonix_gateway` (new) | 446c543: FAILED, `QubesValueError: Whonix-Workstation NetVM must be a Whonix-Gateway ...` | PASSED (af9bb85 and later) | `logs/11-tests-before-446c543-with-final-tests.log`, `logs/13-tests-after-c988068.log` |
| 3. The template-switch hunk is now tested. Switching a Fedora qube to whonix-workstation-18 sets sys-whonix and the Whonix DispVM. Switching one to whonix-gateway-18 drops a non-Whonix DispVM (8a6dfac). | `test_w8_template_switch_to_whonix_sets_whonix_netvm_and_dispvm` (new) | origin/main cc2b368 and af9bb85 (the commit before the hunk): FAILED, the NetVM stays sys-firewall | PASSED (8a6dfac and later) | `logs/12-tests-origin-main-cc2b368-with-final-tests.log`, `logs/16-tests-af9bb85-with-final-tests.log`, `logs/13-tests-after-c988068.log` |
| 4. A switch between two Whonix templates (17 -> 18) keeps the NetVM (for example the VPN qube) and the DispVM that the user chose. Only a switch that makes a qube Whonix applies the Whonix defaults (`became_whonix`, 8a6dfac). | `test_w9_whonix_template_upgrade_keeps_chosen_netvm_and_dispvm` (new) | 446c543: FAILED, the NetVM silently changed from sys-vpn to `'sys-whonix'` | PASSED. It also passes on origin/main, which never changed the NetVM on a template switch. | `logs/11-tests-before-446c543-with-final-tests.log`, `logs/13-tests-after-c988068.log` |
| 5. When the qube is running during a template switch, the NetVM and DispVM change only when core-admin applies the deferred template at shutdown (`property-reset:active_template`), not while the old template still runs. The guard is simplified to `vm.is_running()` (003a0ae). | `test_w10_running_qube_template_switch_applied_at_shutdown` (new) | 8a6dfac (the commit before the guard): FAILED, the NetVM switched to `'sys-whonix'` while the qube was still running. origin/main: FAILED, the change is never applied. | PASSED (003a0ae and later) | `logs/16-tests-8a6dfac-with-final-tests.log`, `logs/12-tests-origin-main-cc2b368-with-final-tests.log`, `logs/13-tests-after-c988068.log` |

The full matrix of the final test module against origin/main, the old tip, and every new commit is in `logs/20-test-matrix.txt`. Each commit's own tests: af9bb85 5 passed, 8a6dfac 7 passed, 003a0ae 9 passed, c988068 10 passed (`logs/15-tests-*-own-tests.log`, `logs/13-tests-after-c988068.log`).

## Tests failing only on the branch

None.

- Upstream origin/main ships no test module, and its CI runs only pylint. The branch module `tests/test_whonix_hardening.py` was run against the origin/main code: 9 failed, 1 passed. The failures are the hardening behaviours that upstream lacks (`logs/12-tests-origin-main-cc2b368-with-final-tests.log`).
- The same module on the final branch c988068: 10 passed (`logs/13-tests-after-c988068.log`).
- The 6 tests of the old tip 446c543, unchanged, on c988068: 6 passed (`logs/14-tests-after-c988068-with-old-446c543-tests.log`). The test module only gained lines; no existing line was removed or changed.
- pylint: origin/main 10.00/10 and c988068 10.00/10, with no messages on either.

## git am proof

`git am exit=0`: on a fresh worktree at origin/main cc2b368, all 4 patches of `qubes-core-admin-addon-whonix.patch` (sha256 18074b28dd6989891a4a81be3a71fa6b10ba7e7207d8d68cbcd7cbb4159d1d93) applied. The resulting tree is identical to `fix/security-hardening` c988068, and the secret-pattern scan found no matches (`logs/30-git-am-proof.log`).

## Final commit list (`git log --oneline origin/main..fix/security-hardening`)

```
c988068 security(whonix-addon): fix Whonix+Kicksecure mutual bail-out so anon-vm/anon-gateway tags are always applied and revoked cleanly
003a0ae fix(whonix-addon): avoid KeyError on unmarked default_dispvm and defer netvm switch while AppVM is running
8a6dfac security(whonix-addon): enforce Whonix netvm/dispvm when switching an existing qube template to whonix-ws
af9bb85 fix(whonix): enforce Whonix-Gateway NetVM, restrict DispVM policy, fix tags and inherited whonix-default-gw
```

## How this was run

- Lab host only. Tests ran with `/srv/qubes-lab/.venv/bin/python` (Python 3.12.3, pytest 9.2.0) in detached scratch worktrees under `scratch/`, which were removed afterwards.
- Imports come from `git archive` copies of qubes-core-admin origin/main afb1946 and qubes-core-qrexec origin/main 662cbf0 (`scratch/deps/`). The lab checkouts of those repos sit on their own fix branches and were not modified.
- pylint 4.1.5 (astroid 4.3.4) ran in the private venv `scratch/lintvenv`. 4.1.5 is what `pip install pylint` in the CI job installs today. `qubeswhonix/__init__.py` was formatted with Black 26.10.1 `-l 80`, under which the upstream file is already clean.
- Scripts: `scripts/build_series.py` (rebuilds the series), `scripts/evidence.sh` (re-creates the worktrees and writes the logs), `scripts/run-tests.sh`, `scripts/run-pylint.sh`, `scripts/test_matrix.py`.

## Not covered

- The review also notes that the patch does not apply to the installed tag v4.3.7. This deliverable targets upstream main; a 4.3.7 backport is separate work.
- Review new issue 4 (c988068 removes hand-added `sdwdate-gui-server`/`anon-gateway` tags from Kicksecure qubes) was not in the defect list and is unchanged.
- All tests use fake qubes. Nothing was run on the live Qubes VM.

IMPROVE_COMPLETE
