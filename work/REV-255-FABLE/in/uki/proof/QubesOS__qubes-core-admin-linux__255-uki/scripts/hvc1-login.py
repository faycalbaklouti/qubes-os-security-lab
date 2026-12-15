import socket, time, sys
p = sys.argv[1]
def talk(data, wait=2.0):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM); s.settimeout(3); s.connect(p)
    if data: s.sendall(data)
    time.sleep(wait); buf = b""
    try:
        while True:
            c = s.recv(4096)
            if not c: break
            buf += c
    except socket.timeout:
        pass
    s.close(); return buf
b = talk(b"\n")
print("first:", b[-300:])
if b"login:" in b:
    print(talk(b"root\n", 2)[-200:]); print(talk(b"LAB-PASSPHRASE\n", 4)[-300:])
print("after:", talk(b"\necho HVC1_SHELL_$((6*7))\n", 3)[-300:])
