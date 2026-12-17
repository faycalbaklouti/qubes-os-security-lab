"""One case per kind of public_scan.py. Run: python3 -m pytest -q test_public_scan.py

Every address is joined from parts, so ops_sync.scrub() leaves this file unchanged when it is published.
"""
import ipaddress

import pytest

import public_scan as ps

D, A = ".", "@"
OWN = D.join(("23", "94", "17", "201"))  # stands for one of our hosts, as --own would load it
PUBLIC = D.join(("140", "82", "121", "4"))


def ip(line, value, path="docs/x.md", own=frozenset()):
    start = line.index(value)
    return ps.ip_kind(value, ipaddress.ip_address(value), line, start, start + len(value), path, own)


def kinds(files, own=frozenset()):
    _, findings, public = ps.scan(files, set(own))
    return sorted(k for k, _, _, _ in findings), sorted(k for k, _, _ in public)


@pytest.mark.parametrize("line, value, kind", [
    ("nc -u " + D.join(("8", "8", "8", "8")) + " 53", D.join(("8", "8", "8", "8")), "ip:placeholder"),
    ("udp src=10.137.0.18 dst=" + D.join(("192", "5", "5", "241")) + " sport=1 dport=53", D.join(("192", "5", "5", "241")),
     "ip:dns-service"),
    ('curl check: {"IsTor":true,"IP":"' + D.join(("185", "220", "101", "8")) + '"}', D.join(("185", "220", "101", "8")),
     "ip:tor-network"),
    ("Resolving github.com (github.com)... " + PUBLIC, PUBLIC, "ip:name-resolution"),
    ("Connecting to github.com (github.com)|" + PUBLIC + "|:443... connected.", PUBLIC, "ip:name-resolution"),
    ("Resolving release-assets.githubusercontent.com (release-assets.githubusercontent.com)... "
     + D.join(("185", "199", "109", "133")) + ", " + PUBLIC, PUBLIC, "ip:name-resolution"),
    ("    tcp . " + PUBLIC + " . 443 counter packets 2 bytes 104 }", PUBLIC, "ip:remote-service"),
    ("X.Org X Server " + D.join(("1", "21", "1", "23")), D.join(("1", "21", "1", "23")), "ip:version-string"),
    ("alsa-lib through " + D.join(("1", "2", "16", "1")) + " computes src", D.join(("1", "2", "16", "1")),
     "ip:version-string"),
    ("arc=none smtp.remote-ip=" + D.join(("158", "120", "83", "83")), D.join(("158", "120", "83", "83")), "ip:mail-relay"),
    ("dnf5-" + D.join(("5", "2", "18", "0")) + "-3.fc42.x86_64", D.join(("5", "2", "18", "0")), "ip:version-string"),
    ("Real socat " + D.join(("1", "8", "0", "0")) + " and others", D.join(("1", "8", "0", "0")), "ip:version-string"),
    ("split into " + D.join(("128", "0", "0", "0")) + "/1 rules", D.join(("128", "0", "0", "0")), "ip:network-block"),
    ("drop " + D.join(("123", "45", "67", "89")) + "/32", D.join(("123", "45", "67", "89")), "ip:placeholder"),
    ("Bridge rewrite gives `" + D.join(("210", "137", "0", "8")) + "`", D.join(("210", "137", "0", "8")),
     "ip:mangled-private"),
    ("see " + D.join(("203", "0", "113", "7")), D.join(("203", "0", "113", "7")), "ip:documentation-range"),
    ("inet " + D.join(("224", "0", "0", "1")), D.join(("224", "0", "0", "1")), "ip:private-or-reserved"),
    ("ssh root@" + PUBLIC, PUBLIC, "public-ipv4"),
])
def test_ipv4_kinds(line, value, kind):
    assert ip(line, value) == kind


def test_ipv6_kinds():
    placeholder = ":".join(("2000", "1", "2", "3", "4", "5", "6", "abcd"))
    real = ":".join(("2a01", "4f8", "c17", "b8f")) + "::2"
    assert ip("addr " + placeholder, placeholder) == "ip:placeholder"
    assert ip("ping -6 " + real, real) == "public-ipv6"


def test_test_fixture():
    assert ip('    rules = [("tcp", "' + PUBLIC + '", 443)]', PUBLIC, path="tests/test_fw.py") == "ip:test-fixture"


def test_own_address_fails_in_every_context():
    own = {OWN}
    for line in ("ssh root@" + OWN, "nameserver " + OWN, "Resolving lab (lab)... " + OWN, "xen " + OWN + "-1"):
        assert ip(line, OWN, own=own) == "own-address"


def test_own_addresses_read_from_an_ssh_config(tmp_path):
    cfg = tmp_path / "config"
    cfg.write_text("Host lab\n    HostName " + OWN + "\nHost inner\n    HostName " + D.join(("10", "1", "2", "3")) + "\n")
    assert ps.own_addresses([str(cfg), str(tmp_path / "missing")]) == ({OWN}, [str(cfg)])


def test_own_address_is_not_made_public_by_the_service_pass():
    files = [("a.log", "Resolving mirror.example.net (mirror.example.net)... " + OWN + "\n"), ("b.md", "host " + OWN + "\n")]
    findings, _ = kinds(files, own={OWN})
    assert findings == ["own-address", "own-address"]


def test_service_address_is_public_elsewhere():
    files = [("a.log", "Resolving github.com (github.com)... " + PUBLIC + "\n"), ("b.md", "pinned " + PUBLIC + " once\n")]
    findings, public = kinds(files)
    assert findings == [] and public == ["ip:name-resolution", "ip:quoted-service"]


@pytest.mark.parametrize("line, value, kind", [
    ("contact: uugzozefng" + A + "proton" + D + "me", "uugzozefng" + A + "proton" + D + "me", "mail:own-public-contact"),
    ("Signed-off-by: Jane Doe <jane" + A + "corp" + D + "com>", "jane" + A + "corp" + D + "com", "mail:public-source"),
    ("  uid  Jane Doe <jane" + A + "corp" + D + "com>", "jane" + A + "corp" + D + "com", "mail:public-source"),
    ("Cc: qemu-stable" + A + "nongnu" + D + "org", "qemu-stable" + A + "nongnu" + D + "org", "mail:public-source"),
    ("initialised: dm-devel" + A + "lists" + D + "linux" + D + "dev", "dm-devel" + A + "lists" + D + "linux" + D + "dev",
     "mail:list-or-role"),
    ("lore: /all/179702194587" + D + "2145632" + A + "proton" + D + "me/", "179702194587" + D + "2145632" + A + "proton" + D + "me",
     "mail:message-id"),
    ('--quick-gen-key "Vault <vault' + A + 'e2e' + D + 'test>"', "vault" + A + "e2e" + D + "test", "mail:reserved-domain"),
    ("(XEN) Xen version 4.19 (ubuntu" + A + "ec2" + D + "internal) (gcc", "ubuntu" + A + "ec2" + D + "internal",
     "mail:build-banner"),
    ("main" + A + "GLIBC_2" + D + "2" + D + "5", "main" + A + "GLIBC_2" + D + "2" + D + "5", "mail:not-an-address"),
    ("Starting systemd-fsck" + A + "dev-xvdb" + D + "ser\u2026", "systemd-fsck" + A + "dev-xvdb" + D + "ser", "mail:not-an-address"),
    ("`session-bind" + A + "openssh" + D + "com` in ssh-agent", "session-bind" + A + "openssh" + D + "com", "mail:protocol-name"),
    ("returns the UPN (`alice" + A + "outlook" + D + "com`)", "alice" + A + "outlook" + D + "com", "mail:placeholder"),
    ("| kit | `Jane Doe <jane" + A + "corp" + D + "com>` | `<179702565712.2219494.57772817@proton" + D + "me>` |",
     "jane" + A + "corp" + D + "com", "mail:public-source"),
    ("we mailed jane" + A + "corp" + D + "com about it", "jane" + A + "corp" + D + "com", "email"),
])
def test_mail_kinds(line, value, kind):
    assert ps.mail_kind(value, line, line.index(value)) == kind


def test_folded_header_in_a_mail_file():
    addr = "jane" + A + "corp" + D + "com"
    assert ps.mail_kind(addr, "    Jane Doe <" + addr + ">,", 14, mail_file=True) == "mail:public-source"
    assert ps.mail_kind(addr, "    Jane Doe <" + addr + ">,", 14, mail_file=False) == "email"


def test_quoted_address_is_public_elsewhere():
    addr = "jane" + A + "corp" + D + "com"
    files = [("p.patch", "Signed-off-by: Jane Doe <" + addr + ">\n"), ("n.md", "sent to " + addr + "\n")]
    assert kinds(files) == ([], ["mail:public-source", "mail:quoted-public"])


def test_identifiers_still_fail():
    host = "ip-" + "-".join(("10", "77", "1", "9"))
    findings, _ = kinds([("w/run-info.txt", "hostname: " + host + "\n")])
    assert findings == ["cloud-internal-hostname"]
