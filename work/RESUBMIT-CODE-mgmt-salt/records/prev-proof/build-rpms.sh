#!/bin/bash
set -e
D=/srv/qubes-lab/runs/completion-20261212/EXP-U17-REV2
BV2=/srv/qubes-lab/repos/qubes-builderv2/qubesbuilder/plugins/source/salt
cd $D/work/qubes-mgmt-salt
VER=$(cat version)
python3 -c 'import yaml' && echo HOST_PYYAML_OK
for arm in main fix revert; do
  case $arm in
    main) REF=f3619c8a669cc76961f551fae64ed618b0d6e4bb;;
    fix) REF=fix/unique-disp-mgmt-qube;;
    revert) REF=arm/revert;;
  esac
  T=$D/work/rpmbuild-$arm
  rm -rf $T; mkdir -p $T/BUILD $T/RPMS $T/SOURCES $T/SPECS $T/SRPMS $T/src/qubes-mgmt-salt-$VER
  git archive $REF | tar -x -C $T/src/qubes-mgmt-salt-$VER
  python3 $BV2/yaml-dumper --env VERBOSE --outfile $T/src/qubes-mgmt-salt-$VER/Makefile.vars -- $BV2/FORMULA-DEFAULTS $T/src/qubes-mgmt-salt-$VER/FORMULA
  tar -C $T/src -czf $T/SOURCES/qubes-mgmt-salt-$VER.tar.gz qubes-mgmt-salt-$VER
  python3 - "$T" "$VER" "$arm" "$(git rev-parse $REF)" <<'PY'
import re, sys, subprocess
t, ver, arm, sha = sys.argv[1:5]
spec = subprocess.run(['git', 'show', sha + ':rpm_spec/qubes-mgmt-salt.spec.in'], capture_output=True, text=True, check=True).stdout
spec = spec.replace('@VERSION@', ver).replace('@CHANGELOG@',
    '* Sun Dec 13 2026 faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> - %s-2.u17r2%s\n- EXP-U17-REV2 test build of %s (%s)\n' % (ver, arm, arm, sha[:12]))
spec = re.sub(r'^Release:\s*.*$', 'Release: 2.u17r2%s%%{?dist}' % arm, spec, flags=re.M)
open(t + '/SPECS/qubes-mgmt-salt.spec', 'w').write(spec)
PY
  podman run --rm -v $T:/rpmbuild:Z localhost/l1-f41-build:latest rpmbuild --nodeps --define "_topdir /rpmbuild" -bb /rpmbuild/SPECS/qubes-mgmt-salt.spec > $D/logs/build-$arm.log 2>&1 || { echo BUILD_FAILED $arm; tail -30 $D/logs/build-$arm.log; exit 1; }
  echo "== $arm ($(git rev-parse --short=12 $REF))"; ls $T/RPMS/noarch/
  A=$(ls $T/RPMS/noarch/qubes-mgmt-salt-admin-tools-*.rpm)
  rpm -qlp $A 2>/dev/null | grep 'qubessalt/__init__.py$'
  rpm2cpio $A | cpio -i --to-stdout --quiet '*qubessalt/__init__.py' 2>/dev/null | sha256sum | sed "s|-\$|rpm  ($arm)|"
  git show $REF:qubessalt/__init__.py | sha256sum | sed "s|-\$|git  ($arm)|"
done
mkdir -p $D/rpms && cp $D/work/rpmbuild-*/RPMS/noarch/qubes-mgmt-salt-admin-tools-*.rpm $D/rpms/ && ls -la $D/rpms
