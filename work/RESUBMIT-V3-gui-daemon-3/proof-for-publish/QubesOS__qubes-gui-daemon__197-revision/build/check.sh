#!/bin/bash
# check.sh: run inside localhost/rv3gd3-f41 with /w = this build dir.
# Builds each tree (trees/<tag>.tar, exported with git archive) at the same path (/w/src) so outputs can be compared,
# runs CI's black command and the guide's Python tests, and records
# checksums of the built qubes-guid and of shmoverride.so's code sections.
set -uo pipefail
rpm -q python3-lxml python3-docutils python3-jinja2 python3-pyyaml >/dev/null 2>&1 ||
    dnf -y -q install python3-lxml python3-docutils python3-jinja2 python3-pyyaml python3-libvirt >/dev/null 2>&1
cat /w/trees/core-admin.id
for tag in "$@"; do
    rm -rf /w/src && mkdir /w/src
    tar -x -C /w/src -f "/w/trees/$tag.tar"
    cd /w/src
    echo "== $tag $(cat "/w/trees/$tag.id")"
    if make all BACKEND_VMM=xen >"/w/logs/make-$tag.log" 2>&1; then
        echo "make all BACKEND_VMM=xen: OK, $(grep -c -- '-Werror' "/w/logs/make-$tag.log") compiler calls with -Werror, $(grep -ci 'warning:' "/w/logs/make-$tag.log") warnings"
    else
        tail -20 "/w/logs/make-$tag.log"; echo "make all BACKEND_VMM=xen: FAIL"
    fi
    if black -l80 -v --diff --color --check --extend-exclude artifacts/ qubesguidaemon >"/w/logs/black-$tag.log" 2>&1; then
        echo "black: OK, $(tail -1 "/w/logs/black-$tag.log")"
    else
        tail -5 "/w/logs/black-$tag.log"; echo "black: FAIL"
    fi
    PYTHONPATH=/w/qubes-core-admin:. python3 -m unittest discover -s qubesguidaemon/tests >"/w/logs/unittest-$tag.log" 2>&1
    echo "python unit tests: exit $?, $(grep -E '^(Ran|OK|FAILED)' "/w/logs/unittest-$tag.log" | tr '\n' ' ')"
    echo "sha256 qubes-guid $(sha256sum gui-daemon/qubes-guid | cut -c1-16)"
    for s in .text .rodata .data; do
        objcopy -O binary --only-section=$s shmoverride/shmoverride.so /tmp/sec
        echo "sha256 shmoverride.so $s $(sha256sum /tmp/sec | cut -c1-16)"
    done
    cd /w
done
