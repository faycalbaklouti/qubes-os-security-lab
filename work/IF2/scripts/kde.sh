L=/srv/e2e/if2/logs/10621-entrypoints.log; D0=/srv/e2e/if2/d0
{
echo "## $(date -u +%FT%TZ) close the Debian dialog (OK), stop the Debian qube"
timeout 120 $D0 'sudo -u user DISPLAY=:0 xdotool mousemove 640 490 click 1; sleep 2; qvm-run -p -u user e2e-if2-deb "pgrep -a zenity || echo no zenity process"; qvm-shutdown --wait --timeout 120 e2e-if2-deb e2e-if2-src'
echo "## $(date -u +%FT%TZ) install kdialog into the throwaway template e2e-if2-f44 (updates proxy)"
timeout 1500 $D0 'qvm-start e2e-if2-f44; qvm-run -p -u root e2e-if2-f44 "timeout 1200 dnf -y -q install kdialog 2>&1 | tail -3; rpm -q kdialog qubes-core-agent"; qvm-shutdown --wait --timeout 180 e2e-if2-f44; qvm-start e2e-if2-src; echo started'
echo "## $(date -u +%FT%TZ) .kde entry point with kdialog installed (dialog left open for the screenshot)"
timeout 120 $D0 'qvm-run -p -u user e2e-if2-src "rpm -q kdialog qubes-core-agent; ls -la /usr/lib/qubes/qvm-copy-to-vm.kde ~/foo"; (setsid qvm-run -q -u user e2e-if2-src "/usr/lib/qubes/qvm-copy-to-vm.kde /home/user/foo" </dev/null >/dev/null 2>&1 &); sleep 12; qvm-run -p -u user e2e-if2-src "pgrep -a kdialog || echo no kdialog process; pgrep -a zenity || echo no zenity process"'
} 2>&1 | tee -a $L
/srv/e2e/if2/shot.sh 10621-after-kde-kdialog | tee -a $L
