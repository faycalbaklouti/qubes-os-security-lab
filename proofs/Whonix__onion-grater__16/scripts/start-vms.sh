#!/bin/bash
# Start the lane D4 throwaway Whonix 18 KVM VMs (gateway + two workstations) on one internal L2 hub.
# Internal network: UDP hub 127.0.0.1:47710; gw 47711, wsa 47712, wsb 47713. External: QEMU user NAT.
cd "$(dirname "$0")"
nohup python3 l2hub.py 47710 47711 47712 47713 > l2hub.log 2>&1 &
echo $! > l2hub.pid
start() { # name port mem extra-netdev...
  n=$1; port=$2; mem=$3; shift 3
  qemu-system-x86_64 -name d4-$n -machine q35,accel=kvm -cpu host -smp 2 -m $mem \
    -drive file=$n.qcow2,if=virtio,cache=unsafe \
    "$@" \
    -netdev socket,id=int,udp=127.0.0.1:47710,localaddr=127.0.0.1:$port \
    -device virtio-net-pci,netdev=int,mac=52:54:00:d4:00:${port: -2} \
    -device virtio-rng-pci \
    -device virtio-serial-pci -chardev socket,id=d4,path=$PWD/$n.sock,server=on,wait=off \
    -device virtserialport,chardev=d4,name=d4 \
    -serial file:$n-console.log -display none -daemonize -pidfile $n.pid
}
start gw 47711 1536 -netdev user,id=ext -device virtio-net-pci,netdev=ext,mac=52:54:00:d4:01:01
start wsa 47712 1536
start wsb 47713 1536
sleep 1; cat gw.pid wsa.pid wsb.pid l2hub.pid
