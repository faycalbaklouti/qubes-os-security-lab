Shape round on the exact tree that will ship for QubesOS/qubes-core-agent-linux#709.
Base: main 573c5c057134b6966c2d507e671d7f55dfbd5e1b. Branch head 975371f6, tree 2ef9fb6adc65f0f519e533ba7a97f137c43d933f.
Commit 1 (fix): vm-systemd/mount-dirs.sh, last line "under_systemd && systemctl daemon-reload || exit 0" -> "exit 0".
Commit 2 (test): qubesagent/test_mount_dirs.py (new) and its line in rpm_spec/core-agent.spec.in, as every qubesagent test module is listed there (#680).
Owner: mount-dirs.sh (the reload is its own last line). disable_persistent_home/usrlocal in init/functions only touch flag files read by ConditionPathExists= in home.mount and usr-local.mount (since 0a8274b), so nothing else needs a reload. "exit 0" stays: under sysvinit the previous command returns 1 and vm-init.d/qubes-core-early checks the status.
Searched for an existing fixture that runs shell scripts with stubs: qubesagent/test_*.py has none (test_tools.py runs built C binaries with its own tempdir setUp); this test follows that setUp pattern.
Duplication count: "daemon-reload" in vm-systemd/: 1 place on base, 0 on head. systemctl stubs: only in this test.
Checks: ./run-tests and CI shellcheck pass on main and on each commit; new test fails on main, passes with the fix, fails with the fix reverted (test_01 passes in all three: it guards the kept exit 0).
Diff against main: posted head 3 files +87 -1; this branch 3 files +66 -1.
