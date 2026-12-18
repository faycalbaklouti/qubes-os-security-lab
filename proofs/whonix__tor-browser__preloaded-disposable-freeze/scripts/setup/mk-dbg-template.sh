#!/bin/bash
set -u
qvm-clone ws-template ws-template-debug
qvm-start ws-template-debug
qvm-run -u root --pass-io --no-gui ws-template-debug 'cat > /root/debrepo.tar' < /root/lab/debrepo.tar
qvm-run -u root -p --no-gui ws-template-debug 'bash -s' <<'INNER'
set -e
mkdir -p /var/local/tbf-debs && tar -C /var/local/tbf-debs -xf /root/debrepo.tar && rm /root/debrepo.tar
echo 'deb [trusted=yes] file:/var/local/tbf-debs ./' > /etc/apt/sources.list.d/tbf-local.list
apt-get -o Dir::Etc::sourcelist=/etc/apt/sources.list.d/tbf-local.list -o Dir::Etc::sourceparts=- -o APT::Get::List-Cleanup=0 update -q 2>&1 | tail -2
DEBIAN_FRONTEND=noninteractive apt-get -o Dir::Etc::sourcelist=/etc/apt/sources.list.d/tbf-local.list -o Dir::Etc::sourceparts=- install -y -q --no-install-recommends gdb strace elfutils xdotool python3-xlib x11-utils psmisc 2>&1 | tail -5
rm /etc/apt/sources.list.d/tbf-local.list
printf '%s\n' '## lab debug copy only: allow root to attach gdb (Whonix sets 3 in 30_security-misc_ptrace-disable.conf)' 'kernel.yama.ptrace_scope=1' > /etc/sysctl.d/99-tbf-debug-ptrace.conf
gdb --version | head -1; strace -V | head -1; eu-stack --version | head -1

INNER
