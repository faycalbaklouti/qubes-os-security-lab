#!/usr/bin/env python3
"""Generate OpenVPN PKI + server.conf + client vpn.tar, and start OpenVPN + echo/HTTP responder."""
import hashlib
import os
import socket
import subprocess
import sys
import tarfile
import threading

mode = sys.argv[1]  # "gen <server_ip> <out_dir>" or "serve <work_dir>"

if mode == "gen":
    server_ip = sys.argv[2]
    out = sys.argv[3]
    os.makedirs(out, exist_ok=True)

    ext_file = os.path.join(out, "ext.cnf")
    with open(ext_file, "w") as f:
        f.write(
            "[ca_ext]\nbasicConstraints=critical,CA:TRUE\nkeyUsage=critical,keyCertSign,cRLSign\n"
            "[srv_ext]\nbasicConstraints=CA:FALSE\nkeyUsage=critical,digitalSignature,keyEncipherment\nextendedKeyUsage=serverAuth\n"
            "[cli_ext]\nbasicConstraints=CA:FALSE\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=clientAuth\n"
        )

    def ossl(*args):
        subprocess.check_call(["openssl", *args], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    ossl("genrsa", "-out", f"{out}/ca.key", "2048")
    ossl("req", "-new", "-x509", "-days", "30", "-key", f"{out}/ca.key", "-out", f"{out}/ca.crt",
         "-subj", "/CN=E2E-VPN-CA", "-config", ext_file, "-extensions", "ca_ext")

    ossl("genrsa", "-out", f"{out}/server.key", "2048")
    ossl("req", "-new", "-key", f"{out}/server.key", "-out", f"{out}/server.csr", "-subj", "/CN=ovpn-server")
    ossl("x509", "-req", "-days", "30", "-in", f"{out}/server.csr", "-CA", f"{out}/ca.crt", "-CAkey", f"{out}/ca.key",
         "-CAcreateserial", "-out", f"{out}/server.crt", "-extfile", ext_file, "-extensions", "srv_ext")

    ossl("genrsa", "-out", f"{out}/client.key", "2048")
    ossl("req", "-new", "-key", f"{out}/client.key", "-out", f"{out}/client.csr", "-subj", "/CN=miragevpn-client")
    ossl("x509", "-req", "-days", "30", "-in", f"{out}/client.csr", "-CA", f"{out}/ca.crt", "-CAkey", f"{out}/ca.key",
         "-CAcreateserial", "-out", f"{out}/client.crt", "-extfile", ext_file, "-extensions", "cli_ext")

    ossl("dhparam", "-dsaparam", "-out", f"{out}/dh.pem", "2048")

    ca = open(f"{out}/ca.crt").read().strip()
    scrt = open(f"{out}/server.crt").read().strip()
    skey = open(f"{out}/server.key").read().strip()
    dh = open(f"{out}/dh.pem").read().strip()
    ccrt = open(f"{out}/client.crt").read().strip()
    ckey = open(f"{out}/client.key").read().strip()

    server_conf = f"""port 1194
proto udp4
dev tun0
topology subnet
server 10.8.0.0 255.255.255.0
cipher AES-256-GCM
data-ciphers AES-256-GCM
keepalive 5 30
persist-key
persist-tun
verb 3
<ca>
{ca}
</ca>
<cert>
{scrt}
</cert>
<key>
{skey}
</key>
<dh>
{dh}
</dh>
"""
    with open(f"{out}/server.conf", "w") as f:
        f.write(server_conf)

    client_ovpn = f"""client
dev tun
proto udp
remote {server_ip} 1194
resolv-retry infinite
nobind
persist-key
persist-tun
cipher AES-256-GCM
verb 3
<ca>
{ca}
</ca>
<cert>
{ccrt}
</cert>
<key>
{ckey}
</key>
"""
    ovpn_path = f"{out}/config.ovpn"
    with open(ovpn_path, "w") as f:
        f.write(client_ovpn)

    with tarfile.open(f"{out}/vpn.tar", "w") as tf:
        tf.add(ovpn_path, arcname="config.ovpn")
    print(f"generated PKI + server.conf + vpn.tar for remote={server_ip}")

elif mode == "serve":
    wdir = sys.argv[2]
    # Add target endpoint IP 10.99.0.1 on lo, open firewall in throwaway server qube, run UDP/DNS/HTTP responder
    subprocess.call(["ip", "addr", "add", "10.99.0.1/32", "dev", "lo"])
    subprocess.call(["sysctl", "-w", "net.ipv4.ip_forward=1"], stdout=subprocess.DEVNULL)
    subprocess.call(["nft", "flush", "chain", "ip", "qubes", "dnat-dns"])
    subprocess.call(["nft", "add", "rule", "ip", "qubes", "custom-input", "accept"])
    subprocess.call(["nft", "insert", "rule", "ip", "qubes", "custom-forward", "iifname", "tun0", "accept"])
    subprocess.call(["nft", "insert", "rule", "ip", "qubes", "custom-forward", "oifname", "tun0", "accept"])
    subprocess.call(["nft", "add", "rule", "ip", "qubes", "postrouting", "oifname", "eth0", "masquerade"])

    # Responder 1: UDP :9999 -> if request starts with b"BIG:", reply with deterministic 2500-byte payload (forces IPv4 fragmentation over tun0 MTU 1500!)
    def udp_big():
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.bind(("10.99.0.1", 9999))
        while True:
            data, addr = s.recvfrom(4096)
            if data.startswith(b"BIG:"):
                n = int(data.split(b":", 1)[1])
                body = (hashlib.sha256(b"miragevpn-frag-seed").digest() * ((n // 32) + 2))[:n]
                s.sendto(body, addr)
            else:
                s.sendto(b"ECHO:" + data, addr)

    # Responder 2: DNS UDP :53 on 10.8.0.1 -> answers vpn.test -> 10.99.0.1, or forwards to 10.139.1.1 if uplink exists
    def dns_srv():
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.bind(("10.8.0.1", 53))
        while True:
            q, addr = s.recvfrom(2048)
            if len(q) < 12:
                continue
            if b"\x03vpn\x04test\x00" in q:
                txid = q[:2]
                ans = txid + b"\x81\x80\x00\x01\x00\x01\x00\x00\x00\x00" + q[12:] + b"\xc0\x0c\x00\x01\x00\x01\x00\x00\x00\x3c\x00\x04" + socket.inet_aton("10.99.0.1")
                s.sendto(ans, addr)
            else:
                up = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
                up.settimeout(2.0)
                try:
                    up.sendto(q, ("10.139.1.1", 53))
                    r, _ = up.recvfrom(4096)
                    s.sendto(r, addr)
                except Exception:
                    txid = q[:2]
                    ans = txid + b"\x81\x80\x00\x01\x00\x01\x00\x00\x00\x00" + q[12:] + b"\xc0\x0c\x00\x01\x00\x01\x00\x00\x00\x3c\x00\x04" + socket.inet_aton("93.184.215.14")
                    s.sendto(ans, addr)
                finally:
                    up.close()

    # Responder 3: HTTP TCP :8080 on 10.99.0.1
    def tcp_srv():
        s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        s.bind(("0.0.0.0", 8080))
        s.listen(8)
        while True:
            c, _ = s.accept()
            try:
                _ = c.recv(1024)
                c.sendall(b"HTTP/1.0 200 OK\r\nContent-Length: 13\r\n\r\nVPN_HTTP_OK!\n")
            finally:
                c.close()

    # Start openvpn first so tun0 (10.8.0.1) exists before binding DNS on 10.8.0.1
    ovpn = subprocess.Popen(["openvpn", "--config", f"{wdir}/server.conf", "--log", f"{wdir}/openvpn-server.log"])
    import time
    for _ in range(50):
        if os.path.exists("/sys/class/net/tun0"):
            break
        time.sleep(0.1)
    time.sleep(0.5)

    for fn in (udp_big, dns_srv, tcp_srv):
        threading.Thread(target=fn, daemon=True).start()
    print("ovpn_serve_ready tun0_up=", os.path.exists("/sys/class/net/tun0"), flush=True)
    ovpn.wait()
