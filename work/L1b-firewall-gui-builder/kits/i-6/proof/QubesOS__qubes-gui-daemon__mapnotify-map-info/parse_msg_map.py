#!/usr/bin/env python3
"""Walk the dom0 -> qube GUI message stream captured by vchanlog.so and print
every MSG_MAP (type 132) with its two fields. usage: parse_msg_map.py rx.bin"""
import struct
import sys

MSG_MAP = 132
data = open(sys.argv[1], 'rb').read()


def walk(start):
    off, n, maps = start, 0, []
    while off + 12 <= len(data):
        typ, win, length = struct.unpack_from('<III', data, off)
        if not 123 <= typ <= 160 or off + 12 + length > len(data):
            break
        body = data[off + 12:off + 12 + length]
        if typ == MSG_MAP and length == 8:
            maps.append((win,) + struct.unpack('<II', body))
        off += 12 + length
        n += 1
    return off, n, maps


# the stream starts with the connection handshake (version, screen
# configuration), so find where the message stream begins
start = max(range(0, 256, 4), key=lambda s: walk(s)[0])
off, n, maps = walk(start)
print('handshake bytes skipped: %d' % start)
print('%d messages, bytes %d..%d parsed of %d' % (n, start, off, len(data)))
for win, tf, orr in maps:
    print('MSG_MAP window=0x%x transient_for=0x%08x override_redirect=%d'
          % (win, tf, orr))
print('MSG_MAP with nonzero transient_for: %d of %d'
      % (sum(1 for m in maps if m[1]), len(maps)))
