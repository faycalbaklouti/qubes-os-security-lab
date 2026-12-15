#!/bin/bash
# Runs the CI build job for the three trees, one after the other, at low priority.
#   r43rev    release4.3 + the revision (cherry-picked, clean)
#   mainrev   main + the revision (the PR branch)
#   mainstock main as it is (base arm, and the reverted arm: reverting the commit gives the same tree)
Q=/srv/lanes/RESUBMIT-CODE-qubes-release/qb
cd "$Q" || exit 1
for spec in "r43rev $1" "mainrev $2" "mainstock $3"; do
    set -- $spec
    nice -n 19 bash "$Q/ci-build.sh" "$1" "$2" > "$Q/ci-build-$1.log" 2>&1
    echo "CI-BUILD-EXIT $1 $?" >> "$Q/ci-build-$1.log"
    tail -n 1 "$Q/ci-build-$1.log"
done
echo CI-BUILDS-DONE
