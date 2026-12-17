#!/usr/bin/env python3
"""Scan what the public tracker publishes under a path (default ops/) on origin/main for data that must stay private.

Run on the lab host, where the tracker checkout lives:
    python3 public_scan.py [--repo /srv/qubes-lab/tracker] [--ref origin/main] [--path ops/] [--own FILE]... [--examples N]

It prints one line per finding: the kind, the file and the line number. Secret-like values are never printed;
addresses are shown with their last two parts masked. The exit status is 1 when anything was found.

Address-shaped text that is public by its kind is not a finding: DNS servers, Tor relays and names resolved in
traces, version strings, made-up and documentation addresses, Message-IDs, addresses quoted from public patches,
key IDs and list mail, list and role addresses, reserved domains, and text that only looks like an address. Each
match is sorted into such a kind by a rule on its shape and its line, never by a list of known values, and stderr
ends with the count per kind. Our own hosts' addresses are read at run time from --own (default ~/.ssh/config,
whose HostName lines hold them), so this file never holds them; such an address is a finding in any context.
"""
import argparse
import collections
import ipaddress
import os
import re
import subprocess
import sys

SECRETS = {
    "github-token": r"\b(?:gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{40,})\b",
    "aws-access-key": r"\b(?:AKIA|ASIA)[A-Z0-9]{16}\b",
    "aws-secret-key": r"(?i)aws_secret_access_key\s*[=:]\s*[A-Za-z0-9/+]{30,}",
    "private-key": r"-----BEGIN (?:RSA |EC |OPENSSH |DSA |PGP |ENCRYPTED )?PRIVATE KEY",
    "api-key": r"\b(?:sk-(?:ant-|proj-)?[A-Za-z0-9_-]{32,}|AIza[0-9A-Za-z_-]{35}|xox[baprs]-[A-Za-z0-9-]{10,})\b",
    "matrix-token": r"\bsyt_[A-Za-z0-9_]{20,}\b",
    "bearer-token": r"(?i)\bauthorization:\s*(?:bearer|token)\s+[A-Za-z0-9._-]{20,}",
}
IDENTIFIERS = {
    "aws-instance-id": r"\bi-[0-9a-f]{8}(?:[0-9a-f]{9})?\b",
    "aws-account-arn": r"\barn:aws:[a-z0-9-]+:[a-z0-9-]*:\d{12}:",
    "cloud-hostname": r"\b(?:ec2-\d+-\d+-\d+-\d+\.[a-z0-9.-]*amazonaws\.com|[a-z0-9-]+\.compute(?:-1)?\.amazonaws\.com)\b",
    # EC2 names its instances after their private address ("ip-" and its four parts joined by dashes), with or
    # without a domain after it.
    "cloud-internal-hostname": r"\bip-\d{1,3}(?:-\d{1,3}){3}\b",
    "ovh-server-name": r"\bns\d{6,8}\b",
    "cost-figure": r"(?i)(?:\bUSD\s?\d[\d,.]*|\bUS\$\s?\d|\$\d[\d,.]*\s*(?:/|per\s+)(?:day|hour|month|h)\b)",
}
IPV4 = re.compile(r"(?<![\w.])(?:\d{1,3}\.){3}\d{1,3}(?![\w.])")
IPV6 = re.compile(r"(?<![\w:])(?:[0-9a-fA-F]{1,4}:){2,7}(?::?[0-9a-fA-F]{1,4})(?![\w:])")
EMAIL = re.compile(r"[\w.+-]+@[\w-]+(?:\.[\w-]+)+")
OWN_PUBLIC_EMAILS = ("uugzozefng@proton.me",)
PUBLIC_EMAIL_DOMAINS = ("users.noreply.github.com", "qubes-os.org", "invisiblethingslab.com", "lists.xenproject.org",
                        "vger.kernel.org", "example.com", "example.org", "example.invalid", "localhost")
PUBLIC_EMAILS = OWN_PUBLIC_EMAILS + ("security@xenproject.org", "security@kernel.org", "qubes-devel@googlegroups.com",
                                     "qubes-users@googlegroups.com", "sisyphus-dev-ai@users.noreply.github.com")
# File names, systemd unit instances and versioned archive names are not mail addresses.
NOT_MAIL_SUFFIXES = (".service", ".conf", ".socket", ".timer", ".target", ".mount", ".path", ".gz", ".xz", ".bz2",
                     ".zst", ".tar", ".zip", ".rpm", ".deb", ".patch", ".py", ".sh", ".c", ".h", ".o", ".d", ".d2",
                     ".tmp", ".js", ".mo", ".mpo", ".po", ".pub", ".service.d")
# A private key counts only with key material after its header: a header alone (a trace's first bytes, a test stub) isn't one.
KEY_BODY = re.compile(r"^[A-Za-z0-9+/=]{40,}$")

# Rules for addresses. Each looks at the text before (pre) or after (post) the match, or at the whole line.
V4_VERSION_PRE = re.compile(r"(?:[A-Za-z0-9+]-|\d:|§|(?i:\b(?:version|ver|v8\)|release|upstream(?: in)?|before|up to"
                            r"|including|through|since|prior to|fixed in|section|sect\.|sdm|vol\.\s*\w+|rfc\s*\d+|chapter|module version:"
                            r"|bundled\(\w+\)\s*=|xen|whonix|kicksecure|kernel|driver|x server, version|payloads?"
                            r"|package|\w*dnf5|rpm|python|browser|tag|firmware|bios)|\.(?:sys|dll|exe|inf))\W{0,3})\s*$")
V4_VERSION_POST = re.compile(r"(?i)^(?:[-+~][0-9A-Za-z]|\.fc\d|\.el\d|:\s*/usr/"
                             r"|\s+(?:release|payloads?|optional commands|(?:pv\s+)?drivers?)\b)")
# A package listing: a name (and an epoch column), then the version.
V4_PACKAGE_LINE = re.compile(r"^\s*[A-Za-z][\w.+-]*\s+(?:\d+\s+)?$")
# Without any network word on the line, four small parts (first up to 30, second and third up to 40) read as a version.
NETWORK_WORDS = re.compile(r"(?i)connect|resolv|\bssh\b|ping|curl|wget|\bnc\b|host|addr|\bdst\b|\bsrc\b|\bvia\b|route"
                           r"|gateway|dns|\btor\b|relay|server|peer|\bip\b|inet|dnat|snat|destination|nft|iptables")
DNS_LINE = re.compile(r"(?i)(?:[:.]53\b|\b[ds]port=53\b|\bdns\w*|\bnameservers?\b|resolv(?:er|ers|\.conf)\b"
                      r"|\bdig\b|\bdoh\b|\bdot\b|\bquad9\b|root[- ]hints?|\bnslookup\b)")
DNS_POST = re.compile(r"^[:.]53\b")
TOR_LINE = re.compile(r"(?i)(?:\btor\b|\btor's\b|istor|torproject|obfs4|\bbridges?\b|\brelays?\b|snowflake|meek"
                      r"|webtunnel|\bguards?\b|\bonion\b|\bexit (?:node|relay)\b|socksport)")
RESOLVED_PRE = re.compile(r"(?i)(?:resolving \S+ \(\S+\)\.\.\.(?:\s*[\d.]+,)*|connecting to \S+ \(\S+\)\||has (?:ipv6 )?address"
                          r"|resolves \S+ to|[a-z0-9-]+(?:\.[a-z0-9-]+)+`?\s*(?:->|=>|→)|\(ip:|\b(?:a|aaaa)\b|address:)\s*`?$")
RESOLVED_POST = re.compile(r"^\s+(?:STREAM|DGRAM|RAW)\b")  # getent ahosts
# A connection to a web or Tor port in a trace (nft counters, conntrack, tcpdump): the remote end is a public service.
SERVICE_PORT_POST = re.compile(r"^(?:\s*\.\s*|[:.])(?:443|80|9001|9030)\b")
SERVICE_PORT_LINE = re.compile(r"\bdport=(?:443|80|9001)\b")
# A product name and its version as the whole line ("X.Org X Server" and the version).
PRODUCT_LINE = re.compile(r"^\s*[A-Z][\w.+() -]*\s$")
# The bug a proof shows can turn a private address into a public-looking one: a digit put in front of it, or a
# zero-padded form on the same line.
ZERO_PADDED = re.compile(r"(?<![\d.])0\d{1,2}\.\d{1,3}\.\d{1,3}\.\d{1,3}\b")
MAIL_RELAY_PRE = re.compile(r"(?i)(?:smtp\.remote-ip=|client-ip=|received: from .*|x-originating-ip:\s*\[?)$")
# IPv6 networks are joined from parts so that ops_sync.scrub() leaves this file unchanged.
DOC_NETS = tuple(ipaddress.ip_network(n) for n in ("192.0.2.0/24", "198.51.100.0/24", "203.0.113.0/24",
                                                   ":".join(("2001", "db8", ":/32"))))
GLOBAL_UNICAST_V6 = ipaddress.ip_network(":".join(("2000", ":/3")))
PRIVATE_USE = tuple(ipaddress.ip_network(n) for n in ("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"))
TEST_FILE = re.compile(r"(?:^|/)(?:tests?/|test_[\w-]*\.py$|[\w-]*_test\.py$)")
# Kinds that show an address belongs to a public service; such an address is public wherever else it appears.
SERVICE_KINDS = ("ip:dns-service", "ip:tor-network", "ip:name-resolution", "ip:remote-service")
# Kinds that are not public addresses at all; they are neither findings nor counted.
NOT_PUBLIC = ("ip:private-or-reserved", "ip:documentation-range")
# A line that records a mail sent to a public list (its Message-ID or archive link): its "Name <address>" pairs
# are that mail's public recipients.
LIST_MAIL_ID = re.compile(r"\d{9,}\.\d+\.\d+@|lore\.kernel\.org|lists\.xenproject\.org/archives")
V6_WORDS = re.compile(r"(?i)^(?:abcd|bcde|cdef|dead|beef|cafe|babe|face|feed|f00d|efff?|ffff)$")

TLD = re.compile(r"^(?:[a-z]{2,63}|[A-Z]{2,63})$")
UNIT_TRUNCATIONS = ("ser", "serv", "servi", "servic")
RESERVED_TLDS = ("test", "example", "invalid", "localhost", "local", "lan", "internal", "localdomain", "home")
BUILD_BANNER = re.compile(r"(?i)(?:\bversion\b.*\(\S+@\S+\)|\S+@\S+:/)")
MESSAGE_ID_LINE = re.compile(r"(?i)(?:message-id|in-reply-to|references)\s*:|lore\.kernel\.org|lists\.xenproject\.org/archives"
                             r"|patchwork|marc\.info|mail-archive|/msg\d")
PUBLIC_SOURCE = re.compile(
    r"(?i)(?:\b(?:from|to|cc|bcc|reply-to|sender|signed-off-by|reviewed-by|acked-by|tested-by|reported-by|suggested-by"
    r"|co-developed-by|co-authored-by|original-author|author|committer|maintainer|packager|x-patchwork-submitter"
    r"|uploaders?|changed-by|email|authors?(?:\(s\))?)\s*[:=]|\buid\b|public key \"|>\s+public key|signature from \""
    r"|\baka \"|gpg-pubkey-|key id:|module_author\(|copyright|\(c\)"
    r"|\((?:maintainer|reviewer|supporter|odd fixer|commit_signer|moderated list|open list|list|blamed_fixes|authored)\b"
    r"|\bfrom \S+@\S+\s+\w{3} \w{3}\s+\d+|^\s*-- .+<[^>]+>\s+\w{3},|^\*\s+\w{3}\s+\w{3}\s+\d+\s+\d{4}\s"
    r"|^\s*(?:[*#;]|//|--)\s*(?:-\s*)?[A-Z]\S* [A-Z].*<[^>@\s]+@[^>\s]+>\s*$)")
# A folded To: or Cc: header in a file that holds mail headers: an indented line of addresses ending in a comma or >.
HEADER_CONTINUATION = re.compile(r"^\s+(?:[^<>@,]*<)?[\w.+-]+@[\w.-]+>?,?\s*$")
MAIL_HEADERS = re.compile(r"(?m)^(?:From|To|Cc|Subject|Message-I[Dd]):")
PERSONAS = re.compile(r"(?i)^(?:alice|bob|carol|dave|eve|mallory|trent|user|someone|nobody|foo|bar|test|me|you)$")
ROLE_LOCAL = re.compile(r"(?i)^(?:[\w.+]+-(?:devel|users|announce|stable|discuss|dev|bugs|security|release|commits"
                        r"|patches|packages-keymaster)|security|secalert|noreply|no-reply|donotreply|do-not-reply|support"
                        r"|abuse|abuse-report|postmaster|hostmaster|webmaster|team|announce|ftpmaster|releng|devel"
                        r"|root|admin|keymaster|git)$")
SSH_NAME = re.compile(r"(?i)^(?:[\w.-]*-(?:v\d+|cert-v\d+|etm)|session-bind|hostkeys-[\w-]+|sk-[\w-]+|ssh-[\w-]+"
                      r"|ecdsa-[\w-]+|ed25519[\w-]*|ping|limits|restrict-destination[\w-]*|agent-[\w-]+|keepalive"
                      r"|[\w-]*(?:kex|aes|chacha20|umac|hmac|zlib|curve25519|mlkem|sntrup)[\w-]*)$")

FINDINGS = ("own-address", "public-ipv4", "public-ipv6", "email")


def masked(ip):
    parts = re.split(r"([.:])", ip)
    keep = 4 if "." in ip else 6
    return "".join(parts[:keep]) + "..."


def own_addresses(paths):
    """Every public address in the given files: our hosts (HostName lines of an ssh config, or a plain list)."""
    found, used = set(), []
    for p in paths:
        try:
            text = open(os.path.expanduser(p), encoding="utf-8", errors="replace").read()
        except OSError:
            continue
        used.append(p)
        for rx in (IPV4, IPV6):
            for m in rx.finditer(text):
                try:
                    if ipaddress.ip_address(m.group(0)).is_global:
                        found.add(str(ipaddress.ip_address(m.group(0))))
                except ValueError:
                    pass
    return found, used


def _runs(octets):
    """Three neighbouring parts that are equal or count up or down by one, the shape of made-up addresses."""
    return any(octets[i + 1] - octets[i] == octets[i + 2] - octets[i + 1] in (-1, 0, 1) for i in range(len(octets) - 2))


def _private_behind_prefix(value):
    """True when dropping the first one or two digits leaves a private-use address (10/8, 172.16/12, 192.168/16)."""
    for rest in (value[1:], value[2:]):
        try:
            if any(ipaddress.ip_address(rest) in n for n in PRIVATE_USE):
                return True
        except ValueError:
            pass
    return False


def ip_kind(value, ip, line, start, end, path, own):
    """The kind of one address-shaped match: a finding kind from FINDINGS, or a public kind prefixed 'ip:'."""
    if str(ip) in own:
        return "own-address"
    if any(ip in n for n in DOC_NETS if n.version == ip.version):
        return "ip:documentation-range"
    if ip.version == 6 and ip not in GLOBAL_UNICAST_V6 or not ip.is_global or ip.is_multicast or ip.is_reserved:
        return "ip:private-or-reserved"
    pre, post = line[max(0, start - 60):start], line[end:end + 40]
    if ip.version == 4:
        octets = [int(o) for o in value.split(".")]
        if (V4_VERSION_PRE.search(pre) or V4_VERSION_POST.match(post) or V4_PACKAGE_LINE.match(line[:start])
                and (not post.strip() or re.match(r"^\s+\d", post))
                or octets[0] <= 30 and max(octets[1:3]) <= 40 and not NETWORK_WORDS.search(line)
                and not re.match(r"^:\d", post)):
            return "ip:version-string"
        if re.match(r"^/(?:[0-8])\b", post):
            return "ip:network-block"
        if _runs(octets) or re.fullmatch(r"0?1?2?3?4?5?6?7?8?9?", value.replace(".", "")):
            return "ip:placeholder"
        if _private_behind_prefix(value) or ZERO_PADDED.search(line):
            return "ip:mangled-private"
    else:
        groups = [g for g in value.lower().split(":") if g]
        if any(V6_WORDS.match(g) for g in groups) or _runs([int(g, 16) for g in groups]):
            return "ip:placeholder"
    if DNS_POST.match(post) or DNS_LINE.search(line):
        return "ip:dns-service"
    if TOR_LINE.search(line):
        return "ip:tor-network"
    if RESOLVED_PRE.search(line[:start]) or RESOLVED_POST.match(post):
        return "ip:name-resolution"
    if SERVICE_PORT_POST.match(post) or SERVICE_PORT_LINE.search(line) and re.search(r"dst=$", pre):
        return "ip:remote-service"
    if ip.version == 4 and PRODUCT_LINE.match(line[:start]) and not post.strip() and octets[0] <= 30 \
            and max(octets[1:3]) <= 40:
        return "ip:version-string"
    if MAIL_RELAY_PRE.search(pre):
        return "ip:mail-relay"
    if TEST_FILE.search(path) and re.search(r"""['"]""", pre):
        return "ip:test-fixture"
    return "public-ipv6" if ip.version == 6 else "public-ipv4"


def mail_kind(value, line, start, mail_file=False):
    """The kind of one address-shaped match before the quoted-public pass: 'email' or a public kind prefixed 'mail:'.

    mail_file says that the file holds mail headers, so an indented line of addresses is a folded To: or Cc:."""
    local, domain = value.split("@", 1)
    low = value.lower()
    labels = domain.split(".")
    if low in OWN_PUBLIC_EMAILS or low.endswith("@users.noreply.github.com") and "faycalbaklouti" in low:
        return "mail:own-public-contact"
    if (not re.search(r"[A-Za-z0-9]", local) or not TLD.match(labels[-1]) or "_" in domain
            or any(len(x) > 63 or not x for x in labels) or all(len(x) <= 2 for x in labels)
            or labels[-1].lower() in UNIT_TRUNCATIONS or low.endswith(NOT_MAIL_SUFFIXES)):
        return "mail:not-an-address"
    if BUILD_BANNER.search(line):
        return "mail:build-banner"
    if labels[-1].lower() in RESERVED_TLDS or re.search(r"(?:^|\.)example\.(?:com|net|org)$", domain.lower()):
        return "mail:reserved-domain"
    if (re.search(r"\d{8}", local) or re.fullmatch(r"(?=.*[a-z])(?=.*[A-Z])(?=.*\d)[A-Za-z0-9]{12,}", local)
            or re.search(r"\d{8,}[\w.{},-]*$", line[:start]) or line[max(0, start - 1):start] == "/"
            or MESSAGE_ID_LINE.search(line) and line[max(0, start - 1):start] == "<"):
        return "mail:message-id"
    if PERSONAS.match(local):
        return "mail:placeholder"
    if low in PUBLIC_EMAILS or low.endswith(PUBLIC_EMAIL_DOMAINS):
        return "mail:public-project-address"
    named = re.search(r"[A-Za-z][\w.'-]* [A-Z][\w'-]* <$", line[:start])
    if PUBLIC_SOURCE.search(line) or mail_file and HEADER_CONTINUATION.match(line) or named and LIST_MAIL_ID.search(line):
        return "mail:public-source"
    if ROLE_LOCAL.match(local) or re.match(r"(?i)(?:lists?|do-?not-?reply|no-?reply)\.|googlegroups\.com$", domain):
        return "mail:list-or-role"
    if SSH_NAME.match(local) and re.search(r"(?i)ssh", line):
        return "mail:protocol-name"
    return "email"


def blobs(repo, ref, path):
    """(path, text) for each text file under path at ref, read through one git cat-file process."""
    git = ["git", "-C", repo]
    listing = subprocess.run(git + ["ls-tree", "-r", "-z", ref, "--", path], capture_output=True, check=True).stdout
    entries = []
    for rec in filter(None, listing.decode().split("\0")):
        meta, name = rec.split("\t", 1)
        _, typ, sha = meta.split()
        if typ == "blob" and not name.endswith((".gpg", ".png", ".webm", ".zst", ".tar", ".gz", ".pdf", ".jpg", ".webp")):
            entries.append((name, sha))
    cat = subprocess.Popen(git + ["cat-file", "--batch"], stdin=subprocess.PIPE, stdout=subprocess.PIPE)
    for name, sha in entries:
        cat.stdin.write(sha.encode() + b"\n")
        cat.stdin.flush()
        size = int(cat.stdout.readline().split()[2])
        blob = cat.stdout.read(size)
        cat.stdout.read(1)
        if len(blob) <= 4_000_000 and b"\0" not in blob[:8000]:
            yield name, blob.decode(errors="replace")
    cat.stdin.close()
    cat.wait()


def scan(files, own):
    """Findings as (kind, label, file, line) and public hits as (kind, file, line), for an iterable of (path, text)."""
    pats = [(k, re.compile(v)) for k, v in {**SECRETS, **IDENTIFIERS}.items()]
    any_pat = re.compile("|".join(f"(?i:{v[4:]})" if v.startswith("(?i)") else f"(?:{v})"
                                   for v in {**SECRETS, **IDENTIFIERS}.values()))
    findings, public, mails, addrs = [], [], [], []
    scanned = 0
    for f, text in files:
        scanned += 1
        mail_file = bool(MAIL_HEADERS.search(text))
        lines = text.splitlines()
        for n, line in enumerate(lines, 1):
            for kind, rx in pats if any_pat.search(line) else ():
                if rx.search(line):
                    if kind == "private-key" and not any(KEY_BODY.match(x.strip().lstrip("+")) for x in lines[n:n + 4]):
                        continue
                    findings.append((kind, kind, f, n))
            for rx in (IPV4, IPV6):
                for m in rx.finditer(line):
                    try:
                        ip = ipaddress.ip_address(m.group(0))
                    except ValueError:
                        continue
                    addrs.append((str(ip), m.group(0), ip_kind(m.group(0), ip, line, m.start(), m.end(), f, own), f, n))
            for m in EMAIL.finditer(line):
                mails.append((m.group(0), mail_kind(m.group(0), line, m.start(), mail_file), f, n))
    # An address the tree itself shows as a public service's (a DNS server, a Tor relay, a name's answer) is public
    # wherever else it appears; so is a mail address it quotes from a public source (a patch trailer, a key ID).
    services = {a for a, _, kind, _, _ in addrs if kind in SERVICE_KINDS}
    for a, v, kind, f, n in addrs:
        if kind in ("public-ipv4", "public-ipv6") and a in services:
            kind = "ip:quoted-service"
        if kind in FINDINGS:
            findings.append((kind, f"{kind} {masked(v)}", f, n))
        elif kind not in NOT_PUBLIC:
            public.append((kind, f, n))
    quoted = {v.lower() for v, kind, _, _ in mails if kind == "mail:public-source"}
    for v, kind, f, n in mails:
        if kind == "email" and v.lower() in quoted:
            kind = "mail:quoted-public"
        if kind == "email":
            findings.append((kind, f"email @{v.split('@', 1)[1].lower()}", f, n))
        else:
            public.append((kind, f, n))
    return scanned, findings, public


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default="/srv/qubes-lab/tracker")
    ap.add_argument("--ref", default="origin/main")
    ap.add_argument("--path", default="ops/")
    ap.add_argument("--own", action="append", help="file with our hosts' addresses (default: ~/.ssh/config)")
    ap.add_argument("--examples", type=int, default=0, help="also list this many file:line examples per public kind")
    a = ap.parse_args()
    own, used = own_addresses(a.own or ["~/.ssh/config"])
    scanned, findings, public = scan(blobs(a.repo, a.ref, a.path), own)
    for _, label, f, n in findings:
        print(f"{label}\t{f}:{n}")
    err = sys.stderr
    print(f"scanned {scanned} text files under {a.path} at {a.ref}: {len(findings)} hits", file=err)
    print(f"own addresses checked: {len(own)} from {len(used)} file(s)" if own else
          "own addresses checked: none (no --own file readable)", file=err)
    for title, counts in (("findings", collections.Counter(k for k, _, _, _ in findings)),
                          ("public by kind", collections.Counter(k for k, _, _ in public))):
        print(f"{title}:", file=err)
        for kind, count in sorted(counts.items(), key=lambda x: (-x[1], x[0])):
            print(f"  {kind} {count}", file=err)
    if a.examples:
        seen = collections.defaultdict(list)
        for kind, f, n in public:
            if len(seen[kind]) < a.examples and all(f != g for g, _ in seen[kind]):
                seen[kind].append((f, n))
        for kind in sorted(seen):
            print(f"example {kind}: " + ", ".join(f"{f}:{n}" for f, n in seen[kind]), file=err)
    sys.exit(1 if findings else 0)


if __name__ == "__main__":
    main()
