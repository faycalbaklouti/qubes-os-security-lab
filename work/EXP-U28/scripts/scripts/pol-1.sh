set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28

P=/root/completion-20261212/EXP-U28/u28pol.py
echo "== $(date -u +%FT%TZ) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"; rpm -q qubes-core-qrexec-dom0
for q in mytcp-service mytcp-service-bis e2e-u28-work2; do qvm-check -q $q 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red $q; done
qvm-tags work add work; qvm-tags e2e-u28-work2 add work; qvm-tags work list; qvm-tags e2e-u28-work2 list
echo; echo "######## firewall.rst ConnectTCP example 1 (file exactly as the page says)"
F=/etc/qubes/policy.d/30-user-networking.policy
printf 'qubes.ConnectTCP * untrusted @default allow target=mytcp-service\n' > $F; cat -A $F
$P 'qubes.ConnectTCP +444 untrusted @default' 'qubes.ConnectTCP +22 untrusted @default' 'qubes.ConnectTCP +8443 untrusted @default' 'qubes.ConnectTCP +631 untrusted @default'
echo "######## example 2 (replaces example 1, 'Instead of previous case')"
printf 'qubes.ConnectTCP * untrusted mytcp-service allow\n' > $F; cat $F
$P 'qubes.ConnectTCP +444 untrusted mytcp-service' 'qubes.ConnectTCP +8443 untrusted mytcp-service'
echo "######## example 3 appended to example 1 ('add the following to' the same file)"
printf 'qubes.ConnectTCP * untrusted @default allow target=mytcp-service\nqubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis\n' > $F; cat -n $F
$P 'qubes.ConnectTCP +444 untrusted @default' 'qubes.ConnectTCP +445 untrusted @default'
echo "######## example 3 line placed ABOVE example 1"
printf 'qubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis\nqubes.ConnectTCP * untrusted @default allow target=mytcp-service\n' > $F; cat -n $F
$P 'qubes.ConnectTCP +444 untrusted @default' 'qubes.ConnectTCP +445 untrusted @default'
echo "######## single-port form (argument pinned, as example 3 does)"
printf 'qubes.ConnectTCP +444 untrusted @default allow target=mytcp-service\n' > $F; cat $F
$P 'qubes.ConnectTCP +444 untrusted @default' 'qubes.ConnectTCP +22 untrusted @default' 'qubes.ConnectTCP +8443 untrusted @default'
rm -f $F
echo; echo "######## rpc-policy.rst example, file name exactly as on the page (/etc/qubes-rpc/policy/qubes.FileCopy)"
L=/etc/qubes-rpc/policy/qubes.FileCopy
printf '@tag:work   @default    ask\n@tag:work   @tag:work   allow\n@tag:work   @anyvm      deny\n@anyvm      @tag:work   deny\n@anyvm      @anyvm      ask\n' > $L; cat -n $L
echo "-- service name used by qvm-copy / qvm-move:"; grep -o 'qubes.Filecopy' /usr/bin/qvm-copy-to-vm 2>/dev/null | head -1; rpm -qf /etc/qubes-rpc/qubes.Filecopy 2>/dev/null; ls /etc/qubes-rpc | grep -i filecopy
$P 'qubes.Filecopy + work e2e-u28-work2' 'qubes.Filecopy + work untrusted' 'qubes.Filecopy + untrusted work' 'qubes.Filecopy + work @default'
echo "-- same requests for the misspelled service name the file actually covers:"
$P 'qubes.FileCopy + work e2e-u28-work2' 'qubes.FileCopy + work untrusted' 'qubes.FileCopy + untrusted work' 'qubes.FileCopy + work @default'
echo "-- same rules under the real service name (legacy dir, correct case):"
mv $L /etc/qubes-rpc/policy/qubes.Filecopy
$P 'qubes.Filecopy + work e2e-u28-work2' 'qubes.Filecopy + work untrusted' 'qubes.Filecopy + untrusted work' 'qubes.Filecopy + work @default'
rm -f /etc/qubes-rpc/policy/qubes.Filecopy
echo; echo "######## how-to-edit-a-policy.rst clipboard example (30-clipboard.policy)"
printf 'qubes.ClipboardPaste *       untrusted       vault   deny\n' > /etc/qubes/policy.d/30-clipboard.policy
qubes-policy-lint /etc/qubes/policy.d/30-clipboard.policy && echo LINT_OK
$P 'qubes.ClipboardPaste + untrusted vault' 'qubes.ClipboardPaste + vault untrusted' 'qubes.ClipboardPaste + work vault'
rm -f /etc/qubes/policy.d/30-clipboard.policy
$P 'qubes.ClipboardPaste + untrusted vault'
echo; echo "######## usb-qubes.rst legacy InputKeyboard/InputMouse files"
$P 'qubes.InputKeyboard + sys-usb dom0' 'qubes.InputMouse + sys-usb dom0'
printf 'sys-usb dom0 allow\n' > /etc/qubes-rpc/policy/qubes.InputKeyboard
printf 'sys-usb dom0 allow\n' > /etc/qubes-rpc/policy/qubes.InputMouse
$P 'qubes.InputKeyboard + sys-usb dom0' 'qubes.InputMouse + sys-usb dom0' 'qubes.InputKeyboard + untrusted dom0'
printf 'sys-usb dom0 ask,default_target=dom0\n' > /etc/qubes-rpc/policy/qubes.InputKeyboard
$P 'qubes.InputKeyboard + sys-usb dom0'
rm -f /etc/qubes-rpc/policy/qubes.InputKeyboard /etc/qubes-rpc/policy/qubes.InputMouse
echo; echo "######## mfa.rst legacy custom.LockScreen policy"
printf 'sys-usb dom0 allow\n' > /etc/qubes-rpc/policy/custom.LockScreen
$P 'custom.LockScreen + sys-usb dom0' 'custom.LockScreen + untrusted dom0'
rm -f /etc/qubes-rpc/policy/custom.LockScreen
ls /etc/qubes-rpc/policy/

