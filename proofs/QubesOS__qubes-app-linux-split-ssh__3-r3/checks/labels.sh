#!/bin/sh
# Source-level check (not a live test): the default labels the Fedora 44 targeted policy gives each path.
set -e
dnf -y -q install selinux-policy-targeted libselinux-utils >/dev/null 2>&1
. /etc/os-release; echo "$PRETTY_NAME; $(rpm -q selinux-policy-targeted libselinux-utils | tr '\n' ' ')"
for p in /usr/lib/split-ssh/start-agent /usr/bin/split-ssh /usr/bin/cat /usr/sbin/runuser /usr/bin/ssh-add /usr/libexec/split-ssh/start-agent /home/user/.ssh/identities.d/work/id_test.ssh-add-option; do matchpathcon "$p"; done
