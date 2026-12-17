import socket, sys
d1, d2, port, count, size = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5])
socks = [socket.socket(socket.AF_INET, socket.SOCK_DGRAM) for _ in range(8)]
payload = b'x' * size
sent = errors = 0
for i in range(2 * count):
    try:
        socks[i % 8].sendto(payload, ((d1, d2)[i & 1], port))
        sent += 1
    except OSError:
        errors += 1
print('sent', sent, 'errors', errors)
