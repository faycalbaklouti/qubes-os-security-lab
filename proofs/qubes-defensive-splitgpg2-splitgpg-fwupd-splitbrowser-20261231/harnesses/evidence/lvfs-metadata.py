#!/usr/bin/python3
"""Counts, in the LVFS metadata, what the fwupd patches in this bundle depend on.

usage: lvfs-metadata.py [firmware.xml.xz] [--loose-version-src DIR]
  Without a file the metadata is downloaded from fwupd.org. DIR is the
  directory with qubes_fwupd_common.py (contrib/qubes/src of the patched
  fwupd sources). With it, the script also compares LooseVersion with the
  order of two other schemes, for all pairs of releases of one component, and
  counts the pairs for which it raises an error.

The numbers change with the metadata. The README of this bundle quotes the
output for the file with the SHA-256 that this script prints first.
"""
import collections
import hashlib
import itertools
import lzma
import re
import sys
import urllib.request
import xml.etree.ElementTree as ET

from packaging.version import InvalidVersion, parse

URL = "https://fwupd.org/downloads/firmware.xml.xz"
HEX = re.compile(r"0[xX][0-9a-fA-F]+")


def components(root):
    """Yield (version format, sorted distinct release versions) per component."""
    for component in root.findall("component"):
        version_format = None
        for value in component.findall("custom/value"):
            if value.get("key") == "LVFS::VersionFormat":
                version_format = value.text
        versions = sorted({r.get("version") for r in component.findall("releases/release")})
        yield version_format, versions


def compare_pairs(root, loose_version):
    """Compare LooseVersion with int for hex versions and with packaging otherwise.

    Returns a Counter per kind of pair. A pair that neither int nor packaging
    can order ("other") only has to compare without an error.
    """
    stats = {kind: collections.Counter() for kind in ("hex", "PEP 440", "other")}
    for version_format, versions in components(root):
        for first, second in itertools.combinations(versions, 2):
            if version_format == "hex" and HEX.fullmatch(first) and HEX.fullmatch(second):
                kind, expected = "hex", int(first, 16) < int(second, 16)
            else:
                try:
                    a, b = parse(first), parse(second)
                except InvalidVersion:
                    kind, expected = "other", None
                else:
                    if a == b:
                        continue
                    kind, expected = "PEP 440", a < b
            counts = stats[kind]
            counts["pairs"] += 1
            try:
                got = loose_version(first) < loose_version(second)
            except TypeError:
                counts["raise TypeError"] += 1
                continue
            if expected is not None:
                counts["in another order"] += got != expected
    return stats


def main():
    args = sys.argv[1:]
    src = None
    if "--loose-version-src" in args:
        index = args.index("--loose-version-src")
        src = args[index + 1]
        del args[index:index + 2]
    if args:
        with open(args[0], "rb") as f:
            data = f.read()
    else:
        # fwupd.org answers 403 to the default user agent of urllib
        request = urllib.request.Request(URL, headers={"User-Agent": "lvfs-metadata.py"})
        with urllib.request.urlopen(request, timeout=120) as response:
            data = response.read()
    print("sha256 of the file:", hashlib.sha256(data).hexdigest())
    root = ET.fromstring(lzma.decompress(data))

    releases = bad = no_description = plain = plain_bad = 0
    checksum_order = collections.Counter()
    for component in root.findall("component"):
        version_format = None
        for value in component.findall("custom/value"):
            if value.get("key") == "LVFS::VersionFormat":
                version_format = value.text
        for release in component.findall("releases/release"):
            releases += 1
            try:
                parse(release.get("version"))
                valid = True
            except InvalidVersion:
                bad += 1
                valid = False
            if version_format == "plain":
                plain += 1
                plain_bad += not valid
            if release.find("description") is None:
                no_description += 1
            artifact = release.find("artifacts/artifact[@type='binary']")
            if artifact is not None:
                checksum_order[tuple(c.get("type") for c in artifact.findall("checksum"))] += 1

    print(f"releases: {releases}")
    print(f"version rejected by packaging.version.parse: {bad} ({100 * bad / releases:.1f}%)")
    print(f"  of the {plain} releases with VersionFormat plain: {plain_bad} ({100 * plain_bad / plain:.0f}%)")
    print(f"releases without a description element: {no_description}")
    print("order of the checksums of the binary artifact:", dict(checksum_order))
    if src:
        sys.path.insert(0, src)
        from qubes_fwupd_common import LooseVersion  # pylint: disable=import-error
        for kind, counts in compare_pairs(root, LooseVersion).items():
            line = f"LooseVersion, {kind} pairs: {counts['pairs']}, raising TypeError: {counts['raise TypeError']}"
            if kind != "other":
                reference = "int" if kind == "hex" else "packaging"
                line += f", in another order than {reference}: {counts['in another order']}"
            print(line)


if __name__ == "__main__":
    main()
