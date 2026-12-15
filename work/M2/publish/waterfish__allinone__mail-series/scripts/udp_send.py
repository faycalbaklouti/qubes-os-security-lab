import socket
import sys

port, n, tag = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
ok = 0
for i in range(n):
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.settimeout(2)
    msg = f"{tag}-{port}-pkt{i + 1}".encode()
    s.sendto(msg, ("198.51.100.99", port))
    try:
        data, _ = s.recvfrom(200)
        ok += 1
        print(f"  pkt {i + 1}/{n} {msg!r} -> reply {data!r} (DELIVERED)")
    except OSError as e:
        print(f"  pkt {i + 1}/{n} {msg!r} -> no reply ({type(e).__name__})")
    s.close()
print(f"RESULT {tag} port={port} delivered={ok}/{n}")
