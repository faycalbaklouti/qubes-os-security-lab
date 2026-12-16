# Context for round 2 (patch), QubesOS/qubes-video-companion#49

- Base: main b9a06e94 (24 Aug 2026). Commits: 64ee484 (fix, core3ext/qvc/__init__.py, +8 -20) and 01f07ac (test, tests/qvctests/integ.py, +20).
- Round 1 (plan) points answered in round-1/RESPONSES.md: parent_re now mirrors the USB extension's port grammar (qubes-app-linux-usb-proxy core3ext.py:109, usb_device_re = r"^[0-9]+-[0-9]+(_[0-9]+)*$", QubesDB form) in dotted port-id form, bounded so /qubes-usb-devices/<ident> stays below QDB_MAX_PATH (64).
- CI (Fedora 41 container, shellcheck 0.10.0, pylint 3.3.7): shellcheck exit 0 and pylint 10.00/10 on main, 64ee484 and 01f07ac; py_compile of core3ext and tests ok on each.
- The new test is in the existing TC_00_QVCTest class (openQA, qubes.tests.extra.for_template); it needs the fix, so it comes after the fix commit. Its live three-arm run (main+test, branch, main+test) with test_021/test_022 on a template clone with QVC installed is running on a Qubes OS 4.3.2 lab; results come with the shape round.
- Questions for this round: is every hunk needed, is anything duplicated, does the test check the behaviour the commit message claims, are the commit messages in this repository's style.
