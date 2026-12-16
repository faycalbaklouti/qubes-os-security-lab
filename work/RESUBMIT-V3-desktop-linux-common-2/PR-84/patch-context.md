Patch round for the revision of QubesOS/qubes-desktop-linux-common#84 (two commits: fix, then test).
Repository CI job (pylint qubesappmenus + coverage run -m unittest -v qubesappmenus.tests, qubesos-ci image, Python 3.15.2), per arm:
main 992d022c: 22 tests OK, pylint 10.00/10
commit 1 (fix only): 22 tests OK, pylint 10.00/10
commit 2 (final): 23 tests OK, pylint 10.00/10
main code + new test: FAILED (failures=1) test_010_appicons_create_skips_paths (other qube's icon bytes changed)
final with the fix reverted: FAILED (failures=1), same assertion
final with a basename() variant of the filter: FAILED (failures=1), Lists differ: ['evince.png', 'xterm.png'] != ['evince.png']
style-check --kind shape: 0 failures, 0 warnings; commit-msg: 0/0 each.
Plan round 1 answers: /srv/lanes/council/RESUBMIT-V3-desktop-linux-common-2-PR-84/round-1/RESPONSES.md
