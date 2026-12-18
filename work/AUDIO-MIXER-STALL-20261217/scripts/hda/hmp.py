#!/usr/bin/python3
# Run one HMP command on the lane's nested VM through its QMP socket and print
# the answer (wavcapture, info capture, stopcapture, screendump).
# Usage: hmp.py 'COMMAND LINE'
import json
import socket
import sys

SOCK = '/srv/e2e/AUDIO-MIXER-STALL-hda/qmp.sock'


def call(f, s, msg):
    s.sendall(json.dumps(msg).encode() + b'\n')
    while True:
        reply = json.loads(f.readline())
        if 'event' not in reply:
            return reply


s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.connect(SOCK)
f = s.makefile('r')
json.loads(f.readline())
call(f, s, {'execute': 'qmp_capabilities'})
reply = call(f, s, {'execute': 'human-monitor-command',
                    'arguments': {'command-line': sys.argv[1]}})
if 'error' in reply:
    print(reply['error'], file=sys.stderr)
    sys.exit(1)
print(reply['return'], end='')
