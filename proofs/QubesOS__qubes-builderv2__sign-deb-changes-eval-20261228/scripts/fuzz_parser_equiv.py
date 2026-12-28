#!/usr/bin/env python3
import os
import random
import re
import subprocess
import sys
import tempfile
from collections import Counter

DSC = b"comp_1.0-1.dsc"
BI = b"comp_1.0-1_amd64.buildinfo"
EXPECTED = {DSC, BI}
TOKENS = [
    b"Files:", b"Checksums-Sha1:", b"Checksums-Sha256:", b"Checksum", b"Files",
    b"files:", b"checksum", b" ", b" ", b" ", b"\t", b"\t", b"\v", b"\f", b"\r",
    b"\x00", b"\x01", b"\x1b", b"\x7f", b"\x1f", b"\xff", b"\xc3\xa9", b"\xe2\x82",
    b"\x85", b"\xa0", b"\xf0\x9f\x98\x80", b"\xc0\x80", b".dsc", b".buildinfo",
    b".DSC", DSC, BI, b"x", b"$(id)", b"/", b"..", b"a", b"0", b"-", b"\\", b'"',
    b"'", b"`", b";", b"{", b"}", b"X-Other:", b"Description:", b" 0 0 ",
    b" abc 12 ", b"\n", b"\n", b"\n",
]


def lines_after_header(data):
    first = re.search(rb"^(Files|Checksum)", data, re.M)
    return data[first.start():].split(b"\n") if first else []


def accepts_v1(data):
    for line in lines_after_header(data):
        name = re.split(b"[ \t]", line)[-1]
        if name not in EXPECTED and name.endswith((b".dsc", b".buildinfo")):
            return False
    return True


def accepts_b(data):
    return accepts_v1(data) and all(l.isascii() for l in lines_after_header(data))


def sed_program(ext):
    return (
        "/^\\(Checksum\\|Files\\)/,/^\\(Checksum\\|Files\\)/"
        "{s/.*[ \t]\\([^ ]*\\." + ext + "\\)$/\\1/;T;F;p}"
    )


def sed_first_names(files, ext, locale):
    env = {"PATH": os.environ["PATH"], "LC_ALL": locale}
    out = subprocess.run(
        ["sed", "-s", "-n", sed_program(ext)] + files,
        capture_output=True, env=env, check=True,
    ).stdout.split(b"\n")
    first = {}
    for i in range(0, len(out) - 1, 2):
        first.setdefault(out[i], out[i + 1])
    return first


ASCII_ONLY = "--ascii" in sys.argv


def make_case(rng):
    parts = []
    if rng.random() < 0.6:
        parts.append(b"Format: 1.8\nSource: comp\n")
    for _ in range(rng.randint(1, 14)):
        parts.append(rng.choice([t for t in TOKENS if t.isascii()] if ASCII_ONLY else TOKENS))
        if rng.random() < 0.25:
            parts.append(b"\n")
    if rng.random() < 0.5:
        parts.append(b"\nChecksums-Sha1:\n 0 0 comp_1.0-1.dsc\n")
    return b"".join(parts)


def main():
    seed, count = int(sys.argv[1]), int(sys.argv[2])
    summary = Counter()
    rng = random.Random(seed)
    avail = subprocess.run(["locale", "-a"], capture_output=True, text=True).stdout.split()
    locales = [l for l in ("C", "C.UTF-8", "en_US.UTF-8") if l in avail or l.replace("UTF-8", "utf8") in avail]
    stats = Counter()
    examples = {}
    with tempfile.TemporaryDirectory(prefix="fuzz-") as tmp:
        cases = [make_case(rng) for _ in range(count)]
        files = []
        for i, data in enumerate(cases):
            path = os.path.join(tmp, "c%06d" % i)
            with open(path, "wb") as f:
                f.write(data)
            files.append(path)
        for locale in locales:
            for ext, expect in (("dsc", DSC), ("buildinfo", BI)):
                found = {}
                for k in range(0, len(files), 1500):
                    found.update(sed_first_names(files[k:k + 1500], ext, locale))
                for path, data in zip(files, cases):
                    got = found.get(path.encode())
                    ok_b = accepts_b(data)
                    kind = "none" if got is None else ("expected" if got == expect else "other")
                    summary[(locale, "B-accepts" if ok_b else "B-rejects", "sed-" + kind)] += 1
                    bad = got is not None and got != expect
                    if not bad:
                        continue
                    for variant, ok in (("v1", accepts_v1(data)), ("B-ascii", accepts_b(data))):
                        if ok:
                            stats[(variant, locale)] += 1
                            examples.setdefault((variant, locale), (data, got))
    print("locales", locales, "cases", count, "seed", seed)
    for variant in ("v1", "B-ascii"):
        for locale in locales:
            print("false-accepts", variant, locale, stats[(variant, locale)])
    if "--summary" in sys.argv:
        for key in sorted(summary):
            print("outcome", *key, summary[key])
    for key, (data, got) in sorted(examples.items())[:6]:
        print("EXAMPLE", key, repr(data[:160]), "->", repr(got[:100]))


main()
