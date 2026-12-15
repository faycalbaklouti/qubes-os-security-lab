#!/usr/bin/env python3
"""Ask Tor on the gateway (control port 127.0.0.1:9052, cookie auth, run as root) for its circuits and print the
SOCKS isolation fields of those opened for the uwt curl wrapper, with the random part masked."""
import binascii, re, socket, time
c = open('/run/tor/control.authcookie', 'rb').read()
s = socket.create_connection(('127.0.0.1', 9052), timeout=15)
def cmd(x, wait=0.4):
    s.sendall(x.encode() + b'\r\n'); time.sleep(wait)
    data = b''
    s.settimeout(2)
    try:
        while True:
            chunk = s.recv(65536)
            if not chunk:
                break
            data += chunk
            if data.endswith(b'250 OK\r\n'):
                break
    except socket.timeout:
        pass
    return data.decode(errors='replace')
cmd('AUTHENTICATE ' + binascii.hexlify(c).decode())
out = cmd('GETINFO circuit-status', 1.0)
n = 0
for line in out.split('\r\n'):
    if 'curl-wrapper_' in line:
        n += 1
        m = re.search(r'SOCKS_USERNAME="([^"]*)" SOCKS_PASSWORD="([^"]*)"', line)
        if m:
            pw = m.group(2)
            print('circuit: SOCKS_USERNAME=%r SOCKS_PASSWORD=%r' % (m.group(1), 'curl-wrapper_<%d random characters>' % (len(pw) - len('curl-wrapper_'))))
        else:
            print('circuit line with curl-wrapper_ but no SOCKS fields: ' + line[:170])
print('circuits that carry curl wrapper credentials: %d (of %d circuits)' % (n, sum(1 for l in out.split('\r\n') if ' BUILT ' in l or ' EXTENDED ' in l or ' LAUNCHED ' in l)))
