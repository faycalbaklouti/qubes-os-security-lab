#!/usr/bin/env python3
# Serves a body of N bytes from a local HTTP server, runs the real
# canary-download script against it and prints the script's output and the
# peak RSS of the process that ran it. The lab has no Tor, so the wrapper
# drops the SOCKS proxy argument; everything else is the unmodified script.
import http.server
import os
import subprocess
import sys
import threading

SCRIPT = sys.argv[1]
SIZES = [int(s) for s in sys.argv[2:]]

WRAPPER = r'''
import runpy, sys, requests
real_get = requests.get
def get_without_proxy(url, *args, **kwargs):
    kwargs.pop("proxies", None)
    return real_get(url, *args, **kwargs)
requests.get = get_without_proxy
sys.argv = [sys.argv[1], sys.argv[2]]
runpy.run_path(sys.argv[0], run_name="__main__")
'''


class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        size = int(self.path.strip('/'))
        self.send_response(200)
        self.send_header('Content-Type', 'text/plain')
        self.send_header('Content-Length', str(size))
        self.end_headers()
        chunk = b'A' * 65536
        left = size
        while left > 0:
            n = min(left, len(chunk))
            self.wfile.write(chunk[:n])
            left -= n

    def log_message(self, *args):
        pass


server = http.server.ThreadingHTTPServer(('127.0.0.1', 0), Handler)
threading.Thread(target=server.serve_forever, daemon=True).start()
port = server.server_address[1]

print('script:', SCRIPT)
for size in SIZES:
    url = f'http://127.0.0.1:{port}/{size}'
    proc = subprocess.Popen([sys.executable, '-c', WRAPPER, SCRIPT, url],
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    out = proc.stdout.read().decode(errors='replace')
    _, status, usage = os.wait4(proc.pid, 0)
    lines = [l for l in out.splitlines()
             if l.startswith(('data_content_length', 'connect error'))
             or 'Error' in l]
    print(f'== body {size} bytes: exit {os.waitstatus_to_exitcode(status)}, '
          f'peak RSS {usage.ru_maxrss // 1024} MiB')
    for line in lines:
        print('   ', line)
server.shutdown()
