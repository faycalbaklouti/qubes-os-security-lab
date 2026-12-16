#!/usr/bin/python3
# Summarises SSH-agent replies read from stdin: type of each reply, and for an
# identities answer the number of keys and the length of each comment.
import struct, sys
d = sys.stdin.buffer.read(); out = []
while len(d) >= 5:
    n = struct.unpack('!I', d[:4])[0]; m = d[4:4 + n]; d = d[4 + n:]
    t = m[0]
    if t == 12:
        k = struct.unpack('!I', m[1:5])[0]; p = 5; cl = []
        for _ in range(k):
            bl = struct.unpack('!I', m[p:p+4])[0]; p += 4 + bl
            c = struct.unpack('!I', m[p:p+4])[0]; p += 4 + c; cl.append(c)
        out.append('IDENTITIES_ANSWER keys=%d comment_lengths=%s' % (k, cl))
    else:
        out.append({5: 'FAILURE', 6: 'SUCCESS'}.get(t, 'type %d' % t))
print('replies: ' + (', '.join(out) if out else 'none'))
