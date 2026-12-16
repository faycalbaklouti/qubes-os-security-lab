import socket, struct, sys

s = socket.socket(socket.AF_UNIX)
s.connect("/var/run/qubes/qrexec." + sys.argv[1])
t, n = struct.unpack("<II", s.recv(8))
ver = s.recv(n)
s.sendall(struct.pack("<II", 0x300, 4) + ver)
body = struct.pack("<II", 0, 0) + b"RV3UNMATCHED\0"
s.sendall(struct.pack("<II", 0x202, len(body)) + body)
print("    sent MSG_SERVICE_CONNECT ident RV3UNMATCHED; daemon closed:", s.recv(64) == b"")
