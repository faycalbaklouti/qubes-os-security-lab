Shape round on the exact tree that ships: QubesOS/qubes-desktop-linux-common#84 revision.
Branch: main 992d022cd39b + 80a749c796 (fix, tree 87990ce2) + a0447901c0 (test), final tree 6a89d02947ed4920131035ea859f453e59931844.
git diff --shortstat origin/main: 2 files changed, 24 insertions(+), 1 deletion(-) (old PR head: 95 insertions, 1 deletion).
Path-separator check on menu entries: 0 places on base, 1 on head.
CI per arm (qubesos-ci image): main 22 OK; fix 22 OK; final 23 OK; new test on main FAILED; fix reverted FAILED; basename() variant FAILED. pylint 10.00/10 each.
Patch round 2 was clean (answers in round-2/RESPONSES.md).
