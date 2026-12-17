import socket, sys, time
port, secs = int(sys.argv[1]), float(sys.argv[2])
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.bind(('0.0.0.0', port)); s.settimeout(1.0)
n = 0; end = time.time() + secs
while time.time() < end:
    try:
        s.recv(65536); n += 1
    except socket.timeout:
        pass
print('received', n, 'datagrams on port', port)
