set -u
ip netns add android
ip link add waydroid0 type veth peer name wdpeer
ip link set wdpeer netns android
ip addr add 192.168.240.1/24 dev waydroid0; ip link set waydroid0 up
ip netns exec android ip addr add 192.168.240.112/24 dev wdpeer
ip netns exec android ip link set wdpeer up; ip netns exec android ip link set lo up
ip netns exec android ip route add default via 192.168.240.1
sysctl -qw net.ipv4.ip_forward=1
mkdir -p /tmp/wdweb; echo android-container-service > /tmp/wdweb/index.html
cd /tmp/wdweb; (ip netns exec android setsid python3 -m http.server 8000 --bind 192.168.240.112 >/dev/null 2>&1 &); sleep 1
echo "emulated container: $(ip netns exec android ip -4 -o addr show wdpeer | awk '{print $4}') listening on 8000"
