#!/bin/bash
set -eu
git config --global --add safe.directory '*'
cd /repo
VER=$(git show origin/main:version)
for arm in ${ARMS:-main fix revert}; do
  case $arm in
    main) REF=origin/main ;;
    fix) REF=fix/unique-disp-mgmt-qube ;;
    revert) REF=arm/revert ;;
  esac
  SHA=$(git rev-parse $REF)
  T=/out/rpmbuild-$arm
  rm -rf $T
  mkdir -p $T/BUILD $T/RPMS $T/SOURCES $T/SPECS $T/SRPMS $T/src/qubes-mgmt-salt-$VER
  git archive $REF | tar -x -C $T/src/qubes-mgmt-salt-$VER
  python3 /bv2/yaml-dumper --env VERBOSE --outfile $T/src/qubes-mgmt-salt-$VER/Makefile.vars -- /bv2/FORMULA-DEFAULTS $T/src/qubes-mgmt-salt-$VER/FORMULA
  tar -C $T/src -czf $T/SOURCES/qubes-mgmt-salt-$VER.tar.gz qubes-mgmt-salt-$VER
  python3 - "$T" "$VER" "$arm" "$SHA" <<'PY'
import re
import subprocess
import sys

t, ver, arm, sha = sys.argv[1:5]
spec = subprocess.run(['git', 'show', sha + ':rpm_spec/qubes-mgmt-salt.spec.in'],
                      capture_output=True, text=True, check=True).stdout
spec = spec.replace('@VERSION@', ver).replace(
    '@CHANGELOG@',
    '* Mon Dec 14 2026 faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> - %s-2.pr50%s\n'
    '- test build of %s (%s)\n' % (ver, arm, arm, sha[:12]))
spec, n = re.subn(r'^Release:\s*.*$', 'Release: 2.pr50%s%%{?dist}' % arm, spec, flags=re.M)
assert n == 1
open(t + '/SPECS/qubes-mgmt-salt.spec', 'w').write(spec)
PY
  rpmbuild --define "_topdir $T" -bb $T/SPECS/qubes-mgmt-salt.spec > /out/build-$arm.log 2>&1 || { echo "BUILD_FAILED $arm"; tail -40 /out/build-$arm.log; exit 1; }
  A=$(ls $T/RPMS/noarch/qubes-mgmt-salt-admin-tools-*.rpm)
  echo "== $arm $SHA tree $(git rev-parse $REF^{tree})"
  ls $T/RPMS/noarch/
  rpm2cpio $A | cpio -i --to-stdout --quiet '*qubessalt/__init__.py' 2>/dev/null | sha256sum | sed "s|-\$|qubessalt/__init__.py in the RPM ($arm)|"
  git show $REF:qubessalt/__init__.py | sha256sum | sed "s|-\$|qubessalt/__init__.py in git ($arm)|"
done
mkdir -p /out/rpms
cp /out/rpmbuild-*/RPMS/noarch/qubes-mgmt-salt-admin-tools-*.rpm /out/rpms/
cd /out/rpms && sha256sum *.rpm
