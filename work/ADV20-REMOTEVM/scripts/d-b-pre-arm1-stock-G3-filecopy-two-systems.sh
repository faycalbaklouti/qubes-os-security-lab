logger -t adv20 "ADV20 CASE arm1-stock-G3-filecopy-two-systems BEGIN"
for q in air-vault air-drop; do qvm-run -q --no-gui $q 'rm -rf /home/user/QubesIncoming' < /dev/null; done