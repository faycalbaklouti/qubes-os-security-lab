#!/usr/bin/python3
"""Send one DNS A query over UDP to a given server and report whether an answer came back.
usage: dnsq.py SERVER NAME"""
import random
import socket
import struct
import sys

server, name = sys.argv[1], sys.argv[2]
qid = random.randrange(65536)
packet = struct.pack('>HHHHHH', qid, 0x0100, 1, 0, 0, 0)
packet += b''.join(bytes([len(label)]) + label.encode() for label in name.split('.')) + b'\x00'
packet += struct.pack('>HH', 1, 1)
sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
sock.settimeout(4)
sock.sendto(packet, (server, 53))
try:
    data, _ = sock.recvfrom(2048)
    print('query to %s for %s: answered (rcode %d)' % (server, name, data[3] & 15))
except socket.timeout:
    print('query to %s for %s: no answer in 4 s' % (server, name))
