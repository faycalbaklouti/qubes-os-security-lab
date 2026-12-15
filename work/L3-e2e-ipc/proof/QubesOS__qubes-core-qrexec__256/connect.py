import socket, struct, sys
s = socket.socket(socket.AF_UNIX); s.connect("/var/run/qubes/qrexec." + sys.argv[1])
h = s.recv(8); t, n = struct.unpack("<II", h); ver = s.recv(n)
s.sendall(struct.pack("<II", 0x300, 4) + ver)
body = struct.pack("<II", 0, 0) + b"L3UNMATCHED\0"
s.sendall(struct.pack("<II", 0x202, len(body)) + body)
print("sent MSG_SERVICE_CONNECT ident L3UNMATCHED; daemon closed:", s.recv(64) == b"")
