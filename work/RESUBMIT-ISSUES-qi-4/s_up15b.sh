
R=/srv/qubes-lab/repos
cd $R/qubes-core-qrexec
echo "== RegisterArgument at main: validation code"; git show origin/main:qubes-rpc-dom0/policy.RegisterArgument | grep -n -E 'VALID_CHARS|MAX_ARGUMENT_LEN|rpcname|def |die\(|argv|QREXEC_SERVICE_ARGUMENT' | head -40
echo "== RegisterArgument at 205db68: validation code"; git show 205db68:qubes-rpc-dom0/policy.RegisterArgument | grep -n -E 'VALID_CHARS|MAX_ARGUMENT_LEN|rpcname|def |die\(|argv|QREXEC_SERVICE_ARGUMENT' | head -40
echo "== daemon params4 read at main"; git show origin/main:daemon/qrexec-daemon.c | sed -n '1536,1562p'
echo "== release4.3 has the agent chunking?"; git log --oneline origin/release4.3 --grep 'forward large trigger' | head; git log --oneline origin/release4.3 -3
cd $R/qubes-app-linux-usb-proxy; echo "== fbe494a2 date and tags"; git log -1 --format='%ad %an' --date=iso fbe494a2; git tag --contains fbe494a2 | head -3
