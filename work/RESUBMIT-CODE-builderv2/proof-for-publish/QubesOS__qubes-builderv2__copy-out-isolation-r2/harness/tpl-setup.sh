#!/bin/sh
# Runs as root in builder-tpl: the builder's own dependency lists plus what CI's pytest job installs.
set -e
dnf -y -q install $(cat /tmp/dependencies-fedora-qubes-executor.txt) $(cat /tmp/dependencies-fedora.txt) \
    python3-pip python3-pytest-cov python3-pytest python3-pytest-mock python3-lxml python3-wheel \
    sequoia-sqv sequoia-sq python3-pycdlib python3-psutil
rpm -q qubes-utils git-core mock python3 python3-pytest
