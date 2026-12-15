set -e
dnf -y -q install rpm-build python3-devel python3-setuptools make >/dev/null
for n in stock pr43; do
  mkdir -p /r/$n/{SOURCES,SPECS}; cp /b/$n.tar.gz /r/$n/SOURCES/qubes-core-admin-addon-whonix-4.3.7.tar.gz
  tar -xzOf /b/$n.tar.gz qubes-core-admin-addon-whonix-4.3.7/rpm_spec/qubes-core-admin-addon-whonix.spec.in | sed "s/@VERSION@/4.3.7/" > /r/$n/SPECS/a.spec
  [ $n = pr43 ] && sed -i "s/^Release:.*/Release:\t1.pr32%{?dist}/" /r/$n/SPECS/a.spec
  [ $n = stock ] && sed -i "s/^Release:.*/Release:\t1.l5rebuild%{?dist}/" /r/$n/SPECS/a.spec
  rpmbuild -bb --define "_topdir /r/$n" /r/$n/SPECS/a.spec >/b/$n.rpmbuild.log 2>&1
  cp /r/$n/RPMS/noarch/*.rpm /b/
done
