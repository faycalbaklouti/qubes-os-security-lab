#!/bin/bash
# forum-guides T7c: install step of T7b again. The first attempt failed while loading the local qubes-dom0-cached repository
# (file:///var/lib/qubes/updates has metadata only during qubes-dom0-update), before any signature question.
set -u
cd /root/completion-20261212/forum-guides/t7
echo "## boot_id $(cat /proc/sys/kernel/random/boot_id) host $(hostname) date $(date -u +%FT%TZ)"
unsigned() { rpm -qa --qf '%{NAME}-%{VERSION}-%{RELEASE}\t%{SIGPGP:pgpsig}\t%{RSAHEADER:pgpsig}\n' | awk -F'\t' '$2=="(none)" && $3=="(none)" {print $1}' | grep -v '^gpg-pubkey' ; }
echo "file pulled from the app qube earlier: $(sha256sum from-qube.rpm)"
echo "rpm verify level: $(rpm -E '%_pkgverify_level'); yum is $(readlink -f /usr/bin/yum)"
echo "+ yum install -y --disablerepo='*' ./from-qube.rpm"
yum install -y --disablerepo='*' ./from-qube.rpm > dnf-install2.log 2>&1; echo "exit $?"
grep -iE 'signature|gpg|key|Installing|Complete|error|warning|Transaction' dnf-install2.log | cut -c1-160 | head -10
echo "marker: $(cat /var/tmp/u30-marker-scriptlet-ran 2>&1)"
rpm -qi u30-marker | grep -E '^(Name|Signature)'
echo "self-check: installed packages without any signature: [$(unsigned | tr '\n' ' ')]"
yum remove -y --disablerepo='*' u30-marker > dnf-remove2.log 2>&1; echo "removed: exit $? ; $(rpm -q u30-marker 2>&1); marker after removal: $(ls /var/tmp/u30-marker-scriptlet-ran 2>&1)"
echo "self-check after removal: [$(unsigned | tr '\n' ' ')]"
echo '## done'
