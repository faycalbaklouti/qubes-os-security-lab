#!/bin/bash
# Judge check: does "dnf install gh" fail with the repo files shipped by unman/shaker, and work with the kit files?
mode=$1
cp /k/$mode/gh-cli.repo /etc/yum.repos.d/gh-cli.repo
cp /k/$mode/gh.asc /etc/pki/rpm-gpg/gh.asc
rpm --import /etc/pki/rpm-gpg/gh.asc 2>&1 | head -3
timeout 240 dnf -y --setopt=install_weak_deps=False install gh 2>&1 | tail -12
echo "MODE=$mode dnf_rc=${PIPESTATUS[0]} gh=$(command -v gh || echo not-installed)"
