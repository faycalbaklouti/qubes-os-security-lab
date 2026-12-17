import base64, re, socket, sys, time, uuid

SOCK = "/srv/qubes-lab/runs/completion-20261212/ENTRY-XEN-20261217-ver/r44-vm/hvc1.sock"
SCR = "/srv/qubes-lab/runs/completion-20261212/ENTRY-XEN-20261217-ver/scripts"

s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(1.5)
s.connect(SOCK)

def drain(t=0.5):
    buf = b""
    end = time.time() + t
    while time.time() < end:
        try:
            c = s.recv(65536)
            if not c:
                break
            buf += c
        except socket.timeout:
            pass
    return buf

s.sendall(b"\n")
b = drain(1.0)
if b"login:" in b:
    s.sendall(b"root\n")
    drain(1.5)
    s.sendall(b"qubeslab\n")
    drain(3.0)
s.sendall(b"stty -echo cols 250\n")
drain(0.6)

def upload(local_path, remote_path):
    raw_bytes = open(local_path, "rb").read()
    b64 = base64.b64encode(raw_bytes).decode()
    s.sendall(f"base64 -d > {remote_path} <<'EOF_B64'\n".encode())
    time.sleep(0.05)
    for i in range(0, len(b64), 64):
        s.sendall((b64[i:i+64] + "\n").encode())
        time.sleep(0.015)
    s.sendall(b"EOF_B64\n")
    drain(0.6)

upload(f"{SCR}/xs_guest_watch.py", "/root/xs_guest_watch.py")
upload(f"{SCR}/r44_driver.sh", "/root/r44_driver.sh")

tag = uuid.uuid4().hex[:8]
s.sendall(f"echo B_{tag}; bash /root/r44_driver.sh 2>&1; echo E_{tag}_$?\n".encode())
out = b""
end = time.time() + 300.0
pat = re.compile(rb"E_%s_(\d+)" % tag.encode())
while time.time() < end:
    chunk = drain(1.0)
    if chunk:
        out += chunk
    if pat.search(out):
        break
s.close()
txt = out.decode(errors="replace").replace("\r", "")
marker = f"B_{tag}\n"
i = txt.rfind(marker)
body = txt[i + len(marker):] if i >= 0 else txt
print(body.split(f"E_{tag}_")[0].rstrip())
m = re.search(rf"E_{tag}_(\d+)", txt)
sys.exit(int(m.group(1)) if m else 124)
