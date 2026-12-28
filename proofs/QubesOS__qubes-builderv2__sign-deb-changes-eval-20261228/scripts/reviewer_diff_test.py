#!/usr/bin/env python3
import os
import random
import re
import subprocess
import tempfile
from collections import Counter

DSC = b"comp_1.0-1.dsc"
BI = b"comp_1.0-1_amd64.buildinfo"
EXPECTED = {DSC, BI}


def plugin_accepts(data: bytes) -> bool:
    first = re.search(rb"^(Files|Checksum)", data, re.M)
    lines = data[first.start() :].split(b"\n") if first else []
    for line in lines:
        name = re.split(b"[ \t]", line)[-1]
        if not line.isascii() or (
            name not in EXPECTED and name.endswith((b".dsc", b".buildinfo"))
        ):
            return False
    return True


def sed_exact_debsign(path: str, ext: str, locale: str) -> bytes | None:
    prog = (
        r"/^\(Checksum\|Files\)/,/^\(Checksum\|Files\)/"
        r"s/.*[ 	]\([^ ]*\." + ext + r"\)$/\1/p"
    )
    env = {"PATH": os.environ["PATH"], "LC_ALL": locale}
    p1 = subprocess.run(
        ["sed", "-n", prog, path],
        capture_output=True,
        env=env,
        check=True,
    )
    if not p1.stdout:
        return None
    return p1.stdout.split(b"\n", 1)[0]


def sed_batch_first(files: list[str], ext: str, locale: str) -> dict[bytes, bytes]:
    prog = (
        r"/^\(Checksum\|Files\)/,/^\(Checksum\|Files\)/"
        r"{s/.*[ 	]\([^ ]*\." + ext + r"\)$/\1/;T;F;p}"
    )
    env = {"PATH": os.environ["PATH"], "LC_ALL": locale}
    out = subprocess.run(
        ["sed", "-s", "-n", prog] + files,
        capture_output=True,
        env=env,
        check=True,
    ).stdout
    lines = out.split(b"\n")
    first: dict[bytes, bytes] = {}
    for i in range(0, len(lines) - 1, 2):
        first.setdefault(lines[i], lines[i + 1])
    return first


def get_locales() -> list[str]:
    avail = subprocess.run(
        ["locale", "-a"], capture_output=True, text=True, check=True
    ).stdout.split()
    return [
        loc
        for loc in ("C", "C.UTF-8", "en_US.UTF-8")
        if loc in avail or loc.replace("UTF-8", "utf8") in avail
    ]


def build_exhaustive_cases() -> list[tuple[str, bytes]]:
    cases: list[tuple[str, bytes]] = []

    for b in range(256):
        bb = bytes([b])
        cases.append((f"pre-hdr-byte-{b:02x}", b"X" + bb + b"Files:\n 0 0 evil.dsc\n"))
        cases.append((f"pre-hdr-start-{b:02x}", bb + b"Files:\n 0 0 evil.dsc\n"))
        cases.append((f"pre-chk-byte-{b:02x}", b"X" + bb + b"Checksum\n 0 0 evil.dsc\n"))
        cases.append((f"on-hdr-after-{b:02x}", b"Files" + bb + b" evil.dsc\n"))
        cases.append((f"on-hdr-tab-{b:02x}", b"Files" + bb + b"\tevil.dsc\n"))
        cases.append((f"on-hdr-ok-{b:02x}", b"Files" + bb + b" " + DSC + b"\n"))
        cases.append((f"pos0-sp-{b:02x}", b"Files:\n" + bb + b" " + DSC + b"\n"))
        cases.append((f"pos0-tab-{b:02x}", b"Files:\n" + bb + b"\t" + DSC + b"\n"))
        cases.append((f"pos1-pay-b-sp-{b:02x}", b"Files:\n 0 $(id)" + bb + b" " + DSC + b"\n"))
        cases.append((f"pos1-pay-b-tab-{b:02x}", b"Files:\n 0 $(id)" + bb + b"\t" + DSC + b"\n"))
        cases.append((f"pos2-sp-pay-b-dsc-{b:02x}", b"Files:\n 0 $(id)" + bb + DSC + b"\n"))
        cases.append((f"pos2-tab-pay-b-dsc-{b:02x}", b"Files:\n\t$(id)" + bb + DSC + b"\n"))
        cases.append((f"pos3-sp-b-sp-{b:02x}", b"Files:\n " + bb + b" " + DSC + b"\n"))
        cases.append((f"pos4-after-dsc-{b:02x}", b"Files:\n 0 evil.dsc" + bb + b"\n"))
        cases.append((f"pos4-after-bi-{b:02x}", b"Files:\n 0 evil.buildinfo" + bb + b"\n"))
        cases.append((f"pos4-after-dsc-nonl-{b:02x}", b"Files:\n 0 evil.dsc" + bb))
        cases.append((f"pos5-sep-test-{b:02x}", b"Files:\nX" + bb + b"evil.dsc\n"))
        cases.append((f"pos6-in-name-{b:02x}", b"Files:\n $(id)" + bb + b"evil.dsc\n"))
        cases.append((f"pos7-sp-pay-b-tab-dsc-{b:02x}", b"Files:\n $(id)" + bb + b"\t" + DSC + b"\n"))
        cases.append((f"pos8-before-hdr-{b:02x}", b"Maintainer: " + bb + b"\nFiles:\n 0 " + DSC + b"\n"))

    delims = [b"", b" ", b"\t", b" \t", b"\t ", b"\r", b"\v", b"\f", b"\x00", b"\x1b", b"\x7f"]
    prefixes = [b"", b"$(id)", b"x", b"../", b"a b", b"a\tb", b"Files:", b"Checksum"]
    suffixes = [b"", b".dsc", b".buildinfo", DSC, BI, b"evil.dsc", b"evil.buildinfo", b".dsc ", b".dsc\t", b".dsc\r", b".dsc\x00"]
    for h in [b"Files", b"Files:", b"Checksum", b"Checksums-Sha1:", b"FilesX", b"ChecksumX", b"XFiles:"]:
        for d in delims:
            for p in prefixes:
                for s in suffixes:
                    cases.append(("enum-1l-nl", h + d + p + s + b"\n"))
                    cases.append(("enum-1l-nonl", h + d + p + s))
                    cases.append(("enum-2l-nl", h + b"\n" + p + d + s + b"\n"))
                    cases.append(("enum-2l-nonl", h + b"\n" + p + d + s))

    tricky = [
        ("empty", b""),
        ("only-files-nonl", b"Files"),
        ("only-files-colon-nonl", b"Files:"),
        ("header-last-line-nonl", b"Format: 1.8\nFiles: evil.dsc"),
        ("header-first-line-ok-nonl", b"Files: " + DSC),
        ("header-first-line-evil-nonl", b"Files: evil.dsc"),
        ("header-inside-line", b"X-Files:\n 0 0 evil.dsc\n"),
        ("header-no-colon", b"Files\n 0 0 evil.dsc\n"),
        ("checksum-no-colon", b"Checksum\n 0 0 evil.dsc\n"),
        ("files-suffix-word", b"FilesExtra:\n 0 0 evil.dsc\n"),
        ("checksum-suffix-word", b"ChecksumExtra:\n 0 0 evil.dsc\n"),
        ("two-ranges-gap-evil", b"Checksums-Sha1:\n 0 0 a.deb\nChecksums-Sha256:\n 0 0 evil.dsc\nFiles:\n 0 0 " + DSC + b"\n"),
        ("three-headers-last-evil", b"Checksums-Sha1:\n 0 0 a.deb\nChecksums-Sha256:\n 0 0 b.deb\nFiles:\n 0 0 evil.dsc\n"),
        ("four-headers-in-4th", b"Checksums-Sha1:\nChecksums-Sha256:\nChecksums-Sha512:\nFiles:\n 0 0 evil.dsc\n"),
        ("consecutive-headers-evil-on-2nd", b"Checksums-Sha1:\nFiles: evil.dsc\n"),
        ("consecutive-headers-evil-on-3rd", b"Checksums-Sha1:\nChecksums-Sha256:\nFiles: evil.dsc\n"),
        ("two-dsc-first-valid-second-evil", b"Files:\n 0 0 " + DSC + b"\n 0 0 evil.dsc\n"),
        ("two-dsc-first-evil-second-valid", b"Files:\n 0 0 evil.dsc\n 0 0 " + DSC + b"\n"),
        ("trailing-space-after-evil-dsc", b"Files:\n 0 0 evil.dsc \n"),
        ("trailing-tab-after-evil-dsc", b"Files:\n 0 0 evil.dsc\t\n"),
        ("trailing-sp-tab-after-evil-dsc", b"Files:\n 0 0 evil.dsc \t \n"),
        ("trailing-cr-after-evil-dsc", b"Files:\n 0 0 evil.dsc\r\n"),
        ("trailing-cr-after-valid-dsc", b"Files:\n 0 0 " + DSC + b"\r\n"),
        ("trailing-vtab-after-evil-dsc", b"Files:\n 0 0 evil.dsc\v\n"),
        ("trailing-ff-after-evil-dsc", b"Files:\n 0 0 evil.dsc\f\n"),
        ("trailing-nul-after-evil-dsc", b"Files:\n 0 0 evil.dsc\x00\n"),
        ("trailing-space-after-valid-dsc", b"Files:\n 0 0 " + DSC + b" \n"),
        ("tab-inside-prefix-before-dsc", b"Files:\n $(id)\t" + DSC + b"\n"),
        ("space-then-tab-before-dsc", b"Files:\n $(id) \t" + DSC + b"\n"),
        ("tab-then-space-before-dsc", b"Files:\n $(id)\t " + DSC + b"\n"),
        ("multi-tab-sp-before-dsc", b"Files:\n \t \t$(id)\t \t" + DSC + b"\n"),
        ("only-tab-before-evil", b"Files:\n\tevil.dsc\n"),
        ("only-space-before-evil", b"Files:\n evil.dsc\n"),
        ("no-space-evil", b"Files:\nevil.dsc\n"),
        ("dot-dsc-only", b"Files:\n .dsc\n"),
        ("dot-buildinfo-only", b"Files:\n .buildinfo\n"),
        ("bi-with-dsc-ext-swap", b"Files:\n 0 0 " + BI + b"\n 0 0 " + DSC + b"\n"),
        ("long-line-4k-ok", b"Files:\n " + b"a" * 4096 + b" " + DSC + b"\n"),
        ("long-line-64k-ok", b"Files:\n " + b"a" * 65536 + b" " + DSC + b"\n"),
        ("long-line-512k-ok", b"Files:\n " + b"a" * 524288 + b" " + DSC + b"\n"),
        ("long-line-64k-evil", b"Files:\n " + b"a" * 65536 + b" evil.dsc\n"),
        ("long-line-64k-tab-ok", b"Files:\n " + b"$(id)" + b"a" * 65536 + b"\t" + DSC + b"\n"),
        ("long-line-64k-nul-ok", b"Files:\n " + b"$(id)\x00" + b"a" * 65536 + b" " + DSC + b"\n"),
        ("long-before-header-64k-nonascii", b"Changes:\n " + b"\xff" * 65536 + b"\nFiles:\n 0 0 " + DSC + b"\n"),
        ("pgp-clearsigned-valid", (
            b"-----BEGIN PGP SIGNED MESSAGE-----\nHash: SHA256\n\n"
            b"Format: 1.8\nChanged-By: Fr\xc3\xa9d\xc3\xa9ric <a@b>\n"
            b"Checksums-Sha1:\n 0 0 " + DSC + b"\n 0 0 " + BI + b"\n"
            b"-----BEGIN PGP SIGNATURE-----\n\niQIzBAEBCAAdFiEE\n=abcd\n"
            b"-----END PGP SIGNATURE-----\n"
        )),
        ("pgp-clearsigned-dash-escaped-files", (
            b"-----BEGIN PGP SIGNED MESSAGE-----\nHash: SHA256\n\n"
            b"- Files:\n 0 0 evil.dsc\n"
            b"-----BEGIN PGP SIGNATURE-----\n\niQIz\n-----END PGP SIGNATURE-----\n"
        )),
        ("pgp-clearsigned-evil-in-sig", (
            b"-----BEGIN PGP SIGNED MESSAGE-----\nHash: SHA256\n\n"
            b"Files:\n 0 0 a.deb\n"
            b"-----BEGIN PGP SIGNATURE-----\nComment: evil.dsc\n\niQIz\n"
            b"-----END PGP SIGNATURE-----\n"
        )),
        ("pgp-clearsigned-nonascii-comment", (
            b"-----BEGIN PGP SIGNED MESSAGE-----\nHash: SHA256\n\n"
            b"Files:\n 0 0 " + DSC + b"\n"
            b"-----BEGIN PGP SIGNATURE-----\nComment: Fr\xc3\xa9d\xc3\xa9ric\n\niQIz\n"
            b"-----END PGP SIGNATURE-----\n"
        )),
        ("unicode-ls-before-files", b"Format: 1.8\xe2\x80\xa8Files:\n 0 0 evil.dsc\n"),
        ("unicode-ps-before-files", b"Format: 1.8\xe2\x80\xa9Files:\n 0 0 evil.dsc\n"),
        ("unicode-nel-before-files", b"Format: 1.8\xc2\x85Files:\n 0 0 evil.dsc\n"),
        ("crlf-entire-file", b"Format: 1.8\r\nChecksums-Sha1:\r\n 0 0 " + DSC + b"\r\n 0 0 " + BI + b"\r\n"),
        ("cr-only-before-files", b"Format: 1.8\rFiles:\r 0 0 evil.dsc\r"),
        ("regex-meta-prefix", b"Files:\n .*[a-z]\\1\\(\\)^$ " + DSC + b"\n"),
        ("shell-meta-prefix-space-valid", b"Files:\n $(id) `id` \"'\\;|$IFS " + DSC + b"\n"),
        ("shell-meta-prefix-tab-valid", b"Files:\n $(id)`id`\"'\\;|$IFS\t" + DSC + b"\n"),
        ("nul-prefix-space-valid", b"Files:\n \x00$(id)\x00 " + DSC + b"\n"),
        ("nul-prefix-tab-valid", b"Files:\n \x00$(id)\x00\t" + DSC + b"\n"),
        ("many-nuls-and-tabs", b"Files:\n \x00\x00\t$(id)\x00\t" + DSC + b"\n"),
    ]
    cases.extend(tricky)

    rng = random.Random(20261228)
    special_bytes = (
        [bytes([i]) for i in range(256)]
        + [b"\xc0\x80", b"\xed\xa0\x80", b"\xf4\x90\x80\x80", b"\xe2\x80\xa8", b"\xe2\x80\xa9", b"\xc2\x85", b"\xc2\xa0", b"\xef\xbb\xbf"]
    )
    ascii_special = [bytes([i]) for i in range(128) if i != 10]
    for idx in range(10000):
        ascii_mode = idx >= 5000
        pool = ascii_special if ascii_mode else special_bytes
        nlines = rng.randint(1, 8)
        lines = []
        for _ in range(nlines):
            if rng.random() < 0.25:
                hdr = rng.choice([b"Files", b"Files:", b"Checksum", b"Checksums-Sha1:", b"Checksums-Sha256:", b"ChecksumX", b"FilesX", b"X-Foo:"])
                if rng.random() < 0.4:
                    tail = b"".join(rng.choice(pool) for _ in range(rng.randint(0, 6)))
                    if rng.random() < 0.5:
                        tail += rng.choice([b" ", b"\t"]) + rng.choice([DSC, BI, b"evil.dsc", b"evil.buildinfo", b"$(id).dsc"])
                    lines.append(hdr + tail)
                else:
                    lines.append(hdr)
            else:
                parts = []
                for _ in range(rng.randint(0, 8)):
                    r = rng.random()
                    if r < 0.4:
                        parts.append(rng.choice(pool))
                    elif r < 0.6:
                        parts.append(rng.choice([b" ", b"\t", b"  ", b" \t", b"\t "]))
                    elif r < 0.8:
                        parts.append(rng.choice([b"$(id)", b"`id`", b"../x", b"0", b"foo", b'a"b']))
                    else:
                        parts.append(rng.choice([DSC, BI, b".dsc", b".buildinfo", b"evil.dsc", b"evil.buildinfo"]))
                if rng.random() < 0.6:
                    parts.append(rng.choice([DSC, BI, b".dsc", b".buildinfo", b"evil.dsc"]))
                    if rng.random() < 0.25:
                        parts.append(rng.choice(pool))
                lines.append(b"".join(parts))
        data = b"\n".join(lines)
        if rng.random() < 0.7:
            data += b"\n"
        cases.append((f"rand-{'ascii' if ascii_mode else 'all'}-{idx}", data))

    return cases


def main():
    locales = get_locales()
    cases = build_exhaustive_cases()
    print(f"Total test cases: {len(cases)}; locales: {locales}")

    disagreements = []
    stats = Counter()

    with tempfile.TemporaryDirectory(dir="/tmp/review/tmp", prefix="diff-") as tmp:
        files = []
        for i, (_, data) in enumerate(cases):
            p = os.path.join(tmp, f"c{i:06d}")
            with open(p, "wb") as f:
                f.write(data)
            files.append(p)

        py_ok = [plugin_accepts(data) for _, data in cases]

        for loc in locales:
            for ext, expect in (("dsc", DSC), ("buildinfo", BI)):
                found: dict[bytes, bytes] = {}
                for start in range(0, len(files), 1000):
                    found.update(sed_batch_first(files[start : start + 1000], ext, loc))

                for i, (path, (label, data)) in enumerate(zip(files, cases)):
                    got = found.get(path.encode())
                    ok = py_ok[i]
                    sed_kind = "none" if got is None else ("expected" if got == expect else "OTHER")
                    stats[(loc, ext, "py-accept" if ok else "py-reject", sed_kind)] += 1
                    if ok and sed_kind == "OTHER":
                        exact = sed_exact_debsign(path, ext, loc)
                        disagreements.append((loc, ext, label, data, got, exact))

        exact_checked = 0
        exact_disagreements = []
        for i, (path, (label, data)) in enumerate(zip(files, cases)):
            if not py_ok[i]:
                continue
            if not label.startswith("rand-") and not label.startswith("enum-"):
                for loc in locales:
                    for ext, expect in (("dsc", DSC), ("buildinfo", BI)):
                        exact = sed_exact_debsign(path, ext, loc)
                        exact_checked += 1
                        if exact is not None and exact != expect:
                            exact_disagreements.append((loc, ext, label, data, exact))

    print(f"Batch disagreements: {len(disagreements)}; direct exact-sed checks: {exact_checked}, disagreements: {len(exact_disagreements)}")


if __name__ == "__main__":
    main()
