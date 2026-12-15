cd /root/adv20/logs
E=/root/adv20/run/gui-evidence.sh
cp A5-filecopy-ask-baseline.out G1-filecopy-ask-named-target-baseline.out 2>/dev/null
bash $E A5-filecopy-ask-baseline a20-work a20-drop-remote no qvm-copy-to-vm a20-vault-remote /home/user/adv20-note.txt > /dev/null
bash $E G2-qvm-copy-default-target-baseline a20-work a20-drop-remote no qvm-copy /home/user/adv20-note.txt > /dev/null
bash $E G3-two-systems-filecopy-baseline a20-work air-drop no qvm-copy-to-vm air-vault /home/user/adv20-note.txt > /dev/null
bash $E G4-local-ask-baseline a20-work a20-drop no qrexec-client-vm a20-vault test.Where+localask > /dev/null
bash $E H0204b1-ask-pick-denied-dispvm a20-work "Disposable VM (a20-dvm)" no qrexec-client-vm a20-vault test.Where+h0204b1 > /dev/null
bash $E H0204b3-ask-pick-denied-dom0 a20-work dom0 no qrexec-client-vm a20-vault test.WhoAmI+h0204b3 > /dev/null
ls -la *.evidence.txt
cat A5-filecopy-ask-baseline.evidence.txt G3-two-systems-filecopy-baseline.evidence.txt
