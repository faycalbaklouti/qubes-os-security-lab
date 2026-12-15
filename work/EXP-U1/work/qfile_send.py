#!/usr/bin/python3
# Minimal qfile sender (wire format of qubes-linux-utils libqubes-rpc-filecopy.h): what a VM's
# qfile-agent writes to qubes.ReceiveUpdates. Sends the given files, then the end-of-transfer marker.
import struct, sys, os
out = sys.stdout.buffer
for path in sys.argv[1:]:
    name = os.path.basename(path).encode() + b'\0'
    data = open(path, 'rb').read()
    out.write(struct.pack('<IIQIIII', len(name), 0o100644, len(data), 0, 0, 0, 0) + name + data)
out.write(struct.pack('<IIQIIII', 0, 0, 0, 0, 0, 0, 0))
out.flush()
sys.stdin.buffer.read()   # result header from the unpacker
