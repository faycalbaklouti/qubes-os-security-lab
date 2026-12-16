set -u
cat /etc/fedora-release; rpm --version; dnf --version 2>/dev/null | head -1
install -D -m 644 /v/gh-cli.repo /etc/yum.repos.d/gh-cli.repo
install -D -m 644 /v/gh.asc /etc/pki/rpm-gpg/gh.asc
sha256sum /etc/yum.repos.d/gh-cli.repo /etc/pki/rpm-gpg/gh.asc
grep gpgkey /etc/yum.repos.d/gh-cli.repo
if [ "${SKIP_IMPORT:-0}" = 1 ]; then
  echo "--- skipping the rpm --import step: dnf has only the repo file's gpgkey line to find the key"
else
  echo "--- the formula's cmd.run step: rpm --import /etc/pki/rpm-gpg/gh.asc"
  rpm --import /etc/pki/rpm-gpg/gh.asc; echo "import-rc=$?"
fi
echo "--- GitHub keys in the rpm database after the import"
rpm -q gpg-pubkey --qf "%{VERSION} %{PACKAGER}\n" | grep -i github || echo "(none)"
echo "--- the formula's pkg.installed step: dnf install gh"
timeout 1200 dnf -y --setopt=install_weak_deps=False install gh > /tmp/dnf.out 2>&1; echo "dnf-rc=$?"
grep -E "Importing|Fingerprint|From  *:|Transaction failed|OpenPGP check|wrong key|Complete!|^Error|key was" /tmp/dnf.out | head -20
rpm -q gh; gh --version 2>&1 | head -1
echo "--- GitHub keys in the rpm database at the end"
rpm -q gpg-pubkey --qf "%{VERSION} %{PACKAGER}\n" | grep -i github || echo "(none)"
