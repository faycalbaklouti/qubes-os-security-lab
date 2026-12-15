set -e
P=/srv/e2e/if2/proof/QubesOS__qubes-issues__10936; rm -rf $P; mkdir -p $P/logs $P/shots $P/patch
L=/srv/e2e/if2/logs
cp $L/10936-*.log $L/regression.log $L/regression-gui.log $L/environment.log $L/install.log $P/logs/
cp /srv/e2e/if2/build/logs/builds.log /srv/e2e/if2/build/logs/ci-checks.log /srv/e2e/if2/build/logs/container-setup.log $P/logs/
cp /srv/e2e/if2/shots/10936-*-dom0-dialog.png $P/shots/
cp /srv/e2e/if2/patches/qubes-linux-utils-fix-unpack-refused-symlink-name.patch $P/patch/
ls -R $P | head -40