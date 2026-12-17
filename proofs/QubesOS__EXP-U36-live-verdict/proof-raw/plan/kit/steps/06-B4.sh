. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "06-4: a priority-0 line while root is logged in on the receiver's console"
R=e2e-u36v-logvm
S1=e2e-u36v-snd1
g $R root 'who; echo "who rc=$?"; systemctl is-active serial-getty@hvc0.service'
python3 $H/con.py $R 60 $L/06-4-console.txt > $L/06-4-con.out 2>&1 &
c=$!
sleep 20
g $R root 'who'
g $S1 user "printf '<0>e2e-u36v priority 0 test line\n' | timeout 30 qrexec-client-vm $R qubes.Log; echo guest_rc=\$?"
wait $c
cat $L/06-4-con.out
echo "console capture, carriage returns removed:"
tr -d '\r' < $L/06-4-console.txt | tail -40
echo "'Broadcast message' lines in the capture: $(grep -a -c 'Broadcast message' $L/06-4-console.txt)"
echo "dom0 console log of the receiver:"
tail -30 /var/log/xen/console/guest-$R.log
g $R root 'journalctl --no-pager -o short-iso -p emerg --since -5min | tail -5'
echo "# END 06-B4"
