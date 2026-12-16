#!/bin/bash
# prep-pkgs.sh: install the packages install.sh needs into the template clones (qubes on this host have no internet)
D=/root/e2e/install-sh-test
T=e2e-rv3w-ftpl; qvm-start --skip-if-running $T
tar cf - -C $D/pkgs fedora | qvm-run -q -u root --pass-io $T "rm -rf /tmp/pkgs && mkdir /tmp/pkgs && tar xf - -C /tmp/pkgs"
qvm-run -q -u root --pass-io $T 'cd /tmp/pkgs/fedora && need=""; for f in *.rpm; do n=$(rpm -qp --qf "%{NAME}" "$f" 2>/dev/null); rpm -q "$n" >/dev/null 2>&1 || need="$need ./$f"; done; echo "installing:${need:- nothing}"; [ -z "$need" ] || dnf -y -q install --disablerepo="*" --setopt=install_weak_deps=False $need 2>&1 | tail -5; rpm -q genisoimage datefudge dash git-core; rm -rf /tmp/pkgs' < /dev/null
echo "--- the package step of install.sh, with the repository files parked:"
qvm-run -q -u root --pass-io $T 'mkdir -p /etc/yum.repos.d/e2e-off && mv /etc/yum.repos.d/*.repo /etc/yum.repos.d/e2e-off/ 2>/dev/null; sudo dnf -y install genisoimage datefudge dash; echo "dnf exit: $?"' < /dev/null
qvm-shutdown --wait $T
T=e2e-rv3w-dtpl; qvm-start --skip-if-running $T
tar cf - -C $D/pkgs debian | qvm-run -q -u root --pass-io $T "rm -rf /tmp/pkgs && mkdir /tmp/pkgs && tar xf - -C /tmp/pkgs"
qvm-run -q -u root --pass-io $T 'cd /tmp/pkgs/debian && dpkg -i ./*.deb 2>&1 | tail -4; dpkg -l genisoimage datefudge | grep ^ii; rm -rf /tmp/pkgs' < /dev/null
echo "--- the package step of install.sh:"
qvm-run -q -u root --pass-io $T 'sudo apt-get -y install genisoimage curl datefudge 2>&1 | tail -4; echo "apt-get exit: ${PIPESTATUS[0]}"' < /dev/null
qvm-shutdown --wait $T
qvm-ls --raw-data --fields name,state e2e-rv3w-ftpl e2e-rv3w-dtpl
