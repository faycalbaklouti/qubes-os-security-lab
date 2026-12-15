import socket, struct, sys
h = sys.argv[1].encode()
s = socket.create_connection(('127.0.0.1', 9050), timeout=150)
s.sendall(b'\x05\x01\x00'); s.recv(2)
s.sendall(b'\x05\x01\x00\x03' + bytes([len(h)]) + h + struct.pack('>H', 443))
print('visit socks reply', s.recv(10)[:2])
