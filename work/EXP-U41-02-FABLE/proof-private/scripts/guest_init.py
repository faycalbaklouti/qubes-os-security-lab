#!/usr/bin/env python3
# Guest side of igb_vf_guest_test.py. It runs as init in a KVM guest that got
# an igb VF, and drives the VF with igbvf like any guest would. Kernel command
# line: peer=<MAC of the NIC on the wire> filters=<MAC>[,<MAC>...] (addresses
# the guest adds as macvlans; may be empty).

import glob
import os
import select
import socket
import struct
import subprocess
import time

ETHERTYPE = 0x88B5
PACKET_OUTGOING = 4


def sh(cmd):
    p = subprocess.run(cmd, shell=True, stdout=subprocess.PIPE,
                       stderr=subprocess.STDOUT, text=True)
    print("GUEST $ %s  [rc=%d] %s" % (cmd, p.returncode,
                                     p.stdout.strip().replace("\n", " | ")), flush=True)


def to_bytes(mac):
    return bytes(int(x, 16) for x in mac.split(":"))


def main():
    with open("/proc/cmdline") as f:
        args = dict(kv.split("=", 1) for kv in f.read().split() if "=" in kv)
    vf = None
    for _ in range(300):
        found = [os.path.basename(os.path.dirname(os.path.dirname(p)))
                 for p in glob.glob("/sys/class/net/*/device/driver")
                 if os.path.basename(os.readlink(p)) == "igbvf"]
        if found:
            vf = found[0]
            break
        time.sleep(0.1)
    if vf is None:
        print("GUEST no igbvf netdev", flush=True)
        return
    sh("ip link set %s up" % vf)
    time.sleep(3)
    with open("/sys/class/net/%s/address" % vf) as f:
        mac = f.read().strip()
    for i, addr in enumerate(a for a in args.get("filters", "").split(",") if a):
        sh("ip link add link %s name f%d address %s type macvlan && ip link set f%d up"
           % (vf, i, addr, i))
    time.sleep(1)
    rx = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(0x0003))
    rx.bind((vf, 0))
    tx = socket.socket(socket.AF_PACKET, socket.SOCK_RAW)
    tx.bind((vf, 0))
    print("GUEST ready mac=%s" % mac, flush=True)
    sent = 0
    next_tx = time.time()
    while True:
        ready, _, _ = select.select([rx], [], [], 0.2)
        if ready:
            data, addr = rx.recvfrom(2048)
            if addr[2] != PACKET_OUTGOING and data[12:14] == struct.pack("!H", ETHERTYPE):
                print("GUEST rx %s" % data[14:60].rstrip(b"\0").decode("ascii", "replace"),
                      flush=True)
        if time.time() >= next_tx:
            sent += 1
            frame = (to_bytes(args["peer"]) + to_bytes(mac) + struct.pack("!H", ETHERTYPE)
                     + ("guest-tx-%d" % sent).encode())
            tx.send(frame.ljust(60, b"\0"))
            next_tx = time.time() + 1.0


if __name__ == "__main__":
    main()
