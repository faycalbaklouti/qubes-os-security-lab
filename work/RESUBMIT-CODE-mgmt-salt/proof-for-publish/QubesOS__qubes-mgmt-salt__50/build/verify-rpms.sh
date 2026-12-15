#!/bin/bash
set -eu
git config --global --add safe.directory '*'
cd /repo
for arm in main fix revert; do
  case $arm in
    main) REF=origin/main ;;
    fix) REF=fix/unique-disp-mgmt-qube ;;
    revert) REF=arm/revert ;;
  esac
  A=/out/rpms/qubes-mgmt-salt-admin-tools-4.2.4-2.pr50$arm.fc41.noarch.rpm
  echo "== $arm: $REF $(git rev-parse $REF) tree $(git rev-parse $REF^{tree})"
  echo "$(sha256sum < $A | cut -d' ' -f1)  $(basename $A)"
  echo "$(rpm2cpio $A | cpio -i --to-stdout --quiet '*qubessalt/__init__.py' 2>/dev/null | sha256sum | cut -d' ' -f1)  qubessalt/__init__.py in the RPM"
  echo "$(git show $REF:qubessalt/__init__.py | sha256sum | cut -d' ' -f1)  qubessalt/__init__.py in git"
  rpm -qpl $A | grep -E 'qubessalt/__init__.py$|bin/qubesctl$'
done
echo "== stock"
rpm -qp --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH} sha256header=%{SHA256HEADER}\n' /stock/current.rpm /stock/current-testing.rpm
echo "main and revert carry the same qubessalt/__init__.py: $(cmp -s <(git show origin/main:qubessalt/__init__.py) <(git show arm/revert:qubessalt/__init__.py) && echo yes || echo no)"
