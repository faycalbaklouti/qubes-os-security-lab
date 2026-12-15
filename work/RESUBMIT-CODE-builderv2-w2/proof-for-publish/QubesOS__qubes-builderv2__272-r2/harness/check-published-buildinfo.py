#!/usr/bin/python3
"""Count published Qubes R4.3 buildinfo files whose signed checksum list is
shorter than the list of packages they name (Checksums-Sha256)."""
import concurrent.futures
import re
import sys
import urllib.request

DIRS = [
    "https://yum.qubes-os.org/r4.3/current/host/fc41/rpm/",
    "https://yum.qubes-os.org/r4.3/current/vm/fc42/rpm/",
    "https://yum.qubes-os.org/r4.3/current/vm/fc43/rpm/",
    "https://yum.qubes-os.org/r4.3/current-testing/host/fc41/rpm/",
]


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "curl/8"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read().decode("utf-8", "replace")


def names(text, section):
    m = re.search(r"^" + section + r":\n((?: .*\n)*)", text, re.M)
    return [line.split()[-1] for line in m.group(1).splitlines()] if m else []


def check(url):
    text = get(url)
    listed = names(text, "Checksums-Sha256")
    signed = names(text, "Signed-Checksums-Sha256")
    return url, len(listed), len(signed), sorted(set(listed) - set(signed))


def main():
    urls = []
    for d in DIRS:
        found = sorted(set(re.findall(r'href="([^"?/]+\.buildinfo)"', get(d))))
        print(f"{d}: {len(found)} buildinfo files")
        urls += [d + n for n in found]
    with concurrent.futures.ThreadPoolExecutor(16) as ex:
        results = list(ex.map(check, urls))
    short = [r for r in results if r[2] < r[1]]
    builds = sorted({r[0].rsplit("/", 1)[1] for r in short})
    print(f"checked {len(results)}; {len(short)} sign fewer entries than they list"
          f" ({len(builds)} distinct buildinfo names)")
    for url, listed, signed, missing in short:
        print(f"{url} listed={listed} signed={signed} not_signed={' '.join(missing)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
