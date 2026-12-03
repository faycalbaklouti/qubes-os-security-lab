#!/usr/bin/env python3
"""Scan staged and outgoing file contents; never print matched secret values."""

from pathlib import Path
import re
import subprocess
import sys


ROOT = Path(__file__).resolve().parents[2]
PATTERNS = {
    "aws-access-key": rb"(?:AKIA|ASIA)[0-9A-Z]{16}",
    "github-pat": rb"(?:github_pat_|gh[pousr]_)[A-Za-z0-9_]{20,}",
    "private-key-pem": rb"-----BEGIN (?:OPENSSH|RSA|EC|DSA|[A-Z0-9 ]+) PRIVATE KEY-----",
    "authorization-header": rb"(?i)Authorization:\s*(?:Bearer|Basic)\s+[A-Za-z0-9_+./=-]{20,}",
    "aws-secret-key": rb"(?i)aws_secret_access_key\s*[:=]\s*[\"']?[A-Za-z0-9/+]{35,}",
    "vm-machine-id": rb"systemd\.machine_id=[0-9a-f]{32}",
    "aws-ec2-resource-id": rb"\b(?:i|sg|vol|eni|snap)-0[0-9a-f]{8,17}\b",
    "aws-vpc-subnet-id": rb"\b(?:vpc|subnet)-[0-9a-f]{8,17}\b",
    "aws-internal-hostname": rb"\bip-172-(?:1[6-9]|2[0-9]|3[0-1])-[0-9-]+\b",
    "aws-ec2-public-dns": rb"ec2-[0-9-]+\.[a-z0-9-]+\.compute\.amazonaws\.com",
}


def main():
    staged = subprocess.check_output([
        "git", "-C", str(ROOT), "diff", "--cached", "--name-only", "--diff-filter=ACMR", "-z",
    ]).split(b"\0")
    outgoing = subprocess.check_output([
        "git", "-C", str(ROOT), "diff", "--name-only", "--diff-filter=ACMR", "-z",
        "origin/main..HEAD",
    ]).split(b"\0")
    files = sorted({ROOT / raw.decode() for raw in staged + outgoing if raw})
    if not files:
        print("BLOCKED: no staged or outgoing files to scan; refusing an empty PASS", file=sys.stderr)
        return 1
    failures = []
    for file in files:
        data = file.read_bytes()
        for name, pattern in PATTERNS.items():
            if re.search(pattern, data):
                failures.append((file.relative_to(ROOT), name))
    for path, name in failures:
        print(f"BLOCKED: {path}: matched {name} (value intentionally not displayed)", file=sys.stderr)
    if failures:
        return 1
    print(f"PASS: {len(files)} staged/outgoing paths scanned; no credential or VM machine-ID patterns matched")
    return 0


if __name__ == "__main__":
    sys.exit(main())
