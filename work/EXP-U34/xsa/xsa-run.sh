set -u
cd /srv/e2e/u34/xsa
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
(cd xsa && sha256sum -c SHA256SUMS 2>&1 | tail -12)
for v in 1.17 1.18; do
  f=xen-4.22.0-$v.fc41.src.rpm
  [ -s $f ] || curl -sSfL -o $f https://yum.qubes-os.org/rdevel/current-testing/host/fc41/rpm/$f
  echo "### $f"
  rpm -Kv --nosignature $f 2>&1 | tail -3
  rpm -qp --qf '%{NAME}-%{VERSION}-%{RELEASE} buildtime=%{BUILDTIME:date}\n' $f 2>/dev/null
  echo "--- XSA patch files in the SRPM:"; rpm -qpl $f 2>/dev/null | grep -iE 'xsa' | tr '\n' ' '; echo
  echo "--- changelog entries mentioning XSA:"; rpm -qp --changelog $f 2>/dev/null | grep -iE 'xsa' | head -10
  bash ./check-xsa-gap.sh $f xsa 2>&1
done
