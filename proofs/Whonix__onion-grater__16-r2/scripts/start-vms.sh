#!/bin/bash
# Throwaway Whonix 18 KVM VMs for the onion-grater HS_DESC test: one gateway and two workstations
# on one internal L2 hub (UDP 127.0.0.1:47810; gw 47811, wsa 47812, wsb 47813). External: QEMU user NAT.
cd "$(dirname "$0")"
nohup python3 l2hub.py 47810 47811 47812 47813 > l2hub.log 2>&1 &
echo $! > l2hub.pid
start() { # name port mem extra-netdev...
  n=$1; port=$2; mem=$3; shift 3
  qemu-system-x86_64 -name rv3og-$n -machine q35,accel=kvm -cpu host -smp 1 -m $mem \
    -drive file=$n.qcow2,if=virtio,cache=unsafe \
    "$@" \
    -netdev socket,id=int,udp=127.0.0.1:47810,localaddr=127.0.0.1:$port \
    -device virtio-net-pci,netdev=int,mac=52:54:00:d5:00:${port: -2} \
    -device virtio-rng-pci \
    -device virtio-serial-pci -chardev socket,id=d4,path=$PWD/$n.sock,server=on,wait=off \
    -device virtserialport,chardev=d4,name=d4 \
    -serial file:$n-console.log -display none -daemonize -pidfile $n.pid
}
start gw 47811 1536 -netdev user,id=ext -device virtio-net-pci,netdev=ext,mac=52:54:00:d5:01:01
start wsa 47812 1280
start wsb 47813 1280
sleep 1; cat gw.pid wsa.pid wsb.pid l2hub.pid
