
import socket, time
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(0.5)
s.connect("/srv/e2e/u36v/vm/hvc1.sock")
buf = b""
s.sendall(b"\n")
end = time.time() + 8
while time.time() < end:
    try:
        c = s.recv(4096)
        if c:
            buf += c
    except socket.timeout:
        pass
print(repr(buf[-600:]))
