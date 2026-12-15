set -e
P=/srv/e2e/if2/proof/QubesOS__qubes-issues__10621; rm -rf $P; mkdir -p $P/logs $P/shots $P/patch
L=/srv/e2e/if2/logs
cp $L/10621-before.log $L/10621-after.log $L/10621-entrypoints.log $L/regression.log $L/regression-gui.log $L/environment.log $L/install.log $L/lab-setup.log $L/shellcheck.log $P/logs/
cp /srv/e2e/if2/build/logs/builds.log /srv/e2e/if2/build/logs/container-setup.log $P/logs/
cd /srv/e2e/if2/shots; cp 10621-before-00-thunar.png 10621-before-01-context-menu.png 10621-before-02-after-click.png 10621-after-00-thunar.png 10621-after-01-context-menu.png 10621-after-02-after-click.png 10621-after-debian13-dialog.png 10621-after-kde-kdialog.png regression-gui-01-menu.png regression-gui-02-prompt.png regression-gui-03-target-typed.png regression-gui-04-done.png $P/shots/
cp /srv/e2e/if2/patches/qubes-core-agent-linux-fix-filecopy-gui-tree-check-error.patch $P/patch/
ls $P/logs $P/shots $P/patch | head -40; du -sh $P