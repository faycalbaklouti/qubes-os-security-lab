. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "02-B recovery: remove the stored property that keeps qubesd from starting"
echo "qubesd before: $(systemctl is-active qubesd)"
python3 $H/xmlcheck.py
python3 $H/xmlfix.py
run systemctl reset-failed qubesd
run systemctl start qubesd
echo "qubesd after: $(systemctl is-active qubesd)"
python3 $H/xmlcheck.py
echo "# END 02-B recovery"
