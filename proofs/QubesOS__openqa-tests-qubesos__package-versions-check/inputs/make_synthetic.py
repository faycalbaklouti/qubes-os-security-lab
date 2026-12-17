#!/usr/bin/python3
# Rebuilds the synthetic inputs of this proof from the two real lists
# (job209510-sut_packages.txt and job204519-sut_packages.txt, downloaded from
# https://openqa.qubes-os.org/tests/<job>/file/sut_packages.txt).
import sys

d = sys.argv[1] if len(sys.argv) > 1 else "."
raw17 = open(f"{d}/job209510-sut_packages.txt", "rb").read()
raw12 = open(f"{d}/job204519-sut_packages.txt", "rb").read()

bumped = raw17.replace(b"Dom0: qubes-split-ssh-dom0-1.1.0-", b"Dom0: qubes-split-ssh-dom0-1.1.1-")
assert bumped.count(b"qubes-split-ssh-dom0-1.1.1-") == 1
open(f"{d}/synthetic-209510-split-ssh-dom0-bumped.txt", "wb").write(bumped)

lines12 = raw12.split(b"\n")
templates_only = [line for line in lines12 if not line.startswith(b"Dom0: ")]
open(f"{d}/synthetic-204519-dom0-failed.txt", "wb").write(b"\n".join([b"Dom0: failed"] + templates_only))
open(f"{d}/synthetic-204519-dom0-empty.txt", "wb").write(b"\n".join([b"Dom0: "] + templates_only))

lines17 = raw17.split(b"\n")
first_debian = next(i for i, line in enumerate(lines17) if line.startswith(b"debian-13-xfce: "))
without_debian = [line for line in lines17 if not line.startswith(b"debian-13-xfce: ")]
without_debian.insert(first_debian, b"debian-13-xfce: ")
open(f"{d}/synthetic-209510-debian-empty.txt", "wb").write(b"\n".join(without_debian))
open(f"{d}/synthetic-204519-dom0-only.txt", "wb").write(
    b"\n".join(line for line in lines12 if line.startswith(b"Dom0: ")) + b"\n")
open(f"{d}/synthetic-empty.txt", "wb").write(b"")
