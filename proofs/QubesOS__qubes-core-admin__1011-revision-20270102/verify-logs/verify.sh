#!/bin/bash
set -u
B=/srv/bundles-20270102/pr1011-ben-r3
R=$B/qubes-core-admin
L=$B/verify-logs
QR=$(readlink -f "$B/qubes-core-qrexec")
C1=923082c07ede59f9fa87cccbedf19531433a6d89
BASE=8e45f31d198d5e70a991e77ab38395ea60424ada
export GIT_MASTER=1
PYTEST="PYTHONPATH=test-packages:../qubes-core-qrexec pytest"
EGG="python3 setup.py egg_info --egg-base test-packages"

step() {
    local name=$1 dir=$2 cmd=$3
    {
        echo "\$ $cmd"
        (cd "$dir" && eval "$cmd")
        echo "[exit status: $?]"
    } > "$L/$name.log" 2>&1
}

mkwt() {
    local d=/tmp/pr1011-verify-$1
    mkdir -p "$d"
    ln -s "$QR" "$d/qubes-core-qrexec"
    git -C "$R" worktree add --detach "$d/qubes-core-admin" "$2" \
        > "$L/worktree-$1.log" 2>&1
    step "egg-$1" "$d/qubes-core-admin" "$EGG"
}

step head-190 "$R" \
    "$PYTEST qubes/tests/vm/mix/net.py -k test_190_start_with_ip_in_use"
step head-full "$R" \
    "$PYTEST qubes/tests/vm/mix/net.py qubes/tests/vm/qubesvm.py"

mkwt c1 "$C1"
W1=/tmp/pr1011-verify-c1/qubes-core-admin
step c1-full "$W1" \
    "$PYTEST qubes/tests/vm/mix/net.py qubes/tests/vm/qubesvm.py"

mkwt base "$BASE"
WB=/tmp/pr1011-verify-base/qubes-core-admin
step base-full "$WB" \
    "$PYTEST qubes/tests/vm/mix/net.py qubes/tests/vm/qubesvm.py"
git -C "$R" show HEAD:qubes/tests/vm/mix/net.py \
    > "$WB/qubes/tests/vm/mix/net.py"
step base-190 "$WB" \
    "$PYTEST qubes/tests/vm/mix/net.py -k test_190_start_with_ip_in_use"
git -C "$WB" checkout -- qubes/tests/vm/mix/net.py

step black "$R" "black -l80 --check --diff qubes/tests/vm/mix/net.py"
step pylint "$R" \
    "PYTHONPATH=test-packages:../qubes-core-qrexec python3 -m pylint qubes/tests/vm/mix/net.py qubes/vm/mix/net.py"
step mypy-head "$R" "mypy --ignore-missing-imports --exclude tests/ qubes"
step mypy-base "$WB" "mypy --ignore-missing-imports --exclude tests/ qubes"
echo done > "$L/DONE"
