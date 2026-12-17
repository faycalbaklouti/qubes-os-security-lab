#!/usr/bin/env python3
"""Scan what the public tracker publishes under a path (default ops/) on origin/main for data that must stay private.

Run on the lab host, where the tracker checkout lives:
    python3 public_scan.py [--repo /srv/qubes-lab/tracker] [--ref origin/main] [--path ops/]

It prints one line per hit: the kind of hit, the file and the line number. Secret-like values are never printed;
addresses are shown with their last two parts masked. The exit status is 1 when anything was found.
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
    "ovh-server-name": r"\bns\d{6,8}\b",
    "cost-figure": r"(?i)(?:\bUSD\s?\d[\d,.]*|\bUS\$\s?\d|\$\d[\d,.]*\s*(?:/|per\s+)(?:day|hour|month|h)\b)",
}
IPV4 = re.compile(r"(?<![\w.])(?:\d{1,3}\.){3}\d{1,3}(?![\w.])")
IPV6 = re.compile(r"(?<![\w:])(?:[0-9a-fA-F]{1,4}:){2,7}(?::?[0-9a-fA-F]{1,4})(?![\w:])")
EMAIL = re.compile(r"[\w.+-]+@[\w-]+(?:\.[\w-]+)+")
PUBLIC_EMAIL_DOMAINS = ("users.noreply.github.com", "qubes-os.org", "invisiblethingslab.com", "lists.xenproject.org",
                        "vger.kernel.org", "example.com", "example.org", "example.invalid", "localhost")
PUBLIC_EMAILS = ("uugzozefng@proton.me", "security@xenproject.org", "security@kernel.org", "qubes-devel@googlegroups.com",
                 "qubes-users@googlegroups.com", "sisyphus-dev-ai@users.noreply.github.com")
# Systemd unit instances and versioned archive names are not mail addresses.
NOT_MAIL_SUFFIXES = (".service", ".conf", ".socket", ".timer", ".target", ".mount", ".path", ".gz", ".xz", ".bz2",
                     ".zst", ".tar", ".zip", ".rpm", ".deb", ".patch", ".py", ".sh")
# Values that look like addresses but are public and reviewed, with the reason. Matched exactly;
# joined from parts so ops_sync.scrub() leaves this file unchanged when staging it as the push gate.
ALLOWED_VALUES = {
    ".".join(("4", "14", "2", "1")): "an RPM version number in the qubes-rpm repository guide",
    ".".join(("52", "1", "2", "3")): "a made-up address in the style checker's own leak-detector tests",
    "::".join(("abcd:efff", "1")): "the test address of Qubes' own upstream tests (qubes/tests/vm/mix/net.py) and patches to them",
    "::".join(("0000:0000", "a")): "a device identifier in a qubesd device-matrix log, not an address",
}
# A private key counts only with key material after its header: a header alone (a trace's first bytes, a test stub) isn't one.
KEY_BODY = re.compile(r"^[A-Za-z0-9+/=]{40,}$")


def masked(ip):
    parts = re.split(r"([.:])", ip)
    keep = 4 if "." in ip else 6
    return "".join(parts[:keep]) + "..."


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default="/srv/qubes-lab/tracker")
    ap.add_argument("--ref", default="origin/main")
    ap.add_argument("--path", default="ops/")
    a = ap.parse_args()
    git = ["git", "-C", a.repo]
    files = subprocess.run(git + ["ls-tree", "-r", "-z", "--name-only", a.ref, "--", a.path],
                           capture_output=True, check=True).stdout.decode().split("\0")
    pats = [(k, re.compile(v)) for k, v in {**SECRETS, **IDENTIFIERS}.items()]
    hits = 0
    scanned = 0
    for f in filter(None, files):
        if f.endswith((".gpg", ".png", ".webm", ".zst", ".tar", ".gz", ".pdf", ".jpg", ".webp")):
            continue
        blob = subprocess.run(git + ["show", f"{a.ref}:{f}"], capture_output=True).stdout
        if len(blob) > 4_000_000 or b"\0" in blob[:8000]:
            continue
        scanned += 1
        lines = blob.decode(errors="replace").splitlines()
        for n, line in enumerate(lines, 1):
            for kind, rx in pats:
                if rx.search(line):
                    if kind == "private-key" and not any(KEY_BODY.match(x.strip().lstrip("+")) for x in lines[n:n + 4]):
                        continue
                    hits += 1
                    print(f"{kind}\t{f}:{n}")
            for m in IPV4.finditer(line):
                try:
                    ip = ipaddress.ip_address(m.group(0))
                except ValueError:
                    continue
                if ip.is_global and m.group(0) not in ALLOWED_VALUES:
                    hits += 1
                    print(f"public-ipv4 {masked(m.group(0))}\t{f}:{n}")
            for m in IPV6.finditer(line):
                try:
                    ip = ipaddress.ip_address(m.group(0))
                except ValueError:
                    continue
                if ip.is_global and m.group(0).lower() not in ALLOWED_VALUES:
                    hits += 1
                    print(f"public-ipv6 {masked(m.group(0))}\t{f}:{n}")
            for m in EMAIL.finditer(line):
                e = m.group(0).lower()
                if e in PUBLIC_EMAILS or e.endswith(PUBLIC_EMAIL_DOMAINS) or e.endswith(NOT_MAIL_SUFFIXES):
                    continue
                hits += 1
                print(f"email @{e.split('@', 1)[1]}\t{f}:{n}")
    print(f"scanned {scanned} text files under {a.path} at {a.ref}: {hits} hits", file=sys.stderr)
    sys.exit(1 if hits else 0)


if __name__ == "__main__":
    main()
