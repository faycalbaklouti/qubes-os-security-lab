import socket
import sys

with socket.create_connection(("nntp.lore.kernel.org", 119), timeout=60) as s:
    f = s.makefile("rwb")
    f.readline()
    for mid in sys.argv[1:]:
        f.write(f"STAT <{mid}>\r\n".encode())
        f.flush()
        print(f"{mid} {f.readline().decode('utf-8', 'replace').split()[0]}")
    f.write(b"QUIT\r\n")
    f.flush()
