#!/bin/bash
# an earlier audit lane read-only inventory of a Qubes OS dom0. Writes into $OUT (default /root/test/inv).
# Only queries: rpm, dnf5 (cache-only), /proc, ps. Changes nothing outside $OUT.
set -u
OUT=${OUT:-/root/test/inv}
mkdir -p "$OUT"
cd "$OUT" || exit 1
{
  echo "date_utc=$(date -u +%FT%TZ)"
  echo "hostname=$(hostname)"
  echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"
  echo "ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"
  echo "kernel=$(uname -r)"
  echo "fedora_release=$(cat /etc/fedora-release 2>/dev/null)"
  echo "qubes_release=$(cat /etc/qubes-release 2>/dev/null)"
  echo "xen=$(xl info 2>/dev/null | awk -F: '/xen_version/{gsub(/ /,"",$2);print $2}')"
  echo "rpm_count=$(rpm -qa | wc -l)"
} > facts.txt
rpm -qa --qf '%{NAME}\t%{EPOCHNUM}\t%{VERSION}\t%{RELEASE}\t%{ARCH}\t%{VENDOR}\t%{PACKAGER}\t%{BUILDTIME}\t%{BUILDHOST}\t%{INSTALLTIME}\t%{SOURCERPM}\t%{RSAHEADER:pgpsig}\t%{SHA256HEADER}\n' | LC_ALL=C sort > rpm-qa.tsv
sha256sum rpm-qa.tsv > rpm-qa.tsv.sha256
(dnf5 repoquery --installed -C --queryformat '%{name}\t%{evr}\t%{arch}\t%{from_repo}\n' 2>dnf-err.txt || dnf repoquery --installed -C --queryformat '%{name}\t%{evr}\t%{arch}\t%{from_repo}\n' 2>>dnf-err.txt) | LC_ALL=C sort > from-repo.tsv
ls /etc/yum.repos.d/ > repos-files.txt 2>&1
grep -H -E '^\[|^(baseurl|metalink|mirrorlist|enabled|gpgcheck|gpgkey)=' /etc/yum.repos.d/*.repo /etc/yum.real.repos.d/*.repo 2>/dev/null > repos.txt
ls -la /etc/pki/rpm-gpg/ > rpm-gpg.txt 2>&1
rpm -qa gpg-pubkey --qf '%{NAME}-%{VERSION}-%{RELEASE}\t%{SUMMARY}\n' > gpg-pubkeys.txt
ps -eo pid,ppid,user,comm,args --sort=pid > ps.txt
xl list > xl-list.txt 2>&1
: > maps.tsv
for p in /proc/[0-9]*; do
  pid=${p#/proc/}
  comm=$(cat "$p/comm" 2>/dev/null) || continue
  exe=$(readlink "$p/exe" 2>/dev/null)
  awk -v pid="$pid" -v comm="$comm" -v exe="$exe" '$6 ~ /^\// {print pid "\t" comm "\t" exe "\t" $6}' "$p/maps" 2>/dev/null | sort -u >> maps.tsv
done
cut -f4 maps.tsv | sort -u > mapped-files.txt
while read -r f; do printf '%s\t%s\n' "$f" "$(rpm -qf --qf '%{NAME}' "$f" 2>/dev/null | head -1)"; done < mapped-files.txt > mapped-files-pkg.tsv
sha256sum facts.txt rpm-qa.tsv from-repo.tsv maps.tsv mapped-files-pkg.tsv ps.txt > SHA256SUMS
echo done
