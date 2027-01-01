"""Checks for kernel-updater.py: which upstream release does a branch follow?

usage: kernel_updater_check.py PATH-TO-kernel-updater.py

The program loads the real script and replaces the network call with a fixed
releases.json, so no request leaves the machine.
"""
import importlib.machinery
import importlib.util
import json
import sys
import types


def release(version, moniker):
    return {'version': version, 'moniker': moniker, 'iseol': False}


RELEASES = [
    release('6.18.4', 'stable'),
    release('6.12.63', 'longterm'),
    release('6.6.119', 'longterm'),
    release('6.1.159', 'longterm'),
    release('5.15.197', 'longterm'),
]

# A new series is listed as X.Y until X.Y.1 is out.
NEW_SERIES = [release('7.0', 'stable')] + RELEASES


class Response:
    status_code = 200

    def __init__(self, releases):
        self.content = json.dumps({'releases': releases}).encode()


def load(path, releases):
    fake_requests = types.ModuleType('requests')
    fake_requests.get = lambda url: Response(releases)
    sys.modules['requests'] = fake_requests
    loader = importlib.machinery.SourceFileLoader('kernel_updater', path)
    spec = importlib.util.spec_from_loader('kernel_updater', loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


def upstream(path, branch, releases):
    module = load(path, releases)
    client = module.KernelUpdaterClient(version='0', branch=branch)
    return client.get_version_upstream()


def main(path):
    cases = [
        # (name, branch, releases, expected upstream version)
        ('keep-main-follows-newest-stable', 'main', RELEASES, '6.18.4'),
        ('keep-branch-with-full-prefix-follows-its-series', 'stable-6.12', RELEASES, '6.12.63'),
        ('keep-branch-with-two-digit-minor-only-matches-itself', 'stable-5.15', RELEASES, '5.15.197'),
        ('keep-new-series-without-patch-level-is-found', 'stable-7.0', NEW_SERIES, '7.0'),
        ('fix-branch-6.1-does-not-follow-6.12-or-6.18', 'stable-6.1', RELEASES, '6.1.159'),
    ]
    failed = False
    for name, branch, releases, expected in cases:
        try:
            got = upstream(path, branch, releases)
        except Exception as error:  # a crash is a failed case
            got = repr(error)
        ok = got == expected
        print('CASE %s %s' % (name, 'PASS' if ok else 'FAIL'))
        if not ok:
            print('  %s: wanted %s, got %s' % (branch, expected, got), file=sys.stderr)
            failed = True
    return 1 if failed else 0


sys.exit(main(sys.argv[1]))
