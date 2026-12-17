set -u
ip netns del r1029a 2>/dev/null; ip netns del r1029b 2>/dev/null
ip netns add r1029a; ip netns add r1029b
ip -n r1029a link set lo up; ip -n r1029b link set lo up
ip link add r1029va netns r1029a type veth peer name r1029vb netns r1029b
ip -n r1029a addr add 10.99.0.1/24 dev r1029va; ip -n r1029a link set r1029va up
ip -n r1029b addr add 10.99.0.2/24 dev r1029vb; ip -n r1029b link set r1029vb up
ip -n r1029b route add default via 10.99.0.1
ip netns exec r1029a sysctl -q -w net.ipv4.ip_forward=1
ip -n r1029a link add test0 type dummy; ip -n r1029a link set test0 up
ip -n r1029a addr add 192.168.123.45/24 dev test0
ip netns exec r1029b ping -c 1 -W 1 192.168.123.45 >/dev/null 2>&1; echo "test0 up: ping exit $?"
ip -n r1029a addr del 192.168.123.45/24 dev test0
echo "local table: $(ip -n r1029a route show table local | grep 192.168.123.45)"
echo "main table: $(ip -n r1029a route show | grep 192.168.123)"
ip netns exec r1029b ping -c 1 -W 1 192.168.123.45 >/dev/null 2>&1; echo "address deleted: ping exit $?"
ip netns del r1029a; ip netns del r1029b
uname -r
