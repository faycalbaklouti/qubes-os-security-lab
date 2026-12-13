import socket,binascii,time
c=open('/run/tor/control.authcookie','rb').read()
s=socket.create_connection(('127.0.0.1',9052),timeout=10)
def cmd(x):
    s.sendall(x.encode()+b'\r\n'); time.sleep(0.4); return s.recv(65536).decode(errors='replace').strip()
cmd('AUTHENTICATE '+binascii.hexlify(c).decode())
print(cmd('GETINFO status/bootstrap-phase').splitlines()[0][:160])
print(cmd('GETINFO status/circuit-established').splitlines()[0])
print(cmd('GETINFO network-liveness').splitlines()[0])
