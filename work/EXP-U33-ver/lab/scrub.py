import pathlib
import re
import sys

LAB_IPS = [ip for ip in pathlib.Path(__file__).with_name("scrub-ips.txt").read_text().split() if ip]
MAP = [
    (r"perf3bm|perf2bm|qubes-lab-aws\d*", "lab-host"),
    (r"e2e-u33v-win-snap", "win11-snapshot"),
    (r"e2e-u33v-win", "win11"),
    (r"e2e-u33v-blk", "storage-qube"),
    (r"e2e-u33v-mgmt", "media-qube"),
    (r"/root/e2e/EXP-U33-ver", "/root/proof"),
]

text = sys.stdin.read()
for pattern, repl in MAP:
    text = re.sub(pattern, repl, text)
for ip in LAB_IPS:
    text = re.sub(r"(?<![\d.])" + re.escape(ip) + r"(?![\d.])", "<lab-ip>", text)
leftover = re.findall(r"perf\dbm|e2e-u33|i-0[0-9a-f]{8,}", text) + [ip for ip in LAB_IPS if ip in text]
if leftover:
    sys.exit(f"scrub incomplete: {sorted(set(leftover))}")
sys.stdout.write(text)
