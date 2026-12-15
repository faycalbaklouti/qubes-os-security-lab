
R=/srv/qubes-lab/repos
echo "== agent-linux qubes-iptables 573c5c05 L30-62"; cd $R/qubes-core-agent-linux && git show 573c5c057134b6966c2d507e671d7f55dfbd5e1b:network/qubes-iptables | sed -n '30,62p' | cat -n | sed 's/^/   /'
git ls-tree -r --name-only 573c5c057134b6966c2d507e671d7f55dfbd5e1b | grep -E 'ipv6.*nft'
git log -1 --format='%H %an %ad %s' 28b95535 2>&1 | head -1
git log -1 --format='%H %s' origin/main 2>&1; git show origin/main:network/qubes-iptables | grep -n 'ip6tables\|ipv6' | head
echo "== core-admin 90-default.policy at 16d5a733"; cd $R/qubes-core-admin && git ls-tree -r --name-only 16d5a7333423497c0dcfd4ced50a69e958b0743b | grep -E '90-default.policy$'
P=$(git ls-tree -r --name-only 16d5a7333423497c0dcfd4ced50a69e958b0743b | grep -E '90-default.policy$' | head -1); git show 16d5a7333423497c0dcfd4ced50a69e958b0743b:$P | sed -n '12,16p' | cat -n
git log -1 --format='%H %s' 20788f19
git log -1 --format='%H %s' origin/release4.3 -- qubes-rpc/qubes.GetDate; git diff --stat v4.3.53 origin/release4.3 -- qubes-rpc/qubes.GetDate qubes-rpc/qubes.GetDate 2>&1 | tail -1
git show 16d5a7333423497c0dcfd4ced50a69e958b0743b:qubes-rpc/qubes.GetDate | sed -n '30,52p' | cat -n
echo "== usb-proxy"; cd $R/qubes-app-linux-usb-proxy && git log -1 --format='%H %s' fbe494a2; git log -1 --format='%H' origin/main
echo "== qrexec limits"; cd $R/qubes-core-qrexec && grep -n -E 'MAX_SERVICE_NAME_LEN|MAX_QREXEC_CMD_LEN|define MAX_.*LEN|MAX_DATA_CHUNK' libqrexec/qrexec.h | head -20
git log -1 --format='%H' 205db68abd6d89dff1bc03bce8ce0c88749b7248
git show 205db68abd6d89dff1bc03bce8ce0c88749b7248:qubes-rpc-dom0/policy.RegisterArgument | sed -n '137,147p'
git show 205db68abd6d89dff1bc03bce8ce0c88749b7248:daemon/qrexec-daemon.c | sed -n '204,208p'
