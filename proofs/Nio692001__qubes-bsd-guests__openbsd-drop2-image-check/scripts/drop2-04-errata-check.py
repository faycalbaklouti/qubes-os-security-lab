#!/usr/bin/env python3
# drop2-04-errata-check.py WORKDIR
#
# Downloads OpenBSD's patch archives for the nine 8.0 errata outside the kernel into WORKDIR/syspatch/,
# verifies the signed list of their hashes (SHA256.sig, signify format, Ed25519) with the syspatch key
# that the drop 2 image itself carries, checks each archive against that list, and compares every
# regular file the archives install with the same path in the recovered image (WORKDIR/root/). Links
# are listed and not compared. Needs python3-cryptography and about 30 MB of downloads.
import base64
import hashlib
import pathlib
import sys
import tarfile
import urllib.request

from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PublicKey

MIRROR = "https://cdn.openbsd.org/pub/OpenBSD/syspatch/8.0/amd64/"
ERRATA = ["002_nsd", "005_dbupdate", "006_isakmpd", "007_xlibs", "010_xserver",
          "011_zlib", "013_libressl", "015_libcasr", "020_xfontlibs"]

work = pathlib.Path(sys.argv[1])
image = work / "root"
archives = work / "syspatch"
archives.mkdir(exist_ok=True)


def say(text):
    print(f"\n### {text}")


def sha256_of(path):
    digest = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


def download(name):
    target = archives / name
    print(f"$ download {MIRROR}{name}")
    with urllib.request.urlopen(MIRROR + name, timeout=600) as response, open(target, "wb") as f:
        f.write(response.read())
    print(f"[{target.stat().st_size} bytes]")
    return target


def signify_decode(text_line):
    raw = base64.b64decode(text_line)
    return raw[:2].decode(), raw[2:10].hex(), raw[10:]


sizes_in_listing = {}
for line in (work / "body.txt").read_text(errors="replace").splitlines():
    fields = line.split("|")
    if len(fields) > 7:
        sizes_in_listing[fields[1]] = fields[6]

say("the signed hash list of OpenBSD's patch archives, checked with the key from the image")
key_file = image / "etc/signify/openbsd-80-syspatch.pub"
print(f"key: /etc/signify/openbsd-80-syspatch.pub from the drop 2 image, sha256 {sha256_of(key_file)}")
key_comment, key_line = key_file.read_text().splitlines()[:2]
print(key_comment)
key_algorithm, key_number, public_key = signify_decode(key_line)
signed_list = download("SHA256.sig").read_bytes()
signature_comment, signature_line, message = signed_list.split(b"\n", 2)
print(signature_comment.decode())
signature_algorithm, signature_key_number, signature = signify_decode(signature_line)
print(f"algorithm {key_algorithm}/{signature_algorithm}, key number of the key {key_number}, of the signature {signature_key_number}")
try:
    Ed25519PublicKey.from_public_bytes(public_key).verify(signature, message)
    print("SIGNED LIST: signature OK")
except InvalidSignature:
    print("SIGNED LIST: SIGNATURE BAD")
    sys.exit(1)
listed_hashes = {}
for line in message.decode().splitlines():
    if line.startswith("SHA256 (") and ") = " in line:
        name, digest = line[len("SHA256 ("):].split(") = ")
        listed_hashes[name] = digest
print(f"archives in the signed list: {len(listed_hashes)}")

totals = {"same": 0, "differs": 0, "absent": 0}
for erratum in ERRATA:
    name = f"syspatch80-{erratum}.tgz"
    say(f"{name}: the archive against the signed list, then each file against the drop 2 image")
    archive = download(name)
    digest = sha256_of(archive)
    verdict = "matches the signed list" if listed_hashes.get(name) == digest else "DOES NOT MATCH the signed list"
    print(f"{digest}  {name}  ({verdict})")
    counts = {"same": 0, "differs": 0, "absent": 0}
    with tarfile.open(archive) as tar:
        for member in tar.getmembers():
            path = member.name.lstrip("./")
            if member.issym() or member.islnk():
                print(f"link     /{path} -> {member.linkname}")
                continue
            if not member.isfile():
                continue
            archive_hash = hashlib.sha256(tar.extractfile(member).read()).hexdigest()
            image_file = image / path
            if image_file.is_file():
                image_hash = sha256_of(image_file)
                state = "same" if image_hash == archive_hash else "differs"
                print(f"{state:8} /{path}  archive {archive_hash}  image {image_hash}")
            elif "/" + path in sizes_in_listing:
                listed_size = sizes_in_listing["/" + path]
                state = "same" if member.size == 0 and listed_size == "0" else "differs"
                print(f"{state:8} /{path}  archive {member.size} bytes, image listing {listed_size} bytes (not recovered as a file)")
            else:
                state = "absent"
                print(f"absent   /{path}  archive {archive_hash}  (no such path in the image)")
            counts[state] += 1
    print(f"{erratum}: {counts['same']} same, {counts['differs']} differ, {counts['absent']} absent from the image")
    for key in totals:
        totals[key] += counts[key]

say("all nine archives together")
print(f"regular files: {totals['same']} same as in the archive, {totals['differs']} differ, {totals['absent']} absent from the image")
print("DROP2-04-END")
