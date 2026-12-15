#!/usr/bin/python3
"""Stand-in for api.github.com and gitlab.com in the test container.

/etc/hosts points both names here and the API service trusts the test CA,
so api/gitlab_api.py runs unmodified. What is answered comes from files in
STATE_DIR, written by the test driver before each request:
  archive.zip   body of .../jobs/<id>/artifacts/download
  job-status    status of the publish:repo job (success, running, ...)
"""

import http.server
import json
import os
import re
import ssl
import sys

STATE_DIR = sys.argv[1]
CERT, KEY = sys.argv[2], sys.argv[3]
SHA = {'1': 'a' * 40, '2': 'b' * 40}


def state(name, default=None):
    try:
        with open(os.path.join(STATE_DIR, name), 'rb') as f:
            return f.read()
    except FileNotFoundError:
        return default


class Handler(http.server.BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        with open(os.path.join(STATE_DIR, 'requests.log'), 'a') as f:
            f.write('%s %s\n' % (self.headers.get('Host'), self.requestline))

    def reply(self, obj):
        body = obj if isinstance(obj, bytes) else json.dumps(obj).encode()
        self.send_response(200)
        self.send_header('Content-Type', 'application/zip'
                         if isinstance(obj, bytes) else 'application/json')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        host = self.headers.get('Host', '')
        path = self.path
        m = re.fullmatch(r'/repos/QubesOS/([\w-]+)/issues/(\d+)', path)
        if host == 'api.github.com' and m:
            return self.reply({'pull_request': {
                'url': 'https://api.github.com/repos/QubesOS/%s/pulls/%s'
                       % m.groups()}})
        m = re.fullmatch(r'/repos/QubesOS/([\w-]+)/pulls/(\d+)', path)
        if host == 'api.github.com' and m:
            repo, number = m.groups()
            return self.reply({
                'head': {'sha': SHA[number]},
                '_links': {'statuses': {
                    'href': 'https://api.github.com/repos/QubesOS/%s/statuses/%s'
                            % (repo, SHA[number])}},
                'base': {'repo': {'name': repo,
                                  'full_name': 'QubesOS/' + repo},
                         'ref': 'main'}})
        m = re.fullmatch(r'/repos/QubesOS/([\w-]+)/statuses/(\w+)', path)
        if host == 'api.github.com' and m:
            return self.reply([{
                'context': 'continuous-integration/pullrequest',
                'target_url': 'https://gitlab.com/QubesOS/%s/-/pipelines/77'
                              % m.group(1)}])
        m = re.fullmatch(
            r'/api/v4/projects/QubesOS%2F([\w-]+)/pipelines/77/jobs', path)
        if host == 'gitlab.com' and m:
            status = state('job-status', b'success').decode().strip()
            return self.reply([
                {'name': version + ':publish:repo', 'status': status,
                 'web_url': 'https://gitlab.com/QubesOS/%s/-/jobs/%d'
                            % (m.group(1), job)}
                for version, job in (('devel', 99), ('r4.3', 98))])
        if host == 'gitlab.com' and path == '/api/v4/job':
            return self.reply({
                'web_url': 'https://gitlab.com/QubesOS/'
                           'qubes-continuous-integration/-/jobs/1',
                'ref': 'main', 'name': 'publish:openqa',
                'pipeline': {'project_id': 22463399, 'id': 55}})
        if host == 'gitlab.com' and path == \
                '/api/v4/projects/22463399/pipelines/55/variables':
            return self.reply([])
        if host == 'gitlab.com' and path.endswith('/artifacts/download'):
            return self.reply(state('archive.zip', b''))
        self.send_response(404)
        self.end_headers()


server = http.server.ThreadingHTTPServer(('127.0.0.1', 443), Handler)
context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
context.load_cert_chain(CERT, KEY)
server.socket = context.wrap_socket(server.socket, server_side=True)
server.serve_forever()
