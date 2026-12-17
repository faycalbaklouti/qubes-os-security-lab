#!/bin/bash
# CI jobs on main and on each commit of the branch, one at a time, then the
# unit arms as the CI user.
cd "$(dirname "$0")"
B=$PWD/repo.bundle
./ci_job.sh "$B" 5045a7bb0ea811a5b9f75b17c20086b26b2992ae main-5045a7b
./ci_job.sh "$B" 711a7dff9563c57e3070427954bb690652790bc0 c1-test-711a7df
./ci_job.sh "$B" 456f758db28a17a07702c2fb1bb4819f94678171 c2-fix-456f758
./ci_job.sh "$B" 6ae22af73fd469793a8a04966d50c2991d8ebedb c3-test-6ae22af
./unit_arms.sh "$B" | grep -E '^(===|\$|test_|FAIL:|AssertionError|Ran |OK|FAILED)|Unexpected call|!= '
echo CI-CHAIN-DONE
