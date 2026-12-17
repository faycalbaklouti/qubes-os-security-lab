import socket, sys, time
dst, port, count, size = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
payload = b'x' * size
sent = 0
t0 = time.time()
for i in range(count):
    try:
        s.sendto(payload, (dst, port)); sent += 1
    except OSError:
        time.sleep(0.001)
print('sent', sent, 'datagrams of', size, 'bytes to', dst, port, 'in %.1fs' % (time.time() - t0))
