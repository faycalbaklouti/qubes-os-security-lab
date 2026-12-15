#!/bin/bash
set -e
B=/srv/e2e/if2/build
prep() { # repo ref rpmname tag specin
  cd /srv/e2e/if2/src/$1; ver=$(git show $2:version)
  d=$B/$3-$4; rm -rf $d; mkdir -p $d/SOURCES $d/SPECS
  git archive --format=tar.gz --prefix=$3-$ver/ -o $d/SOURCES/$3-$ver.tar.gz $2
  git show $2:rpm_spec/$5 | sed -e "s/@VERSION@/$ver/g" -e "s/@BACKEND_VMM@/xen/g" -e "s/@CHANGELOG@//" > $d/SPECS/$3.spec
  echo "$(git rev-parse $2) $2" > $d/SOURCE-COMMIT; echo "prepared $d from $(cat $d/SOURCE-COMMIT) version $ver"
}
prep qubes-linux-utils origin/release4.3 qubes-utils if2.0stock qubes-utils.spec.in
prep qubes-linux-utils fix-unpack-refused-symlink-name-r4.3 qubes-utils if2.1fix qubes-utils.spec.in
prep qubes-core-agent-linux fix-filecopy-gui-tree-check-error-r4.3 qubes-core-agent if2.1fix core-agent.spec.in
