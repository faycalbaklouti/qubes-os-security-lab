#!/usr/bin/env python3
"""Scan what the public tracker publishes under a path (default ops/) on origin/main for data that must stay private.

Run on the lab host, where the tracker checkout lives:
    python3 public_scan.py [--repo /srv/qubes-lab/tracker] [--ref origin/main] [--path ops/] [--base COMMIT]
                           [--own-pattern-stdin]

It prints one line per hit: the kind of hit, the file and the line number, never the value. The exit status is 1
when anything was found and 2 when the scan could not finish (a git error, a short read, no file under the path),
so that a scan that didn't run is never taken for a clean tree. With --base it reads only the files that the ref
adds or changes against that commit, and with --own-pattern-stdin it also reports, as own-address, what a pattern
of our own addresses read from stdin finds. work_sync.py scans a push to work/ that way, so that our addresses are
never in a command line or a file.
"""
import argparse
import ipaddress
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
    # EC2's own host names carry the private address, bare (a shell prompt) or qualified, also right after a regex
    # escape such as \b, as ops_sync._exact_rx() allows, and with the dashes escaped as re.escape() writes them.
    # ops_sync.scrub() uses this rule, so whatever the scrub leaves is what this scan finds.
    "aws-internal-hostname": r"(?i)(?:(?<![a-z0-9])|(?<=\\[a-z]))ip\\*-\d{1,3}(?:\\*-\d{1,3}){3}"
                             r"(?:(?:\.[a-z0-9-]+)*\.(?:internal|amazonaws\.com))?(?![a-z0-9])",
    "ovh-server-name": r"\bns\d{6,8}\b",
    "cost-figure": r"(?i)(?:\bUSD\s?\d[\d,.]*|\bUS\$\s?\d|\$\d[\d,.]*\s*(?:/|per\s+)(?:day|hour|month|h)\b)",
}
# The dots can be escaped as in a regex literal, and a backslash escape (\b, \n) can come just before. A period
# after the address ends a sentence; a dot followed by more text (a version's .fc41) means it isn't an address.
IPV4 = re.compile(r"(?:(?<![\w.\\])|(?<=\\[A-Za-z]))(?:\d{1,3}\\*\.){3}\d{1,3}(?!\w|\\*\.\w)")
# Global unicast, whose first group runs from 2000 to 3fff, in any compressed form, also right after a backslash escape;
# a colon after it ends the address unless a group or another colon follows. The four-digit first group keeps code
# such as a slice x[1::2] out.
IPV6 = re.compile(r"(?:(?<![\w:.\\])|(?<=\\[A-Za-z]))[23][0-9A-Fa-f]{3}(?::[0-9A-Fa-f]{0,4}){1,7}(?![\w]|:(?:[0-9A-Fa-f]|:))")
EMAIL = re.compile(r"[\w.+-]+@[\w-]+(?:\.[\w-]+)+")
PUBLIC_EMAIL_DOMAINS = ("users.noreply.github.com", "qubes-os.org", "invisiblethingslab.com", "lists.xenproject.org",
                        "vger.kernel.org", "example.com", "example.org", "example.invalid", "localhost")
PUBLIC_EMAILS = ("uugzozefng@proton.me", "security@xenproject.org", "security@kernel.org", "qubes-devel@googlegroups.com",
                 "qubes-users@googlegroups.com", "sisyphus-dev-ai@users.noreply.github.com",
                 # a coding tool's bot, in the co-author trailer that the style checker's tests reject
                 "clio-agent@sisyphuslabs.ai")
# Systemd unit instances and versioned archive names are not mail addresses. Suffixes that are also top-level
# domains (.sh, .py, .zip, .target) are not listed, so a name ending in one of them counts as an address.
NOT_MAIL_SUFFIXES = (".service", ".conf", ".socket", ".timer", ".mount", ".path", ".gz", ".xz", ".bz2",
                     ".zst", ".tar", ".rpm", ".deb", ".patch")
# Well-known public DNS resolvers, in the forms that DNS-leak traces name them. They belong to no host of ours, so
# this scan never reports them and the work/ scrub keeps them (work_sync.py sends them to the lab host). Joined from
# parts, like ALLOWED_VALUES below.
RESOLVERS = frozenset(map(ipaddress.ip_address, (
    ".".join(("1", "1", "1", "1")), ".".join(("1", "0", "0", "1")),  # Cloudflare
    ":".join(("2606", "4700", "4700", "", "1111")), ":".join(("2606", "4700", "4700", "", "1001")),
    ".".join(("8", "8", "8", "8")), ".".join(("8", "8", "4", "4")),  # Google
    ":".join(("2001", "4860", "4860", "", "8888")), ":".join(("2001", "4860", "4860", "", "8844")),
    ".".join(("9", "9", "9", "9")), ":".join(("2620", "fe", "", "fe")), ":".join(("2620", "fe", "", "9")),  # Quad9
)))
# Values that look like addresses but are public and reviewed, with the reason. Matched exactly;
# joined from parts so ops_sync.scrub() leaves this file unchanged when staging it as the push gate.
ALLOWED_VALUES = {
    ".".join(("4", "14", "2", "1")): "an RPM version number in the qubes-rpm repository guide",
    ".".join(("52", "1", "2", "3")): "a made-up address in the style checker's own leak-detector tests",
    "::".join(("abcd:efff", "1")): "the test address of Qubes' own upstream tests (qubes/tests/vm/mix/net.py) and patches to them",
    "::".join(("0000:0000", "a")): "a device identifier in a qubesd device-matrix log, not an address",
    ".".join(("4", "19", "6", "1")): "a Xen version number in the style checker's tests, not an address",
}
# A private key counts only with key material after its header: a header alone (a trace's first bytes, a test stub) isn't one.
# The material can follow on the same line after escaped newlines (a JSON string) or on the next lines, diff lines too.
KEY_BODY = re.compile(r"^[A-Za-z0-9+/=]{40,}$")
KEY_SEP = re.compile(r"(?:\\[nrt]|[\s\"'`,;])+")
SKIP_EXT = (".gpg", ".png", ".webm", ".zst", ".tar", ".gz", ".pdf", ".jpg", ".webp")
MAX_BLOB = 4_000_000


def key_material(rest, following):
    """Whether key material follows a private-key header, on the same line or on one of the next ones."""
    return (any(KEY_BODY.match(x) for x in KEY_SEP.split(rest))
            or any(KEY_BODY.match(x.strip().lstrip("+-").strip().strip("\"',")) for x in following))


def public_mail(e):
    """A published address, an address at a public domain or a subdomain of one, or a file name like a unit's."""
    dom = e.rsplit("@", 1)[1]
    return (e in PUBLIC_EMAILS or e.endswith(NOT_MAIL_SUFFIXES)
            or any(dom == d or dom.endswith("." + d) for d in PUBLIC_EMAIL_DOMAINS))


def fail(why):
    print(f"public_scan: the scan did not finish: {why}", file=sys.stderr)
    sys.exit(2)


def changed(git, base, ref, path):
    """The files under path that ref adds or changes against base. diff-tree finds no renames unless asked (-M), so a
    file renamed in between counts as added."""
    diff = subprocess.run(git + ["diff-tree", "-r", "-z", "--name-only", "--diff-filter=AMT", base, ref, "--", path],
                          capture_output=True)
    if diff.returncode:
        fail(f"git diff-tree exited {diff.returncode}")
    return set(filter(None, diff.stdout.decode().split("\0")))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default="/srv/qubes-lab/tracker")
    ap.add_argument("--ref", default="origin/main")
    ap.add_argument("--path", default="ops/")
    ap.add_argument("--base", help="read only the files that --ref adds or changes against this commit")
    ap.add_argument("--own-pattern-stdin", action="store_true",
                    help="also report what a pattern of our own addresses, read from stdin, finds")
    a = ap.parse_args()
    own = sys.stdin.read().strip() if a.own_pattern_stdin else None
    if a.own_pattern_stdin and not own:
        fail("no pattern of our own addresses on stdin")
    git = ["git", "-C", a.repo]
    tree = subprocess.run(git + ["ls-tree", "-r", "-z", "-l", a.ref, "--", a.path], capture_output=True)
    if tree.returncode:
        fail(f"git ls-tree exited {tree.returncode}")
    entries = list(filter(None, tree.stdout.decode().split("\0")))
    if a.base is not None:
        if not entries:
            fail(f"no file under {a.path} at {a.ref}")
        new = changed(git, a.base, a.ref, a.path)
        entries = [e for e in entries if e.split("\t", 1)[1] in new]
    pats = [(k, re.compile(v)) for k, v in {**SECRETS, **IDENTIFIERS}.items()]
    if own:
        pats.append(("own-address", re.compile(own)))
    hits = scanned = binary = 0
    for entry in entries:
        meta, f = entry.split("\t", 1)
        _mode, otype, oid, size = meta.split()
        if otype != "blob" or f.endswith(SKIP_EXT):
            continue
        if int(size) > MAX_BLOB:
            hits += 1
            print(f"unscanned-large\t{f}")
            continue
        show = subprocess.run(git + ["cat-file", "blob", oid], capture_output=True)
        if show.returncode or len(show.stdout) != int(size):
            fail(f"{f} could not be read in full")
        blob = show.stdout
        if b"\0" in blob[:8000]:
            binary += 1
            continue
        scanned += 1
        lines = blob.decode(errors="replace").splitlines()
        for n, line in enumerate(lines, 1):
            for kind, rx in pats:
                m = rx.search(line)
                if m and (kind != "private-key" or key_material(line[m.end():], lines[n:n + 4])):
                    hits += 1
                    print(f"{kind}\t{f}:{n}")
            for kind, rx in (("public-ipv4", IPV4), ("public-ipv6", IPV6)):
                for m in rx.finditer(line):
                    value = re.sub(r"\\+\.", ".", m.group(0)).lower()
                    if value.endswith(":::") or (value.endswith(":") and not value.endswith("::")):
                        value = value[:-1]
                    try:
                        ip = ipaddress.ip_address(value)
                    except ValueError:
                        continue
                    # A multicast group address identifies no host.
                    if ip.is_global and not ip.is_multicast and value not in ALLOWED_VALUES and ip not in RESOLVERS:
                        hits += 1
                        print(f"{kind}\t{f}:{n}")
            for m in EMAIL.finditer(line):
                if not public_mail(m.group(0).lower()):
                    hits += 1
                    print(f"email\t{f}:{n}")
    if not scanned and a.base is None:
        fail(f"no text file under {a.path} at {a.ref}")
    note = f", {binary} binary files not read" if binary else ""
    # The hit lines must be out before the summary says the scan finished: a flush that fails goes through fail().
    sys.stdout.flush()
    print(f"scanned {scanned} text files under {a.path} at {a.ref}: {hits} hits{note}", file=sys.stderr)
    sys.exit(1 if hits else 0)


if __name__ == "__main__":
    try:
        main()
    except Exception as e:  # a crash is a scan that didn't run, never a clean tree
        fail(type(e).__name__)
