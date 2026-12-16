#!/usr/bin/python3
"""Stand-in for notification-proxy-server: runs the real notification-proxy-client
with pipes for stdin/stdout, answers the first Notify call with
ReplyMessage::UnknownError and later calls with ReplyMessage::Id, and prints
what the D-Bus callers and the client process see. Run under dbus-run-session."""
import struct, subprocess, sys, threading

client_bin = sys.argv[1]
client = subprocess.Popen([client_bin], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                          stderr=open('/tmp/client-stderr.log', 'wb'))
# Handshake: daemon version 1.0 (merge_versions(1, 0)), then the client's version.
client.stdin.write(struct.pack('<I', 1 << 16)); client.stdin.flush()
print('client version reply: 0x%08x' % struct.unpack('<I', client.stdout.read(4))[0])

def serve():
    n = 0
    while True:
        head = client.stdout.read(4)
        if len(head) < 4:
            return
        payload = client.stdout.read(struct.unpack('<I', head)[0])
        sequence = struct.unpack('<Q', payload[:8])[0]  # Message.id, the call's sequence number
        n += 1
        if n == 1:
            reply = struct.pack('<IQ', 2, sequence)  # UnknownError { sequence }
        else:
            reply = struct.pack('<IIQ', 0, 100 + n, sequence)  # Id { id, sequence }
        client.stdin.write(struct.pack('<I', len(reply)) + reply); client.stdin.flush()
threading.Thread(target=serve, daemon=True).start()

subprocess.run(['gdbus', 'wait', '--session', '--timeout', '20', 'org.freedesktop.Notifications'], check=True)
pid = client.pid
NOTIFY = ['gdbus', 'call', '--session', '--timeout', '10', '--dest', 'org.freedesktop.Notifications',
          '--object-path', '/org/freedesktop/Notifications', '--method', 'org.freedesktop.Notifications.Notify']
for label, summary in (('call 1 (server answers UnknownError)', 'test 1'), ('call 2 (server answers Id)', 'test 2')):
    r = subprocess.run(NOTIFY + ['repro', '0', '', summary, 'body', '[]', '{}', '8000'], capture_output=True, text=True)
    print(f'{label}: {(r.stdout + r.stderr).strip()}')
    state = 'running' if client.poll() is None else f'exited, status {client.returncode}'
    print(f'client pid {pid}: {state}')
client.kill() if client.poll() is None else None
print('--- client stderr ---')
print(open('/tmp/client-stderr.log').read().strip())
