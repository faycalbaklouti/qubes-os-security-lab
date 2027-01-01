"""A package that installs compiled binaries must not be Architecture: all.

debian/rules installs the release binaries from target/release into the
binary package; this reads the package's control stanza with python-debian.
TREE is the checkout under test.
"""
import os
import re
from pathlib import Path

from debian.deb822 import Deb822

TREE = Path(os.environ["TREE"])


def test_binary_package_with_compiled_programs_is_architecture_specific():
    rules = (TREE / "debian/rules").read_text()
    packages = {}
    for stanza in Deb822.iter_paragraphs((TREE / "debian/control").read_text()):
        if "Package" in stanza:
            packages[stanza["Package"]] = stanza["Architecture"]
    installed = set(re.findall(r"debian/([\w.+-]+)/usr/bin/\w+", rules))
    assert installed == {"qubes-rpm-oxide"}
    assert packages["qubes-rpm-oxide"] != "all"
