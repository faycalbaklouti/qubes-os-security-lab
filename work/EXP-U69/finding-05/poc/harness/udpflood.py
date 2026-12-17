import socket
import sys
import time

dst, seconds = sys.argv[1], float(sys.argv[2])
socks = [socket.socket(socket.AF_INET, socket.SOCK_DGRAM) for _ in range(16)]
payload = b'y' * 1200
end = time.time() + seconds
sent = errors = 0
while time.time() < end:
    for i, s in enumerate(socks):
        try:
            s.sendto(payload, (dst, 7000 + i))
            sent += 1
        except OSError:
            errors += 1
    time.sleep(0.002)
print('udpflood sent', sent, 'errors', errors)
