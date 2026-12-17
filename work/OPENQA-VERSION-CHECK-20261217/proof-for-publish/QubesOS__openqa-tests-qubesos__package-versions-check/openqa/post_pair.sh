#!/bin/sh
# Scratch: post a replay parent and the version-check child chained after it.
# Usage: post_pair.sh BUILD CASEDIR_OF_CHILD PACKAGES_FILE [CHILD_BACKEND [CHILD_MAX_JOB_TIME]]
set -e
build=$1; child_casedir=$2; packages=$3; child_backend=${4:-null}; child_max_time=${5:-7200}
common="DISTRI=qubesos VERSION=4.3 FLAVOR=update ARCH=x86_64 MACHINE=64bit WORKER_CLASS=qemu_x86_64 BUILD=$build"
openqa-cli api --host http://localhost --apikey 1234567890ABCDEF --apisecret 1234567890ABCDEF -X POST jobs \
    $(for kv in $common; do printf '%s:0=%s ' "${kv%%=*}" "${kv#*=}"; printf '%s:1=%s ' "${kv%%=*}" "${kv#*=}"; done) \
    BACKEND:0=null BACKEND:1="$child_backend" QEMU_NO_KVM:1=1 QEMURAM:1=1024 QEMUCPUS:1=1 MAX_JOB_TIME:1="$child_max_time" \
    TEST:0=system_tests_update CASEDIR:0=/var/lib/openqa/share/tests/replay \
    PRODUCTDIR:0=/var/lib/openqa/share/tests/replay REPLAY_PACKAGES:0="$packages" \
    NEEDLES_DIR:0=/var/lib/openqa/share/tests/replay/needles \
    TEST:1=check_packages_versions CASEDIR:1="$child_casedir" \
    PRODUCTDIR:1="$child_casedir" NEEDLES_DIR:1="$child_casedir/needles" CHECK_PACKAGES_VERSIONS:1=1 \
    _START_AFTER:1=0
