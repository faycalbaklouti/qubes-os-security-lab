#!/bin/bash
# Runs inside localhost/m-devuan-tb (privileged), with the variant's home dir mounted at /home/user.
# Follows builder-devuan/01README.md "fast build for test": sudo make linux-template-builder.
set -euo pipefail
chown -R user:user /home/user
cd /home/user/qubes-builder
echo "localdeb:"; ls -1 /home/user/localdeb
sha256sum /home/user/localdeb/*.deb
echo "builder-devuan tree hash: $(cd qubes-src/builder-devuan && find . -type f -print0 | sort -z | xargs -0 sha256sum | sha256sum)"
date -u
make linux-template-builder
date -u
ls -la qubes-src/linux-template-builder/rpm/noarch/
sha256sum qubes-src/linux-template-builder/rpm/noarch/*.rpm
