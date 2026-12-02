"""Test stub for the qubesdb module used by qubes-setup-dnat-to-ns and
qubesagent.firewall."""

_DB = {
    '/qubes-netvm-primary-dns': b'10.139.1.1',
    '/qubes-netvm-secondary-dns': b'10.139.1.2',
    '/connected-ips': b'10.137.0.10',
    '/connected-ips6': b'fd00:137::10',
}


class QubesDB:
    def read(self, path):
        return _DB.get(path)

    def write(self, path, value):
        pass

    def rm(self, path):
        pass

    def list(self, prefix):
        return []

    def multiread(self, prefix):
        return {}
