#!/bin/bash
# Test-run adjustment for the base arm only (never committed): give main's
# clipboard.py the two path constants the new tests patch, nothing else.
set -e
sed -i 's|^CLIPBOARD_SOURCE = CLIPBOARD_CONTENTS + ".source"$|CLIPBOARD_IMAGE = CLIPBOARD_CONTENTS + ".image"\nCLIPBOARD_METADATA = CLIPBOARD_CONTENTS + ".metadata"\n&|' qubesmanager/clipboard.py
git diff --stat
git diff qubesmanager/clipboard.py
