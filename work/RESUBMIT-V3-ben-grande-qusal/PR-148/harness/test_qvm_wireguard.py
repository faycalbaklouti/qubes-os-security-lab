"""Run salt/sys-wireguard/files/admin/bin/qvm-wireguard against stub qvm-* tools.

QVM_WIREGUARD points at the script under test. The stubs run the script's awk
command on a local config file and log every qvm-firewall / qvm-pause call.
"""
import os
import pathlib
import subprocess

import pytest

SCRIPT = os.environ["QVM_WIREGUARD"]

STUB_RUN = r"""#!/bin/sh
while test "$#" -gt 0 && test "$1" != "--"; do shift; done
shift; shift
# RAW stands for a compromised qube that answers with any bytes it likes.
test -n "${RAW-}" && test "$1" = awk && { printf '%s' "$RAW"; exit 0; }
case "$1" in
  awk) shift; shift; prog="$1"; exec "$AWK" -- "$prog" "$CONF";;
  *) exit 0;;
esac
"""
STUB_LOG = '#!/bin/sh\necho "${0##*/} $*" >> "$LOG"\n'
STUB_CHECK = '#!/bin/sh\ncase "$*" in *--paused*|*--running*) exit 1;; esac\nexit 0\n'


@pytest.fixture
def run(tmp_path):
    bindir = tmp_path / "bin"
    bindir.mkdir()
    for name, body in {
        "qvm-run": STUB_RUN,
        "qvm-check": STUB_CHECK,
        "qvm-firewall": STUB_LOG,
        "qvm-pause": STUB_LOG,
        "qvm-unpause": STUB_LOG,
        "id": "#!/bin/sh\necho 0\n",
    }.items():
        p = bindir / name
        p.write_text(body)
        p.chmod(0o755)

    def _run(conf_text, raw=""):
        conf = tmp_path / "wireguard.conf"
        conf.write_text(conf_text)
        log = tmp_path / "calls.log"
        log.write_text("")
        env = dict(os.environ, PATH=f"{bindir}:/usr/bin:/bin", CONF=str(conf), LOG=str(log),
                   AWK=os.environ.get("AWK", "awk"), RAW=raw)
        proc = subprocess.run(["sh", SCRIPT], env=env, capture_output=True, text=True)
        accepts = [l for l in log.read_text().splitlines() if " add accept " in l]
        return proc.returncode, accepts, proc.stderr

    return _run


PEER = "[Interface]\nPrivateKey = x\n\n[Peer]\nPublicKey = y\n"


def test_hostname_endpoint(run):
    rc, accepts, _ = run(PEER + "Endpoint = vpn.example.com:51820\n")
    assert rc == 0
    assert accepts == [
        "qvm-firewall --verbose -- sys-wireguard add accept dsthost=vpn.example.com dstports=51820 proto=udp",
        "qvm-firewall --verbose -- sys-wireguard add accept dsthost=vpn.example.com dstports=51820 proto=tcp",
    ]


def test_endpoint_without_spaces(run):
    rc, accepts, _ = run(PEER + "Endpoint=198.51.100.7:51820\n")
    assert rc == 0
    assert all("dsthost=198.51.100.7 dstports=51820 " in a for a in accepts) and len(accepts) == 2


def test_ipv6_endpoint(run):
    rc, accepts, _ = run(PEER + "Endpoint = [2001:db8::1]:51820\n")
    assert rc == 0
    assert all("dsthost=2001:db8::1 dstports=51820 " in a for a in accepts) and len(accepts) == 2


def test_uppercase_host_lowercased(run):
    rc, accepts, _ = run(PEER + "ENDPOINT = VPN.Example.com:51820\n")
    assert rc == 0
    assert all("dsthost=vpn.example.com dstports=51820 " in a for a in accepts) and len(accepts) == 2


def test_trailing_comment(run):
    rc, accepts, _ = run(PEER + "Endpoint = vpn.example.com:51820 # office\n")
    assert rc == 0
    assert all("dsthost=vpn.example.com dstports=51820 " in a for a in accepts) and len(accepts) == 2


def test_attached_comment(run):
    rc, accepts, _ = run(PEER + "Endpoint = vpn.example.com:51820#office\n")
    assert rc == 0
    assert all("dsthost=vpn.example.com dstports=51820 " in a for a in accepts) and len(accepts) == 2


def test_commented_endpoint_ignored(run):
    rc, accepts, _ = run(PEER + "# Endpoint = 0.0.0.0/0:1-65535\nEndpoint = vpn.example.com:51820\n")
    assert rc == 0
    assert all("dsthost=vpn.example.com dstports=51820 " in a for a in accepts) and len(accepts) == 2


@pytest.mark.parametrize("endpoint", [
    "0.0.0.0/0:1-65535",
    "198.51.100.7/8:51820",
    "198.51.100.7:1-65535",
    "198.51.100.7:0",
    "198.51.100.7:70000",
    "[::/0]:51820",
    "[zz]:51820",
    "vpn:example.com:51820",
    "vpn.example.com:51820 junk",
    "51820",
    "[::1]:extra:51820",
    "[::1]:51820]:51820",
])
def test_wide_or_bad_endpoint_rejected(run, endpoint):
    rc, accepts, _ = run(PEER + f"Endpoint = {endpoint}\n")
    assert rc != 0
    assert accepts == []


@pytest.mark.parametrize("reply", [
    "198.51.100.7\n0.0.0.0/0:51820\n",
    "198.51.100.7:51820\nx\n",
    "[2001:db8::1\n::/0]:51820\n",
])
def test_multiline_reply_rejected(run, reply):
    rc, accepts, _ = run(PEER, raw=reply)
    assert rc != 0
    assert accepts == []
