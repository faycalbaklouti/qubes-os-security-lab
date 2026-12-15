set -u
R=/srv/qubes-lab/runs/completion-20261212
echo "######## earlier lanes that built qubes-core-qrexec RPMs"
grep -l -e 'rpmbuild' -e 'qubes-qrexec.spec' -r $R/*/scripts $R/*/*.sh $R/*/build* 2>/dev/null | xargs -r grep -l -i 'qrexec' 2>/dev/null | head -20
ls -d $R/*259* $R/*261* $R/L3-e2e-ipc $R/R1 2>/dev/null
ls $R/L3-e2e-ipc 2>/dev/null | head -40
